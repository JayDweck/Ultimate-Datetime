// The JavaScript demonstration.  It answers the questions of the pages in the browser, so that they need no other program.
// make_site.py puts it in a folder with the pages and the package.
import {
  UTCDatetime, LocalDatetime, TAIRelDatetime, RelCalCoords, DateCoords, CalCoords, UncertainDouble, timeZones, DatetimeError, RepeatedTimeError,
} from "./ultimate-datetime/index.js";

const TYPES = { UTCDatetime, LocalDatetime, TAIRelDatetime, RelCalCoords, DateCoords, CalCoords, UncertainDouble };

const TOUR = `
const meet = new LocalDatetime({ zone: "America/New_York", year: 2019, month: 7, day: 23, hour: 10, precision: "minute", uncertainty: 1 })
meet.toZone("Europe/London")
meet.toZone("Asia/Kathmandu")
meet.toUtc()
meet.toBytes().length
const depart = new LocalDatetime({ zone: "America/New_York", year: 2019, month: 7, day: 23, hour: 19, minute: 30, precision: "minute", uncertainty: 5 })
const arrive = new LocalDatetime({ zone: "Europe/London", year: 2019, month: 7, day: 24, hour: 7, minute: 35, precision: "minute", uncertainty: 5 })
arrive.subtract(depart)
const noon = new LocalDatetime({ zone: "America/New_York", year: 2019, month: 11, day: 2, hour: 12, precision: "minute", uncertainty: 1 })
noon.add(new TAIRelDatetime({ days: 1 }))
noon.add(new RelCalCoords({ days: 1 }))
new LocalDatetime({ zone: "America/New_York", year: 2019, month: 11, day: 3, hour: 1, minute: 30 })
const first = new LocalDatetime({ zone: "America/New_York", year: 2019, month: 11, day: 3, hour: 1, minute: 30, occurrence: "first" })
const second = new LocalDatetime({ zone: "America/New_York", year: 2019, month: 11, day: 3, hour: 1, minute: 30, occurrence: "second" })
second.subtract(first)
new LocalDatetime({ zone: "America/New_York", year: 2019, month: 3, day: 10, hour: 2, minute: 30 })
new LocalDatetime({ zone: "America/Chicago", year: 1870, month: 5, day: 15, hour: 4 }).toZone("America/New_York")
new CalCoords({ year: 2019, month: 1, day: 31 }).add(new RelCalCoords({ months: 1 }))
new CalCoords({ year: 2019, month: 1, day: 31 }).add(new RelCalCoords({ months: 1, endOfMonth: "NDONM" }))
new CalCoords({ year: 2019, month: 7, day: 23 }).subtract(new CalCoords({ year: 1776, month: 7, day: 4 }))
DateCoords.fromWeekdayRule({ year: 2019, month: 11, week: 4, weekday: 4 })
const holiday = new LocalDatetime({ zone: "America/New_York", year: 2019, month: 7, day: 4, precision: "day", uncertainty: 1 })
const paris = new LocalDatetime({ zone: "Europe/Paris", year: 2019, month: 7, day: 4, hour: 15, precision: "second", uncertainty: 1 })
holiday.canEqual(paris)
holiday.mustEqual(paris)
holiday.mustBeLess(paris)
holiday.canBeLess(paris)
const a = new UncertainDouble(10, 1, 2)
const b = new UncertainDouble(8, 1, 1)
a.add(b)
a.multiply(b)
new TAIRelDatetime({ hours: 3, precision: "minute", uncertainty: 1 }).divide(new TAIRelDatetime({ hours: 2 }))
new UTCDatetime({ year: 1582, month: 10, day: 4, hour: 12, precision: "day" }).add(new RelCalCoords({ days: 1 }))
new UTCDatetime({ year: 1582, month: 10, day: 5 })
new CalCoords({ year: 1752, month: 9, day: 1, calendar: "britain" }).add(new RelCalCoords({ days: 2 }))
new DateCoords({ year: 1712, month: 2, day: 30, calendar: "swedish" }).toCalendar("gregorian")
new DateCoords({ year: 1917, month: 10, day: 25, calendar: "russia" }).toCalendar("gregorian")
new UTCDatetime({ year: 2016, month: 12, day: 31, hour: 23, minute: 59, second: 60 })
new UTCDatetime({ year: 2017 }).subtract(new UTCDatetime({ year: 2016, month: 12, day: 31, hour: 23, minute: 59, second: 59 }))
new UTCDatetime({ year: 2016, month: 12, day: 31, hour: 23, minute: 58, second: 60 })
const before = new UTCDatetime({ year: 1964, month: 3, day: 31, hour: 23, minute: 59, second: 59 })
new UTCDatetime({ year: 1964, month: 4 }).subtract(before)
new UTCDatetime({ year: -4_539_999_999, precision: 12, uncertainty: 5 })
new UTCDatetime({ year: 99_999_999_999, month: 12, day: 31, hour: 23, minute: 59, second: 59, nanosecond: 999_999_999, attosecond: 999_999_999 })
new TAIRelDatetime({ attoseconds: 1 })
`.trim().split("\n");

// The dates and uncertainties of the oldest events are approximate
const EVENTS = `
new UTCDatetime({ year: -13_400_000_000, precision: 13, uncertainty: 2 })
new UTCDatetime({ year: -4_539_999_999, precision: 12, uncertainty: 5 })
new UTCDatetime({ year: -574_999_999, precision: 12, uncertainty: 3 })
new UTCDatetime({ year: -65_999_999, precision: "megayear", uncertainty: 1 })
new UTCDatetime({ year: -299_999, precision: 9, uncertainty: 3 })
new UTCDatetime({ year: -9499, precision: "century", uncertainty: 5 })
new UTCDatetime({ year: -2559, precision: "decade", uncertainty: 3 })
new UTCDatetime({ year: 1450, precision: "year", uncertainty: 5 })
new UTCDatetime({ year: 1903, month: 12, day: 17, hour: 15, minute: 35, precision: "minute", uncertainty: 1 })
new UTCDatetime({ year: 1969, month: 7, day: 20, hour: 20, minute: 17, second: 40, precision: "second", uncertainty: 1 })
new UTCDatetime({ year: 2016, month: 12, day: 31, hour: 23, minute: 59, second: 60 })
new UTCDatetime({ year: 2061, month: 7, day: 28, precision: "day", uncertainty: 1 })
new UTCDatetime({ year: 5_000_000_000, precision: "gigayear", uncertainty: 1 })
new UTCDatetime({ year: 99_999_999_999, month: 12, day: 31 })
`.trim().split("\n");

const COMPARISONS = ["mustEqual", "mayNotEqual", "canEqual", "cannotEqual", "isEqualMidpoint", "isNotEqualMidpoint", "isEqualRange", "isNotEqualRange",
  "mustBeLess", "mustBeGreater", "canBeLess", "canBeGreater", "isLessMidpoint", "isGreaterMidpoint", "mustBeLessOrEqual", "mustBeGreaterOrEqual",
  "mayBeLessOrEqual", "mayBeGreaterOrEqual", "isLessOrEqualMidpoint", "isGreaterOrEqualMidpoint"];

// Run the code above, which is only ever this text
const evaluate = (code, names) => new Function(...Object.keys(names), `"use strict"; return ${code}`)(...Object.values(names));

// The time from the page, and whether it happened twice
function readLocal(value) {
  const parts = value.split(","), [year, month, day, hour, minute, second, precision, uncertainty] = parts.slice(0, 8).map(Number);
  const create = occurrence => new LocalDatetime({ zone: parts[8], year, month, day, hour, minute, second, precision, uncertainty, occurrence });
  try {
    return [create(0), false];
  } catch (problem) {
    if (!(problem instanceof RepeatedTimeError)) throw problem;
    return [create(Number(parts[9])), true];
  }
}

// The text of an answer, or the reason that there is none
function attempt(make) {
  try {
    return { text: String(make()) };
  } catch (problem) {
    if (!(problem instanceof DatetimeError)) throw problem;
    return { error: problem.message };
  }
}
const orNothing = make => {
  try { return make(); } catch (problem) { if (problem instanceof DatetimeError) return null; throw problem; }
};
// The difference in seconds, without a correction for the times when UTC was set back
const difference = (b, a) => Number(b.tai - a.tai) / 1e18;

const ANSWERS = {
  ping: () => ({}),
  info: () => ({ language: "JavaScript", zones: timeZones() }),
  tour() {
    const names = { ...TYPES };
    return {
      steps: TOUR.map(code => {
        const [, name, expression] = code.match(/^(?:const (\w+) = )?(.*)$/);
        const answer = attempt(() => {
          const value = evaluate(expression, names);
          if (name) names[name] = value;
          return value;
        });
        return { code, result: answer.text ?? answer.error, failed: "error" in answer };
      }),
    };
  },
  now({ zone }) {
    const t = LocalDatetime.now(zone, { precision: "second", uncertainty: 1 });
    return { time: [t.year, t.month, t.day, t.hour, t.minute, t.second, 0, 1, t.zone, t.occurrence === "second" ? 2 : 1] };
  },
  zones({ a, zones }) {
    const [time, repeated] = readLocal(a), date = time.date, cards = [];
    for (const zone of zones.split(",").filter(Boolean)) {
      const t = orNothing(() => time.toZone(zone));
      if (!t) continue; // There is no such zone, or it would be before the Big Bang or after the last year
      // Compare the dates that the clocks show
      cards.push({
        zone: t.zone, hour: t.hour, minute: t.minute, second: t.second, date: String(t.date), day: t.date.compareTo(date), offset: t.utcOffset.totalSeconds,
        saving: t.daylightSavingMinutes,
      });
    }
    return { utc: String(time.toUtc()), repeated, cards };
  },
  arithmetic({ a, b, n, unit, next }) {
    const repeated = { a: false, b: false };
    const start = () => { const [time, twice] = readLocal(a); repeated.a = twice; return time; };
    const end = () => { const [time, twice] = readLocal(b); repeated.b = twice; return time; };
    const length = unit === "weeks" ? { days: 7 * n } : { [unit]: Number(n) };
    return {
      exact: unit === "months" || unit === "years" ? { error: "A month or a year has no exact length" } : attempt(() => start().add(new TAIRelDatetime(length))),
      period: attempt(() => start().add(new RelCalCoords({ ...length, endOfMonth: next === "1" ? "NDONM" : "LDOM" }))),
      exactBetween: attempt(() => end().subtract(start())),
      periodBetween: attempt(() => end().calCoords.subtract(start().calCoords)),
      repeatedA: repeated.a, repeatedB: repeated.b,
    };
  },
  compare(given) {
    const [a, b] = [given.a, given.b].map(value => readLocal(value)[0].toUtc()), side = t => ({ text: String(t), size: t.uncertaintySeconds });
    return { a: side(a), b: side(b), difference: difference(b, a), tests: COMPARISONS.map(name => a[name](b)), codes: COMPARISONS.map(name => `a.${name}(b)`) };
  },
  calendar(given) {
    const [year, month, day, calendar] = [given.year, given.month, given.day, given.calendar].map(Number), dates = [];
    for (let i = 1; i <= 31; i++) dates.push(orNothing(() => new DateCoords({ year, month, day: i, calendar })));
    const days = dates.filter(Boolean);
    if (!days.length) return { error: "This month is before the Big Bang or after the last year" };
    const date = days.find(one => one.day === day) ?? days[0];
    const on = other => { const answer = attempt(() => date.toCalendar(other)); return answer.text ?? answer.error; };
    return {
      days: days.map(one => [one.day, one.dayOfWeek]), day: date.day, text: String(date), weekday: date.dayOfWeek, dayOfYear: date.dayOfYear,
      others: ["gregorian", "julian", "swedish", "britain", "russia", "greece"].map(on),
    };
  },
  leaps() {
    const leaps = [];
    for (let year = 1972; year < 2030; year++) {
      for (const [month, day] of [[6, 30], [12, 31]]) {
        const leap = orNothing(() => new UTCDatetime({ year, month, day, hour: 23, minute: 59, second: 60 }));
        if (!leap) continue; // An ordinary day
        const ticks = Array.from({ length: 9 }, (_, i) => {
          const t = leap.add(new TAIRelDatetime({ seconds: i - 3 }));
          return [String(t.calCoords.date), t.hour, t.minute, t.second, i];
        });
        leaps.push({ date: String(leap.calCoords.date), year, month, ticks });
      }
    }
    return { leaps };
  },
  timeline() {
    const today = UTCDatetime.now({ precision: "second", uncertainty: 1 });
    return {
      events: EVENTS.map(code => {
        const t = evaluate(code, TYPES), years = difference(t, today) / (365.2425 * 86400);
        return { code, text: String(t), years, distance: String(years < 0 ? today.subtract(t) : t.subtract(today)), tai: String(t.tai) };
      }),
    };
  },
};

/** The answer to a question, as the programs in other languages give it */
export function answer(name, values) {
  const start = performance.now();
  let result;
  try {
    result = ANSWERS[name](values);
  } catch (problem) {
    result = problem instanceof DatetimeError ? { error: problem.message, ...(name === "zones" && { repeated: false }) } : { problem: String(problem) };
  }
  return { ...result, ms: performance.now() - start };
}
