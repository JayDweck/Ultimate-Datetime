// The C++ demonstration.  It answers questions from the pages in the web folder, which it opens in a window.
//
//   cpp_demo                       Show the window
//   cpp_demo --port 8123 --serve   Only answer questions, for a test or another browser
//
// README.md says how to build it.
#ifdef _WIN32
#define NOMINMAX
#define WIN32_LEAN_AND_MEAN
#include <winsock2.h>
#include <windows.h>
#include <shellapi.h>
using Socket = SOCKET;
#else
#include <csignal>
#include <netinet/in.h>
#include <sys/socket.h>
#include <sys/time.h>
#include <unistd.h>
using Socket = int;
#endif
#include "ultimate_datetime.hpp"
#include <atomic>
#include <chrono>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <fstream>
#include <functional>
#include <iostream>
#include <iterator>
#include <map>
#include <optional>
#include <sstream>
#include <thread>
using namespace ultimate_datetime;

// Text -------------------------------------------------------------------------------------------------------------------

static std::string replaceAll(std::string text, const std::string & from, const std::string & to)
{
	for (size_t i = 0; (i = text.find(from, i)) != std::string::npos; i += to.size()) text.replace(i, from.size(), to);
	return text;
}
template <class T> std::string text(const T & value) { return replaceAll(value.str(), "+/-", "\xC2\xB1"); }
static std::string text(bool value) { return value ? "true" : "false"; }
static std::string text(size_t value) { return std::to_string(value); }

static std::string quote(const std::string & value)
{
	std::string result = "\"";
	for (char c : value)
	{
		if (c == '"' || c == '\\') result += '\\';
		if (c == '\n') result += "\\n";
		else result += c;
	}
	return result + "\"";
}
static std::string number(double value)
{
	char buffer[40];
	std::snprintf(buffer, sizeof(buffer), "%.17g", value);
	return buffer;
}
static std::string list(const std::vector<std::string> & items)
{
	std::string result;
	for (const std::string & item : items) result += (result.empty() ? "" : ",") + item;
	return "[" + result + "]";
}
// An object, from names and values that are already JSON
static std::string object(const std::vector<std::pair<std::string, std::string>> & items)
{
	std::string result;
	for (const auto & item : items) result += (result.empty() ? "" : ",") + quote(item.first) + ":" + item.second;
	return "{" + result + "}";
}
static std::vector<std::string> split(const std::string & value, char separator)
{
	std::vector<std::string> parts;
	std::string part;
	for (std::istringstream stream(value); std::getline(stream, part, separator);) parts.push_back(part);
	return parts;
}

// The answers ------------------------------------------------------------------------------------------------------------

using Values = std::map<std::string, std::string>;

static std::string info(const Values &)
{
	std::vector<std::string> names;
	for (const std::string & zone : timeZones()) names.push_back(quote(zone));
	return object({ { "language", "\"C++\"" }, { "zones", list(names) } });
}

static std::string step(const std::string & code, const std::string & result, bool failed)
{
	return object({ { "code", quote(code) }, { "result", quote(result) }, { "failed", failed ? "true" : "false" } });
}
static std::string run(const char * code, const std::function<std::string()> & function)
{
	try { return step(code, function(), false); }
	catch (const DatetimeError & error) { return step(code, error.what(), true); }
}
// Run some code, and show it.  SET also keeps the result.
#define SHOW(...) steps.push_back(run(#__VA_ARGS__, [&] { return text(__VA_ARGS__); }));
#define SET(name, ...) auto name = __VA_ARGS__; steps.push_back(step("auto " #name " = " #__VA_ARGS__, text(name), false));

static std::string tour(const Values &)
{
	std::vector<std::string> steps;
	SET(meet, LocalDatetime({ 2019, 7, 23, 10 }, "America/New_York", Options().precision(Precision::Minute, 1)))
	SHOW(meet.toZone("Europe/London"))
	SHOW(meet.toZone("Asia/Kathmandu"))
	SHOW(meet.toUtc())
	SHOW(sizeof(meet))
	SET(depart, LocalDatetime({ 2019, 7, 23, 19, 30 }, "America/New_York", Options().precision(Precision::Minute, 5)))
	SET(arrive, LocalDatetime({ 2019, 7, 24, 7, 35 }, "Europe/London", Options().precision(Precision::Minute, 5)))
	SHOW(arrive - depart)
	SET(noon, LocalDatetime({ 2019, 11, 2, 12 }, "America/New_York", Options().precision(Precision::Minute, 1)))
	SHOW(noon + TAIRelDatetime::days(1))
	SHOW(noon + RelCalCoords::ofDays(1))
	SHOW(LocalDatetime({ 2019, 11, 3, 1, 30 }, "America/New_York"))
	SET(first, LocalDatetime({ 2019, 11, 3, 1, 30 }, "America/New_York", Options().occurrence(Occurrence::First)))
	SET(second, LocalDatetime({ 2019, 11, 3, 1, 30 }, "America/New_York", Options().occurrence(Occurrence::Second)))
	SHOW(second - first)
	SHOW(LocalDatetime({ 2019, 3, 10, 2, 30 }, "America/New_York"))
	SHOW(LocalDatetime({ 1870, 5, 15, 4 }, "America/Chicago").toZone("America/New_York"))
	SHOW(CalCoords({ 2019, 1, 31 }) + RelCalCoords::ofMonths(1))
	SHOW(CalCoords({ 2019, 1, 31 }) + RelCalCoords::ofMonths(1, EndOfMonth::NDONM))
	SHOW(CalCoords({ 2019, 7, 23 }) - CalCoords({ 1776, 7, 4 }))
	SHOW(DateCoords::fromWeekdayRule(2019, 11, 4, Weekday::Thursday))
	SET(holiday, LocalDatetime({ 2019, 7, 4 }, "America/New_York", Options().precision(Precision::Day, 1)))
	SET(paris, LocalDatetime({ 2019, 7, 4, 15 }, "Europe/Paris", Options().precision(Precision::Second, 1)))
	SHOW(holiday.canEqual(paris))
	SHOW(holiday.mustEqual(paris))
	SHOW(holiday < paris)
	SHOW(holiday.canBeLess(paris))
	SET(a, UncertainDouble(10, 1, 2))
	SET(b, UncertainDouble(8, 1, 1))
	SHOW(a + b)
	SHOW(a * b)
	SHOW(TAIRelDatetime({ 0, 3 }, Precision::Minute, 1) / TAIRelDatetime::hours(2))
	SHOW(UTCDatetime({ 1582, 10, 4, 12 }, Options().precision(Precision::Day)) + RelCalCoords::ofDays(1))
	SHOW(UTCDatetime({ 1582, 10, 5 }))
	SHOW(CalCoords({ 1752, 9, 1 }, Calendar::Britain) + RelCalCoords::ofDays(2))
	SHOW(DateCoords(1712, 2, 30, Calendar::Swedish).toGregorian())
	SHOW(DateCoords(1917, 10, 25, Calendar::Russia).toGregorian())
	SHOW(UTCDatetime({ 2016, 12, 31, 23, 59, 60 }))
	SHOW(UTCDatetime({ 2017, 1, 1 }) - UTCDatetime({ 2016, 12, 31, 23, 59, 59 }))
	SHOW(UTCDatetime({ 2016, 12, 31, 23, 58, 60 }))
	SET(before, UTCDatetime({ 1964, 3, 31, 23, 59, 59 }))
	SHOW(UTCDatetime({ 1964, 4, 1 }) - before)
	SHOW(UTCDatetime({ -4539999999 }, Options().precision(Precision(12), 5)))
	SHOW(UTCDatetime({ 99999999999, 12, 31, 23, 59, 59, 999999999, 999999999 }))
	SHOW(TAIRelDatetime({ 0, 0, 0, 0, 0, 1 }))
	return object({ { "steps", list(steps) } });
}

// The time from the page, and whether it happened twice
static LocalDatetime readLocal(const std::string & value, bool & repeated)
{
	std::vector<std::string> parts = split(value, ',');
	std::int64_t n[8];
	for (int i = 0; i < 8; i++) n[i] = std::stoll(parts.at(i));
	Fields fields{ n[0], n[1], n[2], n[3], n[4], n[5] };
	Options options = Options().precision(Precision(static_cast<int>(n[6])), static_cast<int>(n[7]));
	repeated = false;
	try { return LocalDatetime(fields, parts.at(8), options); }
	catch (const RepeatedTimeError &)
	{
		repeated = true;
		return LocalDatetime(fields, parts.at(8), options.occurrence(parts.at(9) == "2" ? Occurrence::Second : Occurrence::First));
	}
}
static std::string failure(const std::string & reason) { return object({ { "error", quote(reason) } }); }
template <class T> DateCoords dateOf(const T & time) { return time.calCoords().date(); }
template <class T> double difference(const T & b, const T & a)
{
	return static_cast<double>(static_cast<std::int64_t>(b.tai().seconds - a.tai().seconds)) +
		(static_cast<double>(b.tai().attoseconds) - static_cast<double>(a.tai().attoseconds)) * 1e-18;
}
static int order(const DateCoords & a, const DateCoords & b) { return (a > b) - (a < b); }

static std::string now(const Values & values)
{
	try
	{
		LocalDatetime t = LocalDatetime::now(values.at("zone"), Precision::Second, 1);
		std::vector<std::string> parts;
		for (std::int64_t n : { static_cast<std::int64_t>(t.year()), static_cast<std::int64_t>(t.month()), static_cast<std::int64_t>(t.day()),
			static_cast<std::int64_t>(t.hour()), static_cast<std::int64_t>(t.minute()), static_cast<std::int64_t>(t.second()), std::int64_t(0), std::int64_t(1) })
			parts.push_back(std::to_string(n));
		parts.push_back(quote(t.zone()));
		parts.push_back(t.occurrence() == Occurrence::Second ? "2" : "1");
		return object({ { "time", list(parts) } });
	}
	catch (const DatetimeError & error) { return failure(error.what()); }
}

static std::string zones(const Values & values)
{
	try
	{
		bool repeated;
		LocalDatetime time = readLocal(values.at("a"), repeated);
		std::vector<std::string> cards;
		for (const std::string & zone : split(values.at("zones"), ','))
		{
			try
			{
				LocalDatetime t = time.toZone(zone);
				cards.push_back(object({ { "zone", quote(t.zone()) }, { "hour", std::to_string(t.hour()) }, { "minute", std::to_string(t.minute()) },
					{ "second", std::to_string(t.second()) }, { "date", quote(text(t.date())) }, { "day", std::to_string(order(t.date(), time.date())) },
					{ "offset", number(t.utcOffset().totalSeconds()) }, { "saving", std::to_string(t.daylightSavingMinutes()) } }));
			}
			catch (const DatetimeError &) {} // There is no such zone, or it would be before the Big Bang or after the last year
		}
		return object({ { "utc", quote(text(time.toUtc())) }, { "repeated", repeated ? "true" : "false" }, { "cards", list(cards) } });
	}
	catch (const DatetimeError & error) { return object({ { "error", quote(error.what()) }, { "repeated", "false" } }); }
}

static std::string arithmetic(const Values & values)
{
	std::int64_t n = std::stoll(values.at("n"));
	std::string unit = values.at("unit");
	bool repeatedA = false, repeatedB = false;
	auto start = [&] { return readLocal(values.at("a"), repeatedA); };
	auto end = [&] { return readLocal(values.at("b"), repeatedB); };
	auto attempt = [](const std::function<std::string()> & function)
	{
		try { return object({ { "text", quote(function()) } }); }
		catch (const DatetimeError & error) { return failure(error.what()); }
	};
	if (unit == "weeks")
	{
		n *= 7;
		unit = "days";
	}
	TAIRelDatetime::Parts length;
	RelCalCoords::Parts calendar;
	if (unit == "seconds") length.seconds = calendar.seconds = n;
	else if (unit == "minutes") length.minutes = calendar.minutes = n;
	else if (unit == "hours") length.hours = calendar.hours = n;
	else if (unit == "days") length.days = calendar.days = n;
	else if (unit == "months") calendar.months = n;
	else calendar.years = n;
	std::string exact = unit == "months" || unit == "years" ? failure("A month or a year has no exact length") :
		attempt([&] { return text(start() + TAIRelDatetime(length)); });
	std::string period = attempt([&] { return text(start() + RelCalCoords(calendar, values.at("next") == "1" ? EndOfMonth::NDONM : EndOfMonth::LDOM)); });
	std::string exactBetween = attempt([&] { LocalDatetime last = end(); return text(last - start()); });
	std::string periodBetween = attempt([&] { LocalDatetime last = end(); return text(last.calCoords() - start().calCoords()); });
	return object({ { "exact", exact }, { "period", period }, { "exactBetween", exactBetween }, { "periodBetween", periodBetween },
		{ "repeatedA", repeatedA ? "true" : "false" }, { "repeatedB", repeatedB ? "true" : "false" } });
}

static std::string compare(const Values & values)
{
	try
	{
		bool repeated;
		UTCDatetime a = readLocal(values.at("a"), repeated).toUtc(), b = readLocal(values.at("b"), repeated).toUtc();
		std::vector<std::string> tests, codes;
#define TEST(name) tests.push_back(a.name(b) ? "true" : "false"); codes.push_back("\"a." #name "(b)\"");
		TEST(mustEqual) TEST(mayNotEqual) TEST(canEqual) TEST(cannotEqual) TEST(isEqualMidpoint) TEST(isNotEqualMidpoint) TEST(isEqualRange)
		TEST(isNotEqualRange) TEST(mustBeLess) TEST(mustBeGreater) TEST(canBeLess) TEST(canBeGreater) TEST(isLessMidpoint) TEST(isGreaterMidpoint)
		TEST(mustBeLessOrEqual) TEST(mustBeGreaterOrEqual) TEST(mayBeLessOrEqual) TEST(mayBeGreaterOrEqual) TEST(isLessOrEqualMidpoint)
		TEST(isGreaterOrEqualMidpoint)
		auto side = [](const UTCDatetime & t) { return object({ { "text", quote(text(t)) }, { "size", number(t.uncertaintySeconds()) } }); };
		return object({ { "a", side(a) }, { "b", side(b) }, { "difference", number(difference(b, a)) }, { "tests", list(tests) }, { "codes", list(codes) } });
	}
	catch (const DatetimeError & error) { return failure(error.what()); }
}

static std::string calendar(const Values & values)
{
	std::vector<DateCoords> dates;
	Calendar which = Calendar(std::stoul(values.at("calendar")));
	for (int i = 1; i <= 31; i++)
	{
		try { dates.push_back(DateCoords(std::stoll(values.at("year")), std::stoi(values.at("month")), i, which)); }
		catch (const DatetimeError &) {}
	}
	if (dates.empty()) return failure("This month is before the Big Bang or after the last year");
	DateCoords date = dates.front();
	std::vector<std::string> days, others;
	for (const DateCoords & d : dates)
	{
		if (d.day() == std::stoi(values.at("day"))) date = d;
		days.push_back(list({ std::to_string(d.day()), std::to_string(static_cast<int>(d.dayOfWeek())) }));
	}
	for (Calendar other : { Calendar::Gregorian, Calendar::Julian, Calendar::Swedish, Calendar::Britain, Calendar::Russia, Calendar::Greece })
	{
		try { others.push_back(quote(text(date.toCalendar(other)))); }
		catch (const DatetimeError & error) { others.push_back(quote(error.what())); }
	}
	return object({ { "days", list(days) }, { "day", std::to_string(date.day()) }, { "text", quote(text(date)) },
		{ "weekday", std::to_string(static_cast<int>(date.dayOfWeek())) }, { "dayOfYear", std::to_string(date.dayOfYear()) }, { "others", list(others) } });
}

static std::string leaps(const Values &)
{
	std::vector<std::string> found;
	for (int year = 1972; year < 2030; year++) for (int month : { 6, 12 })
	{
		try
		{
			UTCDatetime leap({ year, month, month == 6 ? 30 : 31, 23, 59, 60 }), start = leap - TAIRelDatetime::seconds(3);
			std::vector<std::string> ticks;
			for (int n = 0; n < 9; n++)
			{
				UTCDatetime t = start + TAIRelDatetime::seconds(n);
				ticks.push_back(list({ quote(text(dateOf(t))), std::to_string(t.hour()), std::to_string(t.minute()), std::to_string(t.second()),
					std::to_string(std::lround((t - start).totalSeconds())) }));
			}
			found.push_back(object({ { "date", quote(text(dateOf(leap))) }, { "year", std::to_string(year) }, { "month", std::to_string(month) }, { "ticks", list(ticks) } }));
		}
		catch (const DatetimeError &) {} // An ordinary day
	}
	return object({ { "leaps", list(found) } });
}

static std::string timeline(const Values &)
{
	UTCDatetime today = UTCDatetime::now(Precision::Second, 1);
	std::vector<std::string> events;
	auto add = [&](const std::string & code, const UTCDatetime & t)
	{
		double years = difference(t, today) / (365.2425 * 86400);
		char fraction[24];
		std::snprintf(fraction, sizeof(fraction), "%018llu", static_cast<unsigned long long>(t.tai().attoseconds));
		events.push_back(object({ { "code", quote(code) }, { "text", quote(text(t)) }, { "years", number(years) },
			{ "distance", quote(text(years < 0 ? today - t : t - today)) }, { "tai", quote(std::to_string(t.tai().seconds) + fraction) } }));
	};
#define EVENT(...) add(#__VA_ARGS__, __VA_ARGS__);
	// The dates and uncertainties of the oldest events are approximate
	EVENT(UTCDatetime({ -13400000000 }, Options().precision(Precision(13), 2)))
	EVENT(UTCDatetime({ -4539999999 }, Options().precision(Precision(12), 5)))
	EVENT(UTCDatetime({ -574999999 }, Options().precision(Precision(12), 3)))
	EVENT(UTCDatetime({ -65999999 }, Options().precision(Precision::Megayear, 1)))
	EVENT(UTCDatetime({ -299999 }, Options().precision(Precision(9), 3)))
	EVENT(UTCDatetime({ -9499 }, Options().precision(Precision::Century, 5)))
	EVENT(UTCDatetime({ -2559 }, Options().precision(Precision::Decade, 3)))
	EVENT(UTCDatetime({ 1450 }, Options().precision(Precision::Year, 5)))
	EVENT(UTCDatetime({ 1903, 12, 17, 15, 35 }, Options().precision(Precision::Minute, 1)))
	EVENT(UTCDatetime({ 1969, 7, 20, 20, 17, 40 }, Options().precision(Precision::Second, 1)))
	EVENT(UTCDatetime({ 2016, 12, 31, 23, 59, 60 }))
	EVENT(UTCDatetime({ 2061, 7, 28 }, Options().precision(Precision::Day, 1)))
	EVENT(UTCDatetime({ 5000000000 }, Options().precision(Precision::Gigayear, 1)))
	EVENT(UTCDatetime({ 99999999999, 12, 31 }))
	return object({ { "events", list(events) } });
}

static std::string ping(const Values &) { return "{}"; }

// The server and the window ----------------------------------------------------------------------------------------------

static double seconds() { return std::chrono::duration<double>(std::chrono::steady_clock::now().time_since_epoch()).count(); }
static std::atomic<double> stopAt{ HUGE_VAL };

static std::string decode(const std::string & value)
{
	std::string result;
	for (size_t i = 0; i < value.size(); i++)
	{
		if (value[i] == '%' && i + 2 < value.size())
		{
			result += static_cast<char>(std::strtol(value.substr(i + 1, 2).c_str(), nullptr, 16));
			i += 2;
		}
		else result += value[i] == '+' ? ' ' : value[i];
	}
	return result;
}

static std::string answer(const std::string & name, const std::string & query)
{
	static const std::map<std::string, std::function<std::string(const Values &)>> answers = { { "ping", ping }, { "info", info }, { "tour", tour }, { "now", now },
		{ "zones", zones }, { "arithmetic", arithmetic }, { "compare", compare }, { "calendar", calendar }, { "leaps", leaps }, { "timeline", timeline } };
	double start = seconds();
	std::string result;
	try
	{
		Values values;
		for (const std::string & pair : split(query, '&'))
		{
			size_t equals = pair.find('=');
			if (equals != std::string::npos) values[decode(pair.substr(0, equals))] = decode(pair.substr(equals + 1));
		}
		result = answers.at(name)(values);
	}
	catch (const std::exception & error) { result = object({ { "problem", quote(error.what()) } }); }
	result.pop_back();
	return result + (result == "{" ? "" : ",") + "\"ms\":" + number((seconds() - start) * 1000) + "}";
}

static void closeSocket(Socket connection)
{
#ifdef _WIN32
	closesocket(connection);
#else
	close(connection);
#endif
}

static void serve(Socket connection, const std::string & web)
{
	std::string request;
	char buffer[4096];
	while (request.find("\r\n\r\n") == std::string::npos && request.size() < 65536)
	{
		int count = static_cast<int>(recv(connection, buffer, sizeof(buffer), 0));
		if (count <= 0) return closeSocket(connection); // The browser opens some connections that it does not use
		request.append(buffer, static_cast<size_t>(count));
	}
	std::vector<std::string> words = split(request.substr(0, request.find("\r\n")), ' ');
	std::string address = words.size() > 1 ? words[1] : "/", path = address.substr(0, address.find('?')), body, status = "200 OK", kind = "application/json";
	static const std::map<std::string, std::pair<std::string, std::string>> files = { { "/", { "index.html", "text/html" } }, { "/style.css", { "style.css", "text/css" } },
		{ "/app.js", { "app.js", "text/javascript" } }, { "/text.json", { "text.json", "application/json" } } };
	stopAt = HUGE_VAL;
	if (path == "/api/quit") stopAt = seconds() + 3; // The page is closing.  Stop soon, unless there is another request, such as when it is reloaded.
	else if (files.count(path) != 0)
	{
		std::ifstream file(web + "/" + files.at(path).first, std::ios::binary);
		body.assign(std::istreambuf_iterator<char>(file), std::istreambuf_iterator<char>());
		kind = files.at(path).second;
	}
	else if (path.rfind("/api/", 0) == 0) body = answer(path.substr(5), path.size() < address.size() ? address.substr(path.size() + 1) : "");
	else status = "404 Not Found";
	std::string reply = "HTTP/1.1 " + status + "\r\nContent-Type: " + kind + "; charset=utf-8\r\nContent-Length: " + std::to_string(body.size()) +
		"\r\nCache-Control: no-store\r\nConnection: close\r\n\r\n" + body;
	for (size_t sent = 0; sent < reply.size();)
	{
		int count = static_cast<int>(send(connection, reply.data() + sent, static_cast<int>(reply.size() - sent), 0));
		if (count <= 0) break;
		sent += static_cast<size_t>(count);
	}
	closeSocket(connection);
}

// Use Edge or Chrome to show the page in its own window, or else the usual browser
static void openWindow(const std::string & address)
{
#ifdef _WIN32
	std::string arguments = "--app=" + address + " --window-size=1240,840";
	for (const char * browser : { "msedge.exe", "chrome.exe" })
		if (reinterpret_cast<INT_PTR>(ShellExecuteA(nullptr, "open", browser, arguments.c_str(), nullptr, SW_SHOWNORMAL)) > 32) return;
	ShellExecuteA(nullptr, "open", address.c_str(), nullptr, nullptr, SW_SHOWNORMAL);
#else
#ifdef __APPLE__
	std::string command = "open -na 'Google Chrome' --args --app=" + address + " --window-size=1240,840 2>/dev/null || open " + address;
#else
	std::string command = "for b in google-chrome chromium microsoft-edge; do if command -v $b >/dev/null; then $b --app=" + address +
		" --window-size=1240,840 >/dev/null 2>&1 & exit; fi; done; xdg-open " + address + " &";
#endif
	if (std::system(command.c_str()) != 0) std::cout << "Open that address in a browser." << std::endl;
#endif
}

int main(int count, char ** arguments)
{
	int port = 0;
	bool always = false;
	std::string web = WEB_FOLDER;
	for (int i = 1; i < count; i++)
	{
		std::string argument = arguments[i];
		if (argument == "--serve") always = true;
		else if (argument == "--port" && i + 1 < count) port = std::atoi(arguments[++i]);
		else if (argument == "--web" && i + 1 < count) web = arguments[++i];
	}
	if (!std::ifstream(web + "/index.html"))
	{
		std::cerr << "The pages were not found in " << web << ".  Give their folder with --web." << std::endl;
		return 1;
	}
#ifdef _WIN32
	WSADATA data;
	if (WSAStartup(MAKEWORD(2, 2), &data) != 0) return 1;
#else
	std::signal(SIGPIPE, SIG_IGN); // The browser can close a connection at any time
#endif
	Socket server = socket(AF_INET, SOCK_STREAM, 0);
	sockaddr_in place = {};
	place.sin_family = AF_INET;
	place.sin_addr.s_addr = htonl(INADDR_LOOPBACK); // Only from this computer
	place.sin_port = htons(static_cast<unsigned short>(port));
	if (bind(server, reinterpret_cast<sockaddr *>(&place), sizeof(place)) != 0 || listen(server, 16) != 0)
	{
		std::cerr << "Port " << port << " is not available" << std::endl;
		return 1;
	}
#ifdef _WIN32
	int size = sizeof(place);
#else
	socklen_t size = sizeof(place);
#endif
	getsockname(server, reinterpret_cast<sockaddr *>(&place), &size);
	std::string address = "http://127.0.0.1:" + std::to_string(ntohs(place.sin_port)) + "/";
	std::cout << "The demonstration is at " << address << "\nIt stops when you close its window, or press Ctrl+C here." << std::endl;
	std::thread([=]
	{
		for (;;)
		{
			Socket connection = accept(server, nullptr, nullptr);
#ifdef _WIN32
			if (connection == INVALID_SOCKET) continue;
#else
			if (connection < 0) continue;
#endif
			std::thread(serve, connection, web).detach();
		}
	}).detach();
	if (!always) openWindow(address);
	while (always || seconds() < stopAt) std::this_thread::sleep_for(std::chrono::milliseconds(200));
	std::cout.flush();
	std::_Exit(0); // Without waiting for the other threads
}
