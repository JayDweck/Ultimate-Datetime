/* The web server and the window for the C and C++ demonstrations, which only this computer can reach.

   A program calls runDemonstration with a function that answers one question.  The function gets the name of the question
   and the values, and returns JSON, which this frees.  It can be called by several threads at once. */
#ifndef DEMO_SERVER_H
#define DEMO_SERVER_H
#ifdef _WIN32
#ifndef NOMINMAX
#define NOMINMAX
#endif
#define WIN32_LEAN_AND_MEAN
#include <winsock2.h>
#include <windows.h>
#include <shellapi.h>
typedef SOCKET Socket;
#else
#include <netinet/in.h>
#include <pthread.h>
#include <signal.h>
#include <sys/socket.h>
#include <time.h>
#include <unistd.h>
typedef int Socket;
#endif
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

/* The values after the ? in an address */
#define MOST_VALUES 12
typedef struct { int count; char * names[MOST_VALUES], * values[MOST_VALUES]; } Values;
static const char * getValue(const Values * values, const char * name)
{
	int i;
	for (i = 0; i < values->count; i++) if (strcmp(values->names[i], name) == 0) return values->values[i];
	return "";
}
typedef char * (*AnswerFunction)(const char * name, const Values * values);

static AnswerFunction demoAnswer;
static char demoWeb[1000];
static volatile double demoStopAt; /* 0 if it should not stop */

static double demoSeconds(void)
{
#ifdef _WIN32
	LARGE_INTEGER count, frequency;
	QueryPerformanceCounter(&count);
	QueryPerformanceFrequency(&frequency);
	return (double)count.QuadPart / (double)frequency.QuadPart;
#else
	struct timespec now;
	clock_gettime(CLOCK_MONOTONIC, &now);
	return (double)now.tv_sec + (double)now.tv_nsec * 1e-9;
#endif
}
static void demoClose(Socket connection)
{
#ifdef _WIN32
	closesocket(connection);
#else
	close(connection);
#endif
}

/* Change %20 and + to characters, in place */
static void demoDecode(char * text)
{
	char * to = text, digits[3] = { 0, 0, 0 };
	for (; *text != '\0'; text++, to++)
	{
		if (*text == '%' && text[1] != '\0' && text[2] != '\0')
		{
			digits[0] = text[1];
			digits[1] = text[2];
			*to = (char)strtol(digits, NULL, 16);
			text += 2;
		}
		else *to = *text == '+' ? ' ' : *text;
	}
	*to = '\0';
}

static char * demoReadFile(const char * name, size_t * size)
{
	char path[1200], * data = NULL;
	long length;
	FILE * file;
	snprintf(path, sizeof(path), "%s/%s", demoWeb, name);
	file = fopen(path, "rb");
	if (file == NULL) return NULL;
	if (fseek(file, 0, SEEK_END) == 0 && (length = ftell(file)) >= 0 && fseek(file, 0, SEEK_SET) == 0 && (data = (char *)malloc((size_t)length + 1)) != NULL)
		*size = fread(data, 1, (size_t)length, file);
	fclose(file);
	return data;
}

static void demoSend(Socket connection, const char * data, size_t size)
{
	while (size > 0)
	{
		int count = (int)send(connection, data, size > 65536 ? 65536 : (int)size, 0);
		if (count <= 0) return;
		data += count;
		size -= (size_t)count;
	}
}

static char * demoAsk(const char * name, char * query, size_t * size)
{
	Values values;
	char * pair, * next, * result, * whole;
	double start = demoSeconds();
	values.count = 0;
	for (pair = query; pair != NULL && *pair != '\0' && values.count < MOST_VALUES; pair = next)
	{
		char * equals;
		next = strchr(pair, '&');
		if (next != NULL) *next++ = '\0';
		equals = strchr(pair, '=');
		if (equals == NULL) continue;
		*equals++ = '\0';
		demoDecode(pair);
		demoDecode(equals);
		values.names[values.count] = pair;
		values.values[values.count++] = equals;
	}
	result = demoAnswer(name, &values);
	if (result == NULL) return NULL;
	/* Add the time that it took to the end of the object */
	*size = strlen(result);
	whole = (char *)malloc(*size + 60);
	if (whole != NULL)
	{
		memcpy(whole, result, *size);
		*size += (size_t)snprintf(whole + *size - 1, 60, "%s\"ms\":%.6f}", *size > 2 ? "," : "", (demoSeconds() - start) * 1000) - 1;
	}
	free(result);
	return whole;
}

static void demoServe(Socket connection)
{
	char request[16384], header[300], * path, * query, * end;
	const char * file = NULL, * kind = "application/json", * status = "200 OK";
	char * body = NULL;
	size_t used = 0, size = 0;
	request[0] = '\0';
	while (strstr(request, "\r\n\r\n") == NULL)
	{
		int count = used + 1 < sizeof(request) ? (int)recv(connection, request + used, (int)(sizeof(request) - used - 1), 0) : 0;
		if (count <= 0) /* The browser opens some connections that it does not use */
		{
			demoClose(connection);
			return;
		}
		used += (size_t)count;
		request[used] = '\0';
	}
	path = strchr(request, ' ');
	path = path == NULL ? request + used : path + 1;
	end = strpbrk(path, " \r");
	if (end != NULL) *end = '\0';
	query = strchr(path, '?');
	if (query != NULL) *query++ = '\0';
	/* When the page closes, stop soon, unless there is another request, such as when it is reloaded */
	demoStopAt = strcmp(path, "/api/quit") == 0 ? demoSeconds() + 3 : 0;
	if (strcmp(path, "/") == 0) { file = "index.html"; kind = "text/html"; }
	else if (strcmp(path, "/style.css") == 0) { file = "style.css"; kind = "text/css"; }
	else if (strcmp(path, "/app.js") == 0) { file = "app.js"; kind = "text/javascript"; }
	else if (strcmp(path, "/code.js") == 0) { file = "code.js"; kind = "text/javascript"; }
	else if (strcmp(path, "/text.json") == 0) file = "text.json";
	if (file != NULL) body = demoReadFile(file, &size);
	else if (strncmp(path, "/api/", 5) == 0 && demoStopAt == 0) body = demoAsk(path + 5, query, &size);
	if (body == NULL && demoStopAt == 0) status = "404 Not Found";
	snprintf(header, sizeof(header), "HTTP/1.1 %s\r\nContent-Type: %s; charset=utf-8\r\nContent-Length: %lu\r\nCache-Control: no-store\r\nConnection: close\r\n\r\n",
		status, kind, (unsigned long)(body == NULL ? 0 : size));
	demoSend(connection, header, strlen(header));
	if (body != NULL) demoSend(connection, body, size);
	free(body);
	demoClose(connection);
}

#ifdef _WIN32
static DWORD WINAPI demoThread(void * connection) { demoServe((Socket)(UINT_PTR)connection); return 0; }
static DWORD WINAPI demoAccept(void * server)
{
	while (demoAnswer != NULL) /* Always */
	{
		Socket connection = accept((Socket)(UINT_PTR)server, NULL, NULL);
		HANDLE thread;
		if (connection == INVALID_SOCKET) continue;
		thread = CreateThread(NULL, 0, demoThread, (void *)(UINT_PTR)connection, 0, NULL);
		if (thread == NULL) demoClose(connection);
		else CloseHandle(thread);
	}
	return 0;
}
#else
static void * demoThread(void * connection) { demoServe((int)(long)connection); return NULL; }
static void * demoAccept(void * server)
{
	while (demoAnswer != NULL) /* Always */
	{
		Socket connection = accept((int)(long)server, NULL, NULL);
		pthread_t thread;
		if (connection < 0) continue;
		if (pthread_create(&thread, NULL, demoThread, (void *)(long)connection) != 0) demoClose(connection);
		else pthread_detach(thread);
	}
	return NULL;
}
#endif

/* Use Edge or Chrome to show the page in its own window, or else the usual browser */
static void demoOpenWindow(const char * address)
{
#ifdef _WIN32
	char arguments[200];
	snprintf(arguments, sizeof(arguments), "--app=%s --window-size=1240,840", address);
	if ((INT_PTR)ShellExecuteA(NULL, "open", "msedge.exe", arguments, NULL, SW_SHOWNORMAL) > 32) return;
	if ((INT_PTR)ShellExecuteA(NULL, "open", "chrome.exe", arguments, NULL, SW_SHOWNORMAL) > 32) return;
	ShellExecuteA(NULL, "open", address, NULL, NULL, SW_SHOWNORMAL);
#else
	char command[600];
#ifdef __APPLE__
	snprintf(command, sizeof(command), "open -na 'Google Chrome' --args --app=%s --window-size=1240,840 2>/dev/null || open %s", address, address);
#else
	snprintf(command, sizeof(command), "for b in google-chrome chromium microsoft-edge; do if command -v $b >/dev/null; then "
		"$b --app=%s --window-size=1240,840 >/dev/null 2>&1 & exit; fi; done; xdg-open %s &", address, address);
#endif
	if (system(command) != 0) printf("Open that address in a browser.\n");
#endif
}

/* Go to the folder of the program, so that the names of the pages can be relative to it */
static void demoGoToProgram(const char * program)
{
#ifdef _WIN32
	wchar_t folder[MAX_PATH];
	DWORD length = GetModuleFileNameW(NULL, folder, MAX_PATH);
	(void)program;
	while (length > 0 && length < MAX_PATH && folder[length - 1] != L'\\') length--;
	if (length == 0 || length >= MAX_PATH) return;
	folder[length] = L'\0';
	SetCurrentDirectoryW(folder);
#else
	char folder[1000];
	const char * end = strrchr(program, '/');
	if (end == NULL || end == program || (size_t)(end - program) >= sizeof(folder)) return;
	memcpy(folder, program, (size_t)(end - program));
	folder[end - program] = '\0';
	if (chdir(folder) != 0) return;
#endif
}
static int demoHasPages(const char * folder)
{
	size_t size;
	char * page;
	snprintf(demoWeb, sizeof(demoWeb), "%s", folder);
	page = demoReadFile("index.html", &size);
	free(page);
	return page != NULL;
}

/* Returns the exit code of the program.  web is where the pages are if they are not near the program. */
static int runDemonstration(int count, char ** arguments, const char * web, AnswerFunction answer)
{
	int i, port = 0, always = 0;
	const char * chosen = NULL;
	char address[60];
	Socket server;
	struct sockaddr_in place;
#ifdef _WIN32
	int length = sizeof(place);
	WSADATA data;
	HANDLE thread;
	if (WSAStartup(MAKEWORD(2, 2), &data) != 0) return 1;
#else
	socklen_t length = sizeof(place);
	pthread_t thread;
	signal(SIGPIPE, SIG_IGN); /* The browser can close a connection at any time */
#endif
	for (i = 1; i < count; i++)
	{
		if (strcmp(arguments[i], "--serve") == 0) always = 1;
		else if (strcmp(arguments[i], "--port") == 0 && i + 1 < count) port = atoi(arguments[++i]);
		else if (strcmp(arguments[i], "--web") == 0 && i + 1 < count) chosen = arguments[++i];
	}
	demoAnswer = answer;
	if (chosen == NULL) demoGoToProgram(arguments[0]);
	/* The second one is from build/demos/Release */
	if (chosen != NULL ? !demoHasPages(chosen) : !demoHasPages("web") && !demoHasPages("../../../demos/web") && !demoHasPages(web))
	{
		fprintf(stderr, "The pages were not found in %s.  Give their folder with --web.\n", demoWeb);
		return 1;
	}
	server = socket(AF_INET, SOCK_STREAM, 0);
	memset(&place, 0, sizeof(place));
	place.sin_family = AF_INET;
	place.sin_addr.s_addr = htonl(INADDR_LOOPBACK); /* Only from this computer */
	place.sin_port = htons((unsigned short)port);
	if (bind(server, (struct sockaddr *)&place, sizeof(place)) != 0 || listen(server, 64) != 0 || getsockname(server, (struct sockaddr *)&place, &length) != 0)
	{
		fprintf(stderr, "Port %d is not available\n", port);
		return 1;
	}
	snprintf(address, sizeof(address), "http://127.0.0.1:%d/", ntohs(place.sin_port));
	printf("The demonstration is at %s\nIt stops when you close its window, or press Ctrl+C here.\n", address);
	fflush(stdout);
#ifdef _WIN32
	thread = CreateThread(NULL, 0, demoAccept, (void *)(UINT_PTR)server, 0, NULL);
	if (thread == NULL) return 1;
#else
	if (pthread_create(&thread, NULL, demoAccept, (void *)(long)server) != 0) return 1;
#endif
	if (!always) demoOpenWindow(address);
	for (;;)
	{
		double stopAt = demoStopAt;
		if (!always && stopAt != 0 && demoSeconds() > stopAt) return 0;
#ifdef _WIN32
		Sleep(200);
#else
		usleep(200000);
#endif
	}
}
#endif
