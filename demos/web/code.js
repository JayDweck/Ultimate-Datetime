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

const WRITERS = {
  Python: {
    comment: "#", start: "from ultimate_datetime import *",
    time(t, repeated) {
      const options = [`zone=${quoted(t.zone)}`];
      if (t.precision !== 99) options.push(`precision=${precisionName(t.precision, name => "Precision." + name.toUpperCase(), String)}`);
      if (t.uncertainty) options.push(`uncertainty=${t.uncertainty}`);
      if (repeated) options.push(`occurrence=${t.occurrence}`);
      return `time = LocalDatetime(${[t.year, t.month, t.day, ...t.time, ...options].join(", ")})`;
    },
    now: zone => `time = LocalDatetime.now(${quoted(zone)}, precision=Precision.SECOND, uncertainty=1)`,
    utc: "time.to_utc()",
    zone: zone => `time.to_zone(${quoted(zone)})`
  },
  R: {
    comment: "#", start: "library(ultimatedatetime)",
    time(t, repeated) {
      const options = [`zone = ${quoted(t.zone)}`];
      if (t.precision !== 99) options.push(`precision = ${precisionName(t.precision, name => quoted(name.toLowerCase()), String)}`);
      if (t.uncertainty) options.push(`uncertainty = ${t.uncertainty}`);
      if (repeated) options.push(`occurrence = ${t.occurrence}`);
      return `time <- local_datetime(${[t.year, t.month, t.day, ...t.time, ...options].join(", ")})`;
    },
    now: zone => `time <- local_now(${quoted(zone)}, "second", 1)`,
    utc: "as_utc(time)",
    zone: zone => `to_zone(time, ${quoted(zone)})`
  },
  Julia: {
    comment: "#", start: 'include("Julia Integration/UltimateDT.jl")',
    time(t, repeated) {
      const [giga, year] = gigayears(t.year), options = [];
      if (giga) options.push(`gy=${giga}`);
      ["h", "min", "s"].forEach((name, i) => t.time[i] && options.push(`${name}=${t.time[i]}`));
      if (t.precision !== 99) options.push(`p=${t.precision}`);
      if (t.uncertainty) options.push(`u=${t.uncertainty}`);
      if (repeated) options.push(`ba=${t.occurrence}`);
      return `time = LocalDatetime(${t.month}, ${t.day}, ${year}, ${quoted(t.zone)}${options.length ? "; " + options.join(", ") : ""})`;
    },
    now: zone => `using Dates\nt = now(UTC)\ntime = LocalDatetime(UTCDatetime(y=year(t), m=month(t), d=day(t), h=hour(t), min=minute(t), s=second(t), p=0, u=1), ${quoted(zone)})`,
    utc: "UTCDatetime(time)",
    zone: zone => `translate(time, tz=${quoted(zone)})`
  },
  "C++": {
    comment: "//", start: '#include "ultimate_datetime.hpp"\nusing namespace ultimate_datetime;',
    time(t, repeated) {
      let options = "";
      const name = precisionName(t.precision, name => "Precision::" + name, code => `Precision(${code})`);
      if (t.precision !== 99) options += `.precision(${name}${t.uncertainty ? ", " + t.uncertainty : ""})`;
      if (repeated) options += `.occurrence(Occurrence::${t.occurrence === 2 ? "Second" : "First"})`;
      return `LocalDatetime time({ ${[t.year, t.month, t.day, ...t.time].join(", ")} }, ${quoted(t.zone)}${options && ", Options()" + options});`;
    },
    now: zone => `LocalDatetime time = LocalDatetime::now(${quoted(zone)}, Precision::Second, 1);`,
    utc: "UTCDatetime utc = time.toUtc();",
    zone: zone => `LocalDatetime ${variable(zone)} = time.toZone(${quoted(zone)});`
  },
  "C#": {
    comment: "//", start: "using UltimateDatetime;",
    time(t, repeated) {
      const options = [];
      if (t.precision !== 99) options.push(`precision: ${precisionName(t.precision, name => "Precision." + name, code => `(Precision)${code}`)}`);
      if (t.uncertainty) options.push(`uncertainty: ${t.uncertainty}`);
      if (repeated) options.push(`occurrence: Occurrence.${t.occurrence === 2 ? "Second" : "First"}`);
      return `var time = new LocalDatetime(${[quoted(t.zone), t.year, t.month, t.day, ...t.time, ...options].join(", ")});`;
    },
    now: zone => `var time = LocalDatetime.Now(${quoted(zone)}, Precision.Second, 1);`,
    utc: "var utc = time.ToUtc();",
    zone: zone => `var ${variable(zone)} = time.ToZone(${quoted(zone)});`
  },
  C: {
    comment: "//", start: '#include "LocalDatetimeDLL/LocalDatetime.h"',
    time(t, repeated) {
      const which = repeated ? (t.occurrence === 2 ? "'a'" : "'b'") : "' '";
      return "// Billions of years, year, month, day, hour, minute, second, nanosecond, attosecond, precision, uncertainty, calendar\n" +
        `LocalDatetime local = createLocalDatetime(${[...gigayears(t.year), t.month, t.day, t.hour, t.minute, t.second, 0, 0, t.precision, t.uncertainty, 0].join(", ")},\n` +
        `    ${quoted(t.zone)}, 'w', ${which}, 1);  // The zone, wall clock time, ${repeated ? (t.occurrence === 2 ? "after the clocks changed" : "before the clocks changed") : "not repeated"}, and adjust it later`;
    },
    now: zone => `time_t seconds = time(NULL);\nstruct tm * t = gmtime(&seconds);\nUTCDatetime now = createUTCDatetime(0, t->tm_year + 1900, t->tm_mon + 1, t->tm_mday, t->tm_hour, t->tm_min, t->tm_sec, 0, 0, 0, 1, 0, 1);\n` +
      `LocalDatetime local = createLocalDatetimeFromUTCDatetime(now, ${quoted(zone)}, 'w', 0, 1);`,
    utc: "UTCDatetime utc = createUTCDatetimeFromLocalDatetime(local);",
    zone: zone => `LocalDatetime ${variable(zone)} = translateLocalDatetime(local, ${quoted(zone)}, 'w');`
  }
};

// Lines of code and their results.  A result goes at the end of its line, all in one column if there is room.
function writeCode(language, lines) {
  const mark = WRITERS[language].comment, width = Math.min(92, Math.max(...lines.filter(([, result]) => result).map(([code]) => code.length)));
  return lines.map(([code, result]) => result ? `${code.padEnd(width)}  ${mark} ${result}` : code).join("\n");
}

const CODE = {
  zones(language, { time, isNow, answer, cards }) {
    const writer = WRITERS[language], t = timeParts(time), lines = [[writer.start], [""]];
    lines.push([isNow ? writer.now(t.zone) : writer.time(t, answer.repeated)]);
    if (answer.error) return writeCode(language, [...lines, [`${writer.comment} ${answer.error}`]]);
    lines.push([""], [writer.utc, answer.utc], ...cards.map(card => [writer.zone(card.zone), card.text]));
    return writeCode(language, lines);
  }
};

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
      plain = CODE[name](info.language, values);
      const mark = WRITERS[info.language].comment;
      code.replaceChildren(...plain.split("\n").flatMap((line, i) => {
        const at = line.startsWith(mark) && !line.startsWith("#include") ? 0 : line.indexOf(`  ${mark} `);
        return [i ? "\n" : "", at < 0 ? line : line.slice(0, at), at < 0 ? "" : h("span", { class: "comment" }, line.slice(at))];
      }));
    }
  };
}
