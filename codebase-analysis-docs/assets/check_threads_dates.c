#include "LocalDatetimeDLL/LocalDatetime.h"
#ifdef _WIN32
#include <windows.h>
#else
#include <pthread.h>
#endif
/* 8 threads each do arithmetic, conversions and formatting with a different date, and compare with the results of one thread */
#define T 8
#define N 400000
static long wrong[T];
static char expected[T][3][130];
static void results(int t, char text[3][130])
{
	uint8_t month = (uint8_t)(1 + t), day = (uint8_t)(3 + 2 * t);
	LocalDatetime ldt = createLocalDatetime(0, 2019, month, day, 12, 0, 0, 0, 0, 1, 5, 0, "Asia/Tokyo", 'w', 0, 1);
	UncertainDouble ud = createUncertainDouble(1.25 + t, 0.01, 2);
	asStringLocalDatetime(translateLocalDatetime(ldt, "America/New_York", 'w'), text[0]);
	asStringDateCoords(convertToUTCGregorian(convertToJulian(createDateCoords(0, 2019, month, day, 0))), text[1]);
	strcpy_s(text[2], 130, asStringUncertainDouble(multiplyUncertainDoubles(ud, ud)));
}
static void work(int t)
{
	UTCDatetime utc = createUTCDatetime(0, 2019, (uint8_t)(1 + t), (uint8_t)(3 + 2 * t), 12, 0, 0, 0, 0, 99, 0, 0, 1), sum;
	TAIRelDatetime hour = createTAIRelDatetime(0, 0, 1, 0, 0, 0, 0, 0, 99, 0);
	char text[3][130];
	int i, j;
	for (i = 0; i < N; i++)
	{
		sum = addRelToUTCDatetime(utc, hour, 1);
		if (sum.month != 1 + t || sum.dayOfMonth != 3 + 2 * t || sum.hour != 13) wrong[t]++;
		if (i % 16 == 0)
		{
			results(t, text);
			for (j = 0; j < 3; j++) if (strcmp(text[j], expected[t][j]) != 0) wrong[t]++;
		}
	}
}
#ifdef _WIN32
static DWORD WINAPI start(LPVOID t) { work((int)(size_t)t); return 0; }
static void runAll(void)
{
	HANDLE h[T];
	int t;
	for (t = 0; t < T; t++) if ((h[t] = CreateThread(0, 0, start, (LPVOID)(size_t)t, 0, 0)) == NULL) exit(99);
	WaitForMultipleObjects(T, h, TRUE, INFINITE);
}
#else
static void * start(void * t) { work((int)(size_t)t); return 0; }
static void runAll(void)
{
	pthread_t h[T];
	int t;
	for (t = 0; t < T; t++) if (pthread_create(&h[t], 0, start, (void *)(size_t)t)) exit(99);
	for (t = 0; t < T; t++) pthread_join(h[t], 0);
}
#endif
int main(void)
{
	long total = 0;
	int t;
	for (t = 0; t < T; t++) results(t, expected[t]);
	runAll();
	for (t = 0; t < T; t++) total += wrong[t];
	printf("wrong results with %d threads: %ld\n", T, total);
	return total != 0;
}
