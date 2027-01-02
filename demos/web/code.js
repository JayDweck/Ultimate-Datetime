// The code for what a page just did, in the chosen language, with the values on the page.  It is an illustration: the
// programs in the demos folder do the same, but also prepare the results for the page.
"use strict";

// A time on the page is text: year, month, day, hour, minute, second, precision, uncertainty, zone, occurrence
function timeParts(text) {
  const parts = text.split(","), [year, month, day, hour, minute, second, precision, uncertainty] = parts.slice(0, 8).map(Number);
  const time = [hour, minute, second];
  while (time.length && !time[time.length - 1]) time.pop(); // Every language has 0 as the default
  return { year, month, day, hour, minute, second, time, precision, uncertainty, zone: parts[8], occurrence: Number(parts[9]) };
}

const PRECISION_NAMES = { "14": "Gigayear", "11": "Megayear", "8": "Millennium", "7": "Century", "6": "Decade", "5": "Year", "4": "Month", "3": "Day", "2": "Hour",
  "1": "Minute", "0": "Second", "-3": "Millisecond", "-6": "Microsecond", "-9": "Nanosecond" };
const precisionName = (code, form, other) => code in PRECISION_NAMES ? form(PRECISION_NAMES[code]) : other(code);
const quoted = text => JSON.stringify(text);
// The C library has billions of years in a number of their own
const gigayears = year => [Math.trunc(year / 1e9), year % 1e9];
// A name for a variable, such as newYorkTime
const variable = zone => zone.split("/").pop().replace(/[^A-Za-z0-9]+/g, " ").trim().toLowerCase().split(" ")
  .map((word, i) => i ? word[0].toUpperCase() + word.slice(1) : word).join("") + "Time";

// Lengths for the languages whose smaller units do not carry into larger ones.  BigInt, as the amounts can be very large.
function lengthParts(n, unit) {
  const size = BigInt(Math.abs(n)), SECONDS = { seconds: 1n, minutes: 60n, hours: 3600n, days: 86400n, weeks: 604800n };
  if (unit === "months" || unit === "years") {
    const months = unit === "years" ? size * 12n : size;
    return { negative: n < 0, years: months / 12n, months: months % 12n };
  }
  const all = size * SECONDS[unit];
  return { negative: n < 0, days: all / 86400n, hours: all / 3600n % 24n, minutes: all / 60n % 60n, seconds: all % 60n };
}
// Weeks are 7 days
const wholeUnits = (n, unit) => unit === "weeks" ? [7 * n, "days"] : [n, unit];
const title = word => word[0].toUpperCase() + word.slice(1);
const GIGA = 1000000000n;
const calendarName = code => CALENDARS.find(calendar => calendar[1] === code)[0];

// How each language writes each thing.  name is the variable for the result.
const WRITERS = {
  Python: {
    comment: "#", start: "from ultimate_datetime import *",
    options: t => [...(t.precision !== 99 ? [`precision=${precisionName(t.precision, name => "Precision." + name.toUpperCase(), String)}`] : []), ...(t.uncertainty ? [`uncertainty=${t.uncertainty}`] : [])],
    local(name, t, repeated) {
      return `${name} = LocalDatetime(${[t.year, t.month, t.day, ...t.time, `zone=${quoted(t.zone)}`, ...this.options(t), ...(repeated ? [`occurrence=${t.occurrence}`] : [])].join(", ")})`;
    },
    utcTime(name, t) { return `${name} = UTCDatetime(${[t.year, t.month, t.day, ...t.time, ...this.options(t)].join(", ")})`; },
    now: zone => `time = LocalDatetime.now(${quoted(zone)}, precision=Precision.SECOND, uncertainty=1)`,
    utc: "time.to_utc()",
    zone: zone => `time.to_zone(${quoted(zone)})`,
    exact(n, unit) { const [size, name] = wholeUnits(n, unit); return `start + TAIRelDatetime(${name}=${size})`; },
    period(n, unit, next) { const [size, name] = wholeUnits(n, unit); return `start + RelCalCoords(${name}=${size}${next ? ", end_of_month=NDONM" : ""})`; },
    between: "end - start", periodBetween: "end.cal_coords - start.cal_coords",
    date: (y, m, d, c) => `date = DateCoords(${y}, ${m}, ${d}${c ? ", calendar=Calendar." + calendarName(c).toUpperCase() : ""})`,
    weekday: "date.day_of_week", dayOfYear: "date.day_of_year", calendar: c => `date.to_calendar(Calendar.${calendarName(c).toUpperCase()})`,
    seconds: n => `leap ${n < 0 ? "-" : "+"} TAIRelDatetime(seconds=${Math.abs(n)})`, minus: (a, b) => `${a} - ${b}`
  },
  R: {
    comment: "#", start: "library(ultimatedatetime)",
    options: t => [...(t.precision !== 99 ? [`precision = ${precisionName(t.precision, name => quoted(name.toLowerCase()), String)}`] : []), ...(t.uncertainty ? [`uncertainty = ${t.uncertainty}`] : [])],
    local(name, t, repeated) {
      return `${name} <- local_datetime(${[t.year, t.month, t.day, ...t.time, `zone = ${quoted(t.zone)}`, ...this.options(t), ...(repeated ? [`occurrence = ${t.occurrence}`] : [])].join(", ")})`;
    },
    utcTime(name, t) { return `${name} <- utc_datetime(${[t.year, t.month, t.day, ...t.time, ...this.options(t)].join(", ")})`; },
    now: zone => `time <- local_now(${quoted(zone)}, "second", 1)`,
    utc: "as_utc(time)",
    zone: zone => `to_zone(time, ${quoted(zone)})`,
    exact(n, unit) { const [size, name] = wholeUnits(n, unit); return `start + tai_rel_datetime(${name} = ${size})`; },
    period(n, unit, next) { const [size, name] = wholeUnits(n, unit); return `start + rel_cal_coords(${name} = ${size}${next ? ', end_of_month = "NDONM"' : ""})`; },
    between: "end - start", periodBetween: "as_cal_coords(end) - as_cal_coords(start)",
    date: (y, m, d, c) => `date <- date_coords(${y}, ${m}, ${d}${c ? ', "' + calendarName(c).toLowerCase() + '"' : ""})`,
    weekday: "date$day_of_week", dayOfYear: "date$day_of_year", calendar: c => `to_calendar(date, "${calendarName(c).toLowerCase()}")`,
    seconds: n => `leap ${n < 0 ? "-" : "+"} tai_rel_datetime(seconds = ${Math.abs(n)})`, minus: (a, b) => `${a} - ${b}`
  },
  Julia: {
    comment: "#", start: "using UltimateDatetime, Dates", end: "finish", // end is a word of the language
    options: t => [...["h", "min", "s"].flatMap((name, i) => t.time[i] ? [`${name}=${t.time[i]}`] : []), ...(t.precision !== 99 ? [`p=${t.precision}`] : []), ...(t.uncertainty ? [`u=${t.uncertainty}`] : [])],
    local(name, t, repeated) {
      const options = [...this.options(t), ...(repeated ? [`ba=${t.occurrence}`] : [])];
      return `${name} = LocalDatetime(${t.month}, ${t.day}, ${t.year}, ${quoted(t.zone)}${options.length ? "; " + options.join(", ") : ""})`;
    },
    utcTime(name, t) { return `${name} = UTCDatetime(${[`y=${t.year}`, `m=${t.month}`, `d=${t.day}`, ...this.options(t)].join(", ")})`; },
    now: zone => `time = now(LocalDatetime, ${quoted(zone)}, p=0, u=1)`,
    utc: "UTCDatetime(time)",
    zone: zone => `translate(time, tz=${quoted(zone)})`,
    exact(n, unit) { const [size, name] = wholeUnits(n, unit); return `start + TAIRelDatetime(${name}=${size})`; },
    period(n, unit, next) { const [size, name] = wholeUnits(n, unit); return `start + RelCalCoords(${name}=${size}${next ? ", eom=NDONM" : ""})`; },
    between: "finish - start", periodBetween: "CalCoords(finish) - CalCoords(start)",
    date: (y, m, d, c) => `date = DateCoords(${m}, ${d}, ${y}${c ? "; cal=:" + calendarName(c).toLowerCase() : ""})`,
    weekday: "dayname(date)", dayOfYear: "dayofyear(date)", calendar: c => `asCalendar(date, :${calendarName(c).toLowerCase()})`,
    seconds: n => `leap ${n < 0 ? "-" : "+"} TAIRelDatetime(s=${Math.abs(n)})`, minus: (a, b) => `${a} - ${b}`
  },
  JavaScript: {
    comment: "//", stop: ";", start: 'import { LocalDatetime, UTCDatetime, TAIRelDatetime, RelCalCoords, DateCoords } from "ultimate-datetime";',
    parts(t, ...more) {
      const time = ["hour", "minute", "second"].flatMap((name, i) => t.time[i] ? [`${name}: ${t.time[i]}`] : []);
      return `{ ${[...more, `year: ${t.year}`, `month: ${t.month}`, `day: ${t.day}`, ...time, ...(t.precision !== 99 ? [`precision: ${precisionName(t.precision, name => quoted(name.toLowerCase()), String)}`] : []),
        ...(t.uncertainty ? [`uncertainty: ${t.uncertainty}`] : [])].join(", ")} }`;
    },
    local(name, t, repeated) {
      const parts = this.parts(t, `zone: ${quoted(t.zone)}`);
      return `const ${name} = new LocalDatetime(${repeated ? parts.replace(/ }$/, `, occurrence: "${t.occurrence === 2 ? "second" : "first"}" }`) : parts});`;
    },
    utcTime(name, t) { return `const ${name} = new UTCDatetime(${this.parts(t)});`; },
    now: zone => `const time = LocalDatetime.now(${quoted(zone)}, { precision: "second", uncertainty: 1 });`,
    utc: "time.toUtc();",
    zone: zone => `time.toZone(${quoted(zone)});`,
    exact(n, unit) { const [size, name] = wholeUnits(n, unit); return `start.add(new TAIRelDatetime({ ${name}: ${size} }));`; },
    period(n, unit, next) { const [size, name] = wholeUnits(n, unit); return `start.add(new RelCalCoords({ ${name}: ${size}${next ? ', endOfMonth: "NDONM"' : ""} }));`; },
    between: "end.subtract(start);", periodBetween: "end.calCoords.subtract(start.calCoords);",
    date: (y, m, d, c) => `const date = new DateCoords({ year: ${y}, month: ${m}, day: ${d}${c ? `, calendar: "${calendarName(c).toLowerCase()}"` : ""} });`,
    weekday: "date.dayOfWeek;", dayOfYear: "date.dayOfYear;", calendar: c => `date.toCalendar("${calendarName(c).toLowerCase()}");`,
    seconds: n => `leap.${n < 0 ? "subtract" : "add"}(new TAIRelDatetime({ seconds: ${Math.abs(n)} }));`, minus: (a, b) => `${a}.subtract(${b});`
  },
  "C++": {
    comment: "//", stop: ";", start: '#include "ultimate_datetime.hpp"\nusing namespace ultimate_datetime;',
    options(t, repeated) {
      let options = "";
      const name = precisionName(t.precision, name => "Precision::" + name, code => `Precision(${code})`);
      if (t.precision !== 99) options += `.precision(${name}${t.uncertainty ? ", " + t.uncertainty : ""})`;
      if (repeated) options += `.occurrence(Occurrence::${t.occurrence === 2 ? "Second" : "First"})`;
      return options && ", Options()" + options;
    },
    local(name, t, repeated) { return `LocalDatetime ${name}({ ${[t.year, t.month, t.day, ...t.time].join(", ")} }, ${quoted(t.zone)}${this.options(t, repeated)});`; },
    utcTime(name, t) { return `UTCDatetime ${name}({ ${[t.year, t.month, t.day, ...t.time].join(", ")} }${this.options(t)});`; },
    now: zone => `LocalDatetime time = LocalDatetime::now(${quoted(zone)}, Precision::Second, 1);`,
    utc: "UTCDatetime utc = time.toUtc();",
    zone: zone => `LocalDatetime ${variable(zone)} = time.toZone(${quoted(zone)});`,
    exact(n, unit) { const [size, name] = wholeUnits(n, unit); return `LocalDatetime exact = start + TAIRelDatetime::${name}(${size});`; },
    period(n, unit, next) {
      const [size, name] = wholeUnits(n, unit);
      return `RelCalCoords::Parts parts;\nparts.${name} = ${size};\nLocalDatetime later = start + RelCalCoords(parts${next ? ", EndOfMonth::NDONM" : ""});`;
    },
    between: "TAIRelDatetime length = end - start;", periodBetween: "RelCalCoords period = end.calCoords() - start.calCoords();",
    date: (y, m, d, c) => `DateCoords date(${y}, ${m}, ${d}${c ? ", Calendar::" + calendarName(c) : ""});`,
    weekday: "Weekday weekday = date.dayOfWeek();", dayOfYear: "int day = date.dayOfYear();", calendar: c => `DateCoords ${calendarName(c).toLowerCase()} = date.toCalendar(Calendar::${calendarName(c)});`,
    seconds: n => `UTCDatetime time = leap ${n < 0 ? "-" : "+"} TAIRelDatetime::seconds(${Math.abs(n)});`, minus: (a, b) => `TAIRelDatetime length = ${a} - ${b};`
  },
  "C#": {
    comment: "//", stop: ";", start: "using UltimateDatetime;",
    options: t => [...(t.precision !== 99 ? [`precision: ${precisionName(t.precision, name => "Precision." + name, code => `(Precision)${code}`)}`] : []), ...(t.uncertainty ? [`uncertainty: ${t.uncertainty}`] : [])],
    local(name, t, repeated) {
      return `var ${name} = new LocalDatetime(${[quoted(t.zone), t.year, t.month, t.day, ...t.time, ...this.options(t), ...(repeated ? [`occurrence: Occurrence.${t.occurrence === 2 ? "Second" : "First"}`] : [])].join(", ")});`;
    },
    utcTime(name, t) { return `var ${name} = new UTCDatetime(${[t.year, t.month, t.day, ...t.time, ...this.options(t)].join(", ")});`; },
    now: zone => `var time = LocalDatetime.Now(${quoted(zone)}, Precision.Second, 1);`,
    utc: "var utc = time.ToUtc();",
    zone: zone => `var ${variable(zone)} = time.ToZone(${quoted(zone)});`,
    exact(n, unit) { const [size, name] = wholeUnits(n, unit); return `var exact = start + new TAIRelDatetime(${name}: ${size});`; },
    period(n, unit, next) { const [size, name] = wholeUnits(n, unit); return `var later = start + new RelCalCoords(${name}: ${size}${next ? ", endOfMonth: EndOfMonth.NDONM" : ""});`; },
    between: "var length = end - start;", periodBetween: "var period = end.CalCoords - start.CalCoords;",
    date: (y, m, d, c) => `var date = new DateCoords(${y}, ${m}, ${d}${c ? ", Calendar." + calendarName(c) : ""});`,
    weekday: "var weekday = date.DayOfWeek;", dayOfYear: "var day = date.DayOfYear;", calendar: c => `var ${calendarName(c).toLowerCase()} = date.ToCalendar(Calendar.${calendarName(c)});`,
    seconds: n => `var time = leap ${n < 0 ? "-" : "+"} new TAIRelDatetime(seconds: ${Math.abs(n)});`, minus: (a, b) => `var length = ${a} - ${b};`
  },
  C: {
    comment: "//", stop: ";", start: '#include "LocalDatetimeDLL/LocalDatetime.h"', time: "local", // time is a function of C
    fields: "// Billions of years, year, month, day, hour, minute, second, nanosecond, attosecond, precision, uncertainty, calendar",
    numbers: t => [...gigayears(t.year), t.month, t.day, t.hour, t.minute, t.second, 0, 0, t.precision, t.uncertainty, 0].join(", "),
    local(name, t, repeated) {
      const which = repeated ? (t.occurrence === 2 ? "'a'" : "'b'") : "' '";
      const note = repeated ? (t.occurrence === 2 ? "after the clocks changed" : "before the clocks changed") : "not repeated";
      return `LocalDatetime ${name} = createLocalDatetime(${this.numbers(t)},\n    ${quoted(t.zone)}, 'w', ${which}, 1);  // The zone, wall clock time, ${note}, and adjust it later`;
    },
    utcTime(name, t) { return `UTCDatetime ${name} = createUTCDatetime(${this.numbers(t)}, 1);`; },
    now: zone => `time_t seconds = time(NULL);\nstruct tm * t = gmtime(&seconds);\nUTCDatetime now = createUTCDatetime(0, t->tm_year + 1900, t->tm_mon + 1, t->tm_mday, t->tm_hour, t->tm_min, t->tm_sec, 0, 0, 0, 1, 0, 1);\n` +
      `LocalDatetime local = createLocalDatetimeFromUTCDatetime(now, ${quoted(zone)}, 'w', 0, 1);`,
    utc: "UTCDatetime utc = createUTCDatetimeFromLocalDatetime(local);",
    zone: zone => `LocalDatetime ${variable(zone)} = translateLocalDatetime(local, ${quoted(zone)}, 'w');`,
    exact(n, unit) {
      const p = lengthParts(n, unit);
      return "// Billions of days, days, hours, minutes, seconds, nanoseconds, attoseconds, negative, precision, uncertainty\n" +
        `TAIRelDatetime change = createTAIRelDatetime(${[p.days / GIGA, p.days % GIGA, p.hours, p.minutes, p.seconds, 0, 0, Number(p.negative), 99, 0].join(", ")});\n` +
        "LocalDatetime exact = addRelToLocalDatetime(start, change, 1);";
    },
    period(n, unit, next) {
      const p = { years: 0n, months: 0, days: 0, hours: 0, minutes: 0, seconds: 0, ...lengthParts(n, unit) };
      return "// Billions of years, years, months, days, hours, minutes, seconds, nanoseconds, attoseconds, negative, precision, uncertainty, end of month\n" +
        `RelCalCoords calendar = createRelCalCoords(${[p.years / GIGA, p.years % GIGA, p.months, p.days, p.hours, p.minutes, p.seconds, 0, 0, Number(p.negative), 99, 0, next ? "NDONM" : "LDOM"].join(", ")});\n` +
        "LocalDatetime later = addRelCalToLocalDatetime(start, calendar, 1);";
    },
    between: "TAIRelDatetime length = diffLocalDatetimes(end, start);",
    periodBetween: "RelCalCoords period = diffCalCoords(createLocalCalCoordsDTFromLocalDatetime(end).cc, createLocalCalCoordsDTFromLocalDatetime(start).cc);",
    date: (y, m, d, c) => `DateCoords date = createDateCoords(${[...gigayears(y), m, d, c].join(", ")});`,
    weekday: "int weekday = dayOfTheWeek(date);", dayOfYear: "int day = dayOfYearFromDate(date);", calendar: c => `DateCoords ${calendarName(c).toLowerCase()} = convertToCalendar(date, ${c});`,
    seconds: n => `UTCDatetime later = ${n < 0 ? "subtractRelFromUTCDatetime" : "addRelToUTCDatetime"}(leap, createTAIRelDatetime(0, 0, 0, 0, ${Math.abs(n)}, 0, 0, 0, 99, 0), 1);`,
    minus: (a, b) => `TAIRelDatetime length = diffUTCDatetimes(${a}, ${b});`
  }
};

// Lines of code and their results.  A result goes at the end of its last line, in one column for each group of lines.
function writeCode(language, lines) {
  const mark = WRITERS[language].comment, last = code => code.slice(code.lastIndexOf("\n") + 1).length, groups = [[]];
  for (const line of lines) line[0] === "" ? groups.push([]) : groups[groups.length - 1].push(line);
  return groups.map(group => {
    const width = Math.min(92, Math.max(0, ...group.filter(([, result]) => result).map(([code]) => last(code))));
    return group.map(([code, result]) => result ? `${code}${" ".repeat(Math.max(0, width - last(code)))}  ${mark} ${result}` : code).join("\n");
  }).join("\n\n");
}

// What each page does.  Each returns the lines after the first ones, which every program needs.
const CODE = {
  zones(writer, { time, isNow, answer, cards }) {
    const t = timeParts(time), lines = [];
    if (writer.fields && !isNow) lines.push([writer.fields]);
    lines.push([isNow ? writer.now(t.zone) : writer.local(writer.time || "time", t, answer.repeated)]);
    if (answer.error) return [...lines, [`${writer.comment} ${answer.error}`]];
    return [...lines, [""], [writer.utc, answer.utc], ...cards.map(card => [writer.zone(card.zone), card.text])];
  },
  arithmetic(writer, { a, b, n, unit, next, answer }) {
    const result = one => one.text || one.error, calendar = unit === "months" || unit === "years";
    return [...(writer.fields ? [[writer.fields]] : []), [writer.local("start", timeParts(a), answer.repeatedA)], [writer.local(writer.end || "end", timeParts(b), answer.repeatedB)], [""],
      calendar ? [`${writer.comment} ${answer.exact.error || "A month or a year has no exact length"}`] : [writer.exact(n, unit), result(answer.exact)],
      [writer.period(n, unit, next && calendar), result(answer.period)], [""], [writer.between, result(answer.exactBetween)], [writer.periodBetween, result(answer.periodBetween)]];
  },
  uncertainty(writer, { a, b, answer }) {
    return [...(writer.fields ? [[writer.fields]] : []), [writer.utcTime("a", timeParts(a)), answer.error ? "" : answer.a.text], [writer.utcTime("b", timeParts(b)), answer.error ? "" : answer.b.text], [""],
      ...(answer.error ? [[`${writer.comment} ${answer.error}`]] : answer.tests.map((value, i) => [answer.codes[i] + (writer.stop || ""), String(value)]))];
  },
  calendars(writer, { year, month, calendar, answer }) {
    if (answer.error) return [[writer.date(year, month, 1, calendar)], [`${writer.comment} ${answer.error}`]];
    return [[writer.date(year, month, answer.day, calendar), answer.text], [""], ...(writer.weekday ? [[writer.weekday, WEEKDAYS[answer.weekday]]] : []),
      [writer.dayOfYear, String(answer.dayOfYear)], [""], ...CALENDARS.map(([, code], i) => [writer.calendar(code), answer.others[i]])];
  },
  leaps(writer, { year, month, after, text }) {
    const day = month === 6 ? 30 : 31, time = (name, parts) => writer.utcTime(name, { time: [], hour: 0, minute: 0, second: 0, precision: 99, uncertainty: 0, ...parts });
    return [...(writer.fields ? [[writer.fields]] : []), [time("leap", { year, month, day, time: [23, 59, 60], hour: 23, minute: 59, second: 60 })], [writer.seconds(after), text], [""],
      [`${writer.comment} This day had 86,401 seconds`], [time("today", { year, month, day })],
      [time("tomorrow", month === 6 ? { year, month: 7, day: 1 } : { year: year + 1, month: 1, day: 1 })], [writer.minus("tomorrow", "today"), "1d 0h 0m 1.000000000 000000000s TAI"]];
  }
};
const codeFor = (language, name, values) => writeCode(language, [[WRITERS[language].start], [""], ...CODE[name](WRITERS[language], values)]);

// A panel that shows the code.  draw(name, values) fills it in.
function codePanel() {
  const code = h("pre", { class: "source" }), title = h("span", {}), copy = h("button", {}, "Copy");
  let plain = "";
  copy.addEventListener("click", async () => {
    try { await navigator.clipboard.writeText(plain); copy.textContent = "Copied"; }
    catch { getSelection().selectAllChildren(code); copy.textContent = "Selected"; } // The browser did not allow it
    setTimeout(() => { copy.textContent = "Copy"; }, 1500);
  });
  const element = h("details", { class: "codepanel", open: "" }, h("summary", {}, title), h("div", {}, copy, code));
  element.open = codePanel.open !== false;
  element.addEventListener("toggle", () => { codePanel.open = element.open; }); // Keep it closed on other pages too
  return {
    element,
    draw(name, values) {
      element.hidden = !(info.language in WRITERS);
      if (element.hidden) return;
      title.textContent = "The code in " + info.language;
      plain = codeFor(info.language, name, values);
      const mark = WRITERS[info.language].comment;
      code.replaceChildren(...plain.split("\n").flatMap((line, i) => {
        const at = line.startsWith(mark) && !line.startsWith("#include") ? 0 : line.indexOf(`  ${mark} `);
        return [i ? "\n" : "", at < 0 ? line : line.slice(0, at), at < 0 ? "" : h("span", { class: "comment" }, line.slice(at))];
      }));
    }
  };
}
