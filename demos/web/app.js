// The pages of the demonstrations.  All of the dates come from the program that serves this page, or from the one for
// the chosen language when the launcher serves it: see ../README.md.
"use strict";

const page = document.getElementById("page");
let info, text, waiting = 0, implementation = "", language = "", redraw = () => {}, leave = () => {};

// Create an element.  Attributes that begin with "on" are event handlers.
function h(tag, attributes, ...children) {
  const element = document.createElement(tag);
  for (const [name, value] of Object.entries(attributes || {})) {
    if (name.startsWith("on")) element.addEventListener(name.slice(2), value);
    else if (name === "value" || name === "checked" || name === "disabled" || name === "hidden") element[name] = value;
    else if (value !== undefined && value !== false) element.setAttribute(name, value);
  }
  element.append(...children.flat());
  return element;
}

function svg(tag, attributes, ...children) {
  const element = document.createElementNS("http://www.w3.org/2000/svg", tag);
  for (const [name, value] of Object.entries(attributes)) element.setAttribute(name, value);
  element.append(...children);
  return element;
}

function show(message) {
  const box = document.getElementById("problem");
  box.hidden = !message;
  box.textContent = message || "";
  if (message) document.body.dataset.problem = message; // For the test, which reads it later
}

async function ask(name, parameters = {}) {
  const query = new URLSearchParams({ ...parameters, ...(implementation && { implementation }), ...(language && { language }) });
  let answer;
  waiting++;
  try {
    // Try again before giving up, in case the program was busy
    // On the web page, javascript_demo.js answers in the browser
    const get = async () => window.answerHere ? window.answerHere(name, Object.fromEntries(query)) : (await fetch(`api/${name}?${query}`)).json();
    const pause = () => new Promise(resolve => setTimeout(resolve, 300));
    answer = await get().catch(() => pause().then(get)).catch(() => pause().then(get));
  } catch (error) {
    show("The program has stopped.  Start it again to continue.");
    throw error;
  } finally {
    waiting--;
  }
  show(answer.problem && "Something is wrong in the program: " + answer.problem);
  if (answer.problem) throw new Error(answer.problem);
  if (name !== "ping") document.getElementById("elapsed").textContent = `Answered in ${answer.ms.toFixed(answer.ms < 10 ? 2 : 0)} ms`;
  return answer;
}

// Only use the answer to the last question, since they can arrive in any order
function latest(question, use) {
  let count = 0;
  return async () => {
    const mine = ++count;
    const answer = await question();
    if (answer && mine === count) use(answer);
  };
}

// A result, or the reason that there is none
function put(element, answer) {
  element.textContent = answer.error || answer.text;
  element.classList.toggle("faint", "error" in answer);
}

// A box for each part of a time ------------------------------------------------------------------------------------

const MONTHS = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"];
const PRECISIONS = [["Exact", 99], ["Nanosecond", -9], ["Microsecond", -6], ["Millisecond", -3], ["Second", 0], ["Minute", 1], ["Hour", 2],
  ["Day", 3], ["Month", 4], ["Year", 5], ["Decade", 6], ["Century", 7], ["Millennium", 8], ["10,000 years", 9], ["100,000 years", 10],
  ["Million years", 11], ["10 million years", 12], ["100 million years", 13], ["Billion years", 14]];
const NEW_YORK = "America/New_York";

function number(box, name) {
  const value = box.value.trim().replace(/,/g, "");
  if (!/^[-−]?\d{1,12}$/.test(value)) throw new RangeError(`The ${name} must be a whole number`);
  return Number(value.replace("−", "-"));
}

function field(name, box) {
  return h("label", { class: "field" }, name, box);
}

// changed is called after any change.  Times are lists: year, month, day, hour, minute, second, precision, uncertainty, zone, occurrence.
function editor(changed, hasZone = true) {
  const input = width => h("input", { style: `width:${width}px`, oninput: update });
  const choose = names => h("select", { onchange: update }, names.map(name => h("option", {}, name)));
  const [day, year, hour, minute, second, uncertainty] = [38, 96, 38, 38, 38, 38].map(input);
  const month = choose(MONTHS.map(name => name.slice(0, 3))), era = choose(["CE", "BCE"]), precision = choose(PRECISIONS.map(p => p[0]));
  const zone = h("input", { list: "zones", style: "width:230px", oninput: update });
  const group = "occurrence" + Math.random();
  const first = h("input", { type: "radio", name: group, checked: true, onchange: update });
  const second2 = h("input", { type: "radio", name: group, onchange: update });
  const repeated = h("div", { class: "note", hidden: true }, "The clocks went back, so this time happened twice.  Which one?",
    h("label", { class: "choice" }, first, "First"), h("label", { class: "choice" }, second2, "Second"));
  const hint = h("p", { class: "hint", hidden: true });

  function explain() {
    const [name, value] = PRECISIONS[precision.selectedIndex];
    uncertainty.disabled = value === 99; // An exact time has no uncertainty
    hint.hidden = value === 99 || !/^\s*0+\s*$/.test(uncertainty.value);
    hint.textContent = (value <= 5 ? `0 means the whole ${name.toLowerCase()}.` : "0 means half a unit either way.") + "  For no uncertainty, choose the precision Exact.";
  }
  function update() {
    explain();
    changed();
  }
  return {
    element: h("div", {},
      h("div", { class: "row" }, field("Day", day), field("Month", month), field("Year", year), field("Era", era), h("span", { class: "gap" }),
        field("Hour", hour), field("Minute", minute), field("Second", second)),
      h("div", { class: "row" }, field("Precision", precision), field("±", uncertainty), h("span", { class: "gap" }), hasZone ? field("Time zone", zone) : []),
      hint, repeated),
    set(time) {
      const [y, mo, d, hr, mi, s, p, u, z = NEW_YORK, o = 0] = time;
      const two = n => String(n).padStart(2, "0"), shown = y > 0 ? y : 1 - y;
      [day.value, hour.value, minute.value, second.value, uncertainty.value] = [d, two(hr), two(mi), two(s), u];
      year.value = shown < 10000 ? shown : shown.toLocaleString("en-US");
      era.selectedIndex = y > 0 ? 0 : 1;
      month.selectedIndex = mo - 1;
      precision.selectedIndex = Math.max(0, PRECISIONS.findIndex(entry => entry[1] === p));
      zone.value = z;
      (o === 2 ? second2 : first).checked = true;
      explain();
    },
    get() {
      const y = number(year, "year"), small = (box, name) => Math.max(-1000, Math.min(1000, number(box, name)));
      if (y < 1) throw new RangeError("The year must be 1 or more.  Choose BCE for an earlier one.");
      return [era.selectedIndex === 0 ? y : 1 - y, month.selectedIndex + 1, small(day, "day"), small(hour, "hour"), small(minute, "minute"),
        small(second, "second"), PRECISIONS[precision.selectedIndex][1], uncertainty.disabled ? 0 : small(uncertainty, "uncertainty"),
        hasZone ? zone.value.trim() : "Etc/UTC", second2.checked ? 2 : 1].join(",");
    },
    zone: () => zone.value.trim(),
    repeated(value) { repeated.hidden = !value; }
  };
}

function heading(title, intro) {
  page.replaceChildren(h("h2", {}, title), h("p", { class: "intro" }, intro));
}

function examples(...list) {
  return h("div", { class: "row examples" }, list.map(([name, action]) => h("button", { onclick: action }, name)));
}

// The pages --------------------------------------------------------------------------------------------------------

async function tourPage() {
  heading("Guided tour", "Each step runs the code that it shows.  Use the buttons, or Page Up and Page Down.");
  const steps = [], list = h("ul", {}), chapter = h("div", { class: "result", style: "font-size:14px" }), title = h("div", { class: "text" });
  const code = h("div", { class: "source code" }), label = h("div", { class: "label" }), result = h("div", { class: "result" }), position = h("span");
  const back = h("button", { onclick: () => go(current - 1) }, "Back"), next = h("button", { class: "primary", onclick: () => go(current + 1) }, "Next");
  let current = 0;
  for (const [name, ...descriptions] of text.tour) {
    list.append(h("li", { class: "chapter" }, name));
    for (const description of descriptions) {
      const index = steps.length, button = h("button", { title: description, onclick: () => go(index) }, description);
      steps.push({ name, description, button });
      list.append(h("li", {}, button));
    }
  }
  page.append(h("div", { class: "tour fill" }, list, h("div", { class: "step" },
    h("div", { class: "body" }, chapter, title, code, h("div", { class: "card" }, label, result)),
    h("div", { class: "buttons" }, back, next, position))));
  function go(index) {
    if (index < 0 || index >= steps.length) return;
    steps[current].button.removeAttribute("aria-current");
    current = index;
    const step = steps[current];
    step.button.setAttribute("aria-current", "true");
    step.button.scrollIntoView({ block: "nearest" });
    [chapter.textContent, title.textContent, code.textContent, result.textContent] = [step.name, step.description, step.code, step.result];
    label.textContent = step.failed ? "Error, as expected" : "Result";
    result.classList.toggle("wrong", step.failed);
    position.textContent = `Step ${current + 1} of ${steps.length}`;
    [back.disabled, next.disabled] = [current === 0, current === steps.length - 1];
  }
  const keys = event => {
    if (event.key !== "PageDown" && event.key !== "PageUp") return;
    event.preventDefault();
    go(current + (event.key === "PageDown" ? 1 : -1));
  };
  document.addEventListener("keydown", keys);
  leave = () => document.removeEventListener("keydown", keys);
  redraw = async () => {
    (await ask("tour")).steps.forEach((step, i) => Object.assign(steps[i], step));
    go(current);
  };
  await redraw();
}

function clockFace(hour, minute, second) {
  const night = hour < 6 || hour >= 18, face = night ? "#1b2a41" : "white", hands = night ? "white" : "#1b2a41";
  const hand = (turn, from, to, width, color) => {
    const x = Math.sin(turn * 2 * Math.PI) * 40, y = -Math.cos(turn * 2 * Math.PI) * 40;
    return svg("line", { x1: 42 + x * from, y1: 42 + y * from, x2: 42 + x * to, y2: 42 + y * to, stroke: color, "stroke-width": width, "stroke-linecap": "round" });
  };
  const marks = Array.from({ length: 12 }, (_, i) => hand(i / 12, i % 3 ? .88 : .82, .94, i % 3 ? 1 : 2, hands));
  return svg("svg", { viewBox: "0 0 84 84", "aria-hidden": "true" }, svg("circle", { cx: 42, cy: 42, r: 40, fill: face, stroke: "#8a99ad", "stroke-width": 2 }), ...marks,
    hand((hour % 12 + minute / 60) / 12, 0, .5, 3.5, hands), hand((minute + second / 60) / 60, 0, .75, 2.5, hands),
    hand(second / 60, -.15, .8, 1, "#e07a2f"), svg("circle", { cx: 42, cy: 42, r: 3, fill: hands }));
}

function offsetText(card) {
  const size = Math.abs(Math.trunc(card.offset)), two = n => String(n).padStart(2, "0"), seconds = size % 60;
  const offset = `UTC${card.offset < 0 ? "−" : "+"}${Math.floor(size / 3600)}:${two(Math.floor(size / 60) % 60)}${seconds ? ":" + two(seconds) : ""}`;
  return card.saving ? offset + ", daylight saving" : offset;
}

const chosenZones = ["America/Los_Angeles", NEW_YORK, "Europe/London", "Europe/Paris", "Asia/Kolkata", "Asia/Kathmandu", "Asia/Tokyo", "Pacific/Auckland"];

async function zonesPage() {
  heading("Time zones", "One instant around the world.  The rules for each zone go back to when its cities used the sun, and include every change since.");
  const time = editor(() => { stop(); isNow = false; redraw(); }), summary = h("div", { class: "result", style: "margin:14px 2px 10px" }), cards = h("div", { class: "clocks" });
  const live = h("input", { type: "checkbox", onchange: () => live.checked ? start() : stop() });
  const code = codePanel();
  const extra = h("input", { list: "zones", value: "Australia/Lord_Howe", style: "width:230px;margin-right:8px" });
  let timer = 0, isNow = false;
  const stop = () => { clearInterval(timer); live.checked = false; };
  const start = () => { clearInterval(timer); timer = setInterval(now, 1000); return now(); };
  const now = async () => {
    const answer = await ask("now", { zone: time.zone() });
    if (answer.error) return stop();
    time.set(answer.time);
    isNow = true;
    await redraw();
  };
  const example = values => () => { stop(); isNow = false; time.set(values); return redraw(); };
  leave = stop;
  page.append(h("div", { class: "card" }, time.element, h("div", { class: "row" },
    examples(["Now", () => { stop(); return now(); }]), h("label", { class: "choice" }, live, "Keep running"),
    examples(["An hour that happened twice", example([2019, 11, 3, 1, 30, 0, 1, 1])], ["An hour that was skipped", example([2019, 3, 10, 2, 30, 0, 1, 1])],
      ["Before time zones", example([1870, 5, 15, 4, 0, 0, 0, 1])]))), summary, cards,
    h("div", { style: "margin-top:8px" }, extra, h("button", { onclick: async () => {
      const zone = extra.value.trim(), answer = await ask("zones", { a: "2000,1,1,0,0,0,99,0,Etc/UTC,1", zones: zone });
      if (answer.error || !answer.cards.length) { summary.textContent = `There is no time zone named ${zone}`; summary.classList.add("wrong"); return; }
      if (!chosenZones.includes(answer.cards[0].zone)) chosenZones.push(answer.cards[0].zone);
      await redraw();
    } }, "Add this zone")), code.element);
  const draw = answer => {
    time.repeated(answer.repeated);
    summary.textContent = answer.error || answer.utc;
    summary.classList.toggle("wrong", "error" in answer);
    cards.replaceChildren(...(answer.cards || []).map(card => {
      const name = card.zone.split("/").pop().replace(/_/g, " "), two = n => String(n).padStart(2, "0");
      return h("div", { class: "card" }, clockFace(card.hour, card.minute, card.second), h("div", {}, h("b", {}, name),
        h("div", { class: "time" }, `${two(card.hour)}:${two(card.minute)}:${two(card.second)}`),
        h("div", { class: "small" }, card.date + (card.day > 0 ? "  (next day)" : card.day < 0 ? "  (day before)" : "")),
        h("div", { class: "small" + (card.saving ? " saving" : "") }, offsetText(card))),
        h("button", { title: "Remove " + name, onclick: () => { chosenZones.splice(chosenZones.indexOf(card.zone), 1); redraw(); } }, "×"));
    }));
    if (!answer.asked) return; // Something on the page is not a number
    code.draw("zones", { time: answer.asked, isNow, answer, cards: (answer.cards || []).map(card => {
      const two = n => String(n).padStart(2, "0");
      return { zone: card.zone, text: `${card.date} ${two(card.hour)}:${two(card.minute)}:${two(card.second)}` };
    }) });
  };
  redraw = latest(async () => {
    try { const asked = time.get(); return { ...await ask("zones", { a: asked, zones: chosenZones.join(",") }), asked }; } catch (error) { return { error: error.message, repeated: false }; }
  }, draw);
  time.set([2019, 7, 23, 10, 0, 0, 1, 1]);
  await redraw();
}

async function arithmeticPage() {
  heading("Arithmetic", "A day can mean exactly 24 hours, or the same time tomorrow.  They are different when the clocks change, so they are different types.");
  const start = editor(() => redraw()), end = editor(() => redraw()), change = () => redraw();
  const amount = h("input", { style: "width:70px;margin:0 6px 8px 0", oninput: change, "aria-label": "Amount" });
  const unit = h("select", { style: "margin:0 18px 8px 0", onchange: change, "aria-label": "Unit" },
    ["seconds", "minutes", "hours", "days", "weeks", "months", "years"].map(name => h("option", {}, name)));
  const last = h("input", { type: "radio", name: "end", checked: true, onchange: change }), next = h("input", { type: "radio", name: "end", onchange: change });
  const code = codePanel();
  const [exact, period, exactBetween, periodBetween] = ["", " b", "", " b"].map(kind => h("div", { class: "result" + kind }));
  const pair = (name1, result1, name2, result2) => h("div", { class: "two" }, h("div", {}, h("div", { class: "label" }, name1), result1), h("div", {}, h("div", { class: "label" }, name2), result2));
  const example = (a, b, n, name) => () => {
    start.set(a);
    end.set(b);
    [amount.value, unit.value] = [n, name];
    return redraw();
  };
  const clocks = example([2019, 11, 2, 12, 0, 0, 1, 1], [2019, 11, 3, 12, 0, 0, 1, 1], 1, "days");
  page.append(
    h("div", { class: "card" }, h("h3", {}, "Start"), start.element, examples(["The clocks go back", clocks],
      ["The end of January", example([2019, 1, 31, 9, 0, 0, 1, 1, "Europe/London"], [2019, 3, 1, 9, 0, 0, 1, 1, "Europe/London"], 1, "months")],
      ["A leap second", example([2016, 12, 31, 23, 59, 59, 99, 0, "Etc/UTC"], [2017, 1, 1, 0, 0, 0, 99, 0, "Etc/UTC"], 1, "seconds")],
      ["Rome changes calendar", example([1582, 10, 4, 12, 0, 0, 2, 1, "Europe/Rome"], [1582, 10, 15, 12, 0, 0, 2, 1, "Europe/Rome"], 1, "days")])),
    h("div", { class: "card" }, h("h3", {}, "Add a length of time"), h("div", { class: "row" }, amount, unit, h("label", { class: "choice" }, "If the month is too short:"),
      h("label", { class: "choice" }, last, "Use its last day"), h("label", { class: "choice" }, next, "Continue in the next month")),
      pair("Exact length", exact, "Period on the calendar", period)),
    h("div", { class: "card" }, h("h3", {}, "Time between the start and this"), end.element,
      pair("Exact length", exactBetween, "On the calendar, between the local dates and times", periodBetween)), code.element);
  redraw = latest(async () => {
    try {
      const n = number(amount, "amount");
      if (Math.abs(n) > 1e11) throw new RangeError("The amount must be a whole number, up to 100 billion");
      const values = { a: start.get(), b: end.get(), n, unit: unit.value, next: next.checked ? 1 : 0 };
      return { ...await ask("arithmetic", values), values };
    } catch (error) {
      const problem = { error: error.message };
      return { exact: problem, period: problem, exactBetween: problem, periodBetween: problem };
    }
  }, answer => {
    start.repeated(answer.repeatedA);
    end.repeated(answer.repeatedB);
    put(exact, answer.exact);
    put(period, answer.period);
    put(exactBetween, answer.exactBetween);
    put(periodBetween, answer.periodBetween);
    if (answer.values) code.draw("arithmetic", { ...answer.values, answer });
  });
  await clocks();
}

async function uncertaintyPage() {
  heading("Uncertainty", "Is one time before another?  If they are uncertain, the answer may be yes, no or perhaps.  So there are 20 comparisons, in place of the usual 6.");
  const a = editor(() => redraw(), false), b = editor(() => redraw(), false), ranges = h("div", { class: "ranges" }), tests = h("div", { class: "tests" }), code = codePanel();
  const example = (minute, later, precision, ua, ub) => () => {
    a.set([2019, 7, 23, 10, minute, 0, precision, ua]);
    b.set([2019, 7, 23, 10, minute + later, 0, precision, ub]);
    return redraw();
  };
  const overlapping = example(10, 8, 1, 5, 5);
  page.append(h("div", { class: "two" }, h("div", { class: "card" }, h("h3", { style: "color:var(--accent)" }, "a, in UTC"), a.element),
    h("div", { class: "card" }, h("h3", { style: "color:var(--second)" }, "b, in UTC"), b.element)),
    h("div", { style: "margin-top:12px" }, examples(["Overlapping", overlapping], ["Separate", example(10, 20, 1, 5, 5)], ["Touching", example(10, 10, 1, 5, 5)],
      ["One inside the other", example(0, 3, 1, 20, 2)], ["The same range", example(10, 0, 1, 5, 5)], ["The same minute", example(10, 0, 1, 0, 0)],
      ["A whole day, and 15:00", () => { a.set([2019, 7, 23, 0, 0, 0, 3, 0]); b.set([2019, 7, 23, 15, 0, 0, 99, 0]); return redraw(); }],
      ["Equal and exact", example(10, 0, 99, 0, 0)])),
    h("div", { class: "card" }, ranges), tests, code.element);
  let shown;
  function draw(answer) {
    shown = answer;
    ranges.replaceChildren();
    tests.replaceChildren();
    if (answer.error) return ranges.append(h("div", { class: "wrong" }, answer.error));
    // The time of a whole unit, such as a day, is its start, so its middle is later.  The difference is between the times.
    const isWhole = time => { const fields = time.get().split(","); return Number(fields[6]) <= 5 && Number(fields[7]) === 0; };
    const middleA = isWhole(a) ? answer.a.size : 0, middleB = answer.difference + (isWhole(b) ? answer.b.size : 0);
    let low = Math.min(middleA - answer.a.size, middleB - answer.b.size), high = Math.max(middleA + answer.a.size, middleB + answer.b.size);
    if (high <= low) [low, high] = [low - 1, high + 1];
    const width = ranges.clientWidth, x = seconds => 40 + (seconds - low) / (high - low) * (width - 80);
    for (const [time, middle, top, color] of [[answer.a, middleA, 0, "accent"], [answer.b, middleB, 50, "second"]]) {
      const left = x(middle - time.size), size = Math.max(4, x(middle + time.size) - left);
      const name = h("div", { class: "name", style: `top:${top}px;color:var(--${color})` }, time.text);
      ranges.append(h("div", { class: "bar", style: `left:${time.size ? left : left - 2}px;top:${top + 21}px;width:${size}px;background:var(--${color}-soft);border-color:var(--${color})` }),
        h("div", { class: "middle", style: `left:${x(middle) - 1}px;top:${top + 18}px;background:var(--${color})` }), name);
      name.style.left = Math.max(0, Math.min(width - name.offsetWidth, x(middle) - name.offsetWidth / 2)) + "px";
    }
    tests.append(...answer.tests.map((value, i) => h("div", { class: String(value) }, h("b", {}, value ? "✓ true" : "✗ false"), text.comparisons[i],
      h("span", { class: "code" }, answer.codes[i]))));
  }
  const resized = () => shown && draw(shown);
  window.addEventListener("resize", resized);
  leave = () => window.removeEventListener("resize", resized);
  redraw = latest(async () => {
    try { const values = { a: a.get(), b: b.get() }; return { ...await ask("compare", values), values }; } catch (error) { return { error: error.message }; }
  }, answer => { draw(answer); if (answer.values) code.draw("uncertainty", { ...answer.values, answer }); });
  await overlapping();
}

const CALENDARS = [["Gregorian", 0], ["Julian", 1], ["Swedish", 2], ["Britain", 17520902], ["Russia", 19180131], ["Greece", 19230215]];
const WEEKDAYS = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"];

async function calendarsPage() {
  heading("Calendars", "Countries changed from the Julian to the Gregorian calendar at different times, and skipped some days when they did.  Select a day to see it on every calendar.");
  const year = h("input", { style: "width:80px;margin:0 8px 8px 0", "aria-label": "Year", oninput: () => redraw() });
  const month = h("select", { style: "margin:0 8px 8px 0", "aria-label": "Month", onchange: () => redraw() }, MONTHS.map(name => h("option", {}, name)));
  const which = h("select", { class: "right", style: "margin-bottom:8px", "aria-label": "Calendar", onchange: () => redraw() }, CALENDARS.map(c => h("option", {}, c[0])));
  const days = h("div", { class: "days" }), note = h("p", { class: "hint", style: "margin:14px 0 0" }), selected = h("div", { class: "result" });
  const details = h("div", { class: "intro" }), others = h("div", { class: "others" }), code = codePanel();
  let day = 1;
  const example = (y, m, d, calendar) => () => {
    [year.value, month.selectedIndex, day, which.selectedIndex] = [y, m - 1, d, CALENDARS.findIndex(c => c[0] === calendar)];
    return redraw();
  };
  const move = change => () => {
    const total = Number(year.value) * 12 + month.selectedIndex + change;
    if (!Number.isSafeInteger(total)) return;
    [year.value, month.selectedIndex, day] = [Math.floor(total / 12), (total % 12 + 12) % 12, 1];
    redraw();
  };
  const britain = example(1752, 9, 2, "Britain");
  page.append(examples(["Rome, October 1582", example(1582, 10, 4, "Gregorian")], ["Britain, September 1752", britain], ["Sweden, February 1712", example(1712, 2, 30, "Swedish")],
    ["Russia, February 1918", example(1918, 2, 14, "Russia")], ["Greece, February 1923", example(1923, 2, 15, "Greece")]),
    h("div", { class: "calendar" }, h("div", { class: "card" }, h("div", { class: "row" }, h("button", { title: "The month before", onclick: move(-1) }, "‹"), year, month,
      h("button", { title: "The next month", onclick: move(1) }, "›"), which), days, note), h("div", { class: "card" }, selected, details, others)), code.element);
  redraw = latest(async () => {
    try {
      const y = number(year, "year");
      if (Math.abs(y) > 9999999999) throw new RangeError("The year must be from -9,999,999,999 to 9,999,999,999");
      const values = { year: y, month: month.selectedIndex + 1, day, calendar: CALENDARS[which.selectedIndex][1] };
      return { ...await ask("calendar", values), values };
    } catch (error) { return { error: error.message }; }
  }, answer => {
    days.replaceChildren();
    others.replaceChildren();
    note.textContent = answer.error || "";
    selected.textContent = details.textContent = "";
    if (answer.values) code.draw("calendars", { ...answer.values, answer });
    if (answer.error) return;
    const month31 = answer.days, numbers = month31.map(d => d[0]), last = numbers[numbers.length - 1];
    day = answer.day;
    // The month ended early if it has fewer than 28 days
    const y = Number(year.value), usual = new Date(Date.UTC(1600 + (y % 400 + 400) % 400, month.selectedIndex + 1, 0)).getUTCDate();
    const skipped = Array.from({ length: last < 28 ? usual : last }, (_, i) => i + 1).filter(d => !numbers.includes(d));
    days.append(...WEEKDAYS.map(name => h("span", {}, name.slice(0, 3))), ...Array.from({ length: month31[0][1] }, () => h("i")));
    for (const [d] of month31) {
      const after = skipped.includes(d - 1);
      days.append(h("button", { class: d === day ? "primary" : after ? "after" : "", title: after ? "The first day after the gap" : undefined, onclick: () => { day = d; redraw(); } }, String(d)));
    }
    const name = MONTHS[month.selectedIndex];
    if (skipped.length) note.textContent = `${name} ${skipped[0]} to ${skipped[skipped.length - 1]} never happened, so this month had only ${numbers.length} days.`;
    else if (name === "February" && last === 30) note.textContent = "Sweden had a February 30 in 1712, to return to the Julian calendar.  It had skipped a leap day in 1700.";
    selected.textContent = answer.text;
    details.textContent = `${WEEKDAYS[answer.weekday]}, day ${answer.dayOfYear} of the year`;
    others.append(...CALENDARS.flatMap((calendar, i) => [h("span", { class: "label" }, calendar[0]), h("div", {}, answer.others[i])]));
  });
  await britain();
}

async function leapSecondsPage() {
  heading("Leap seconds", "The Earth is a little slower than atomic clocks, so UTC sometimes has a minute with 61 seconds.  Most software ignores them.  Select one, and watch it happen.");
  const BEFORE = 3; // Each list of times begins this many seconds before the leap second
  const dates = h("select", { size: 28, "aria-label": "Leap seconds", onchange: () => { stop(); tick = BEFORE; draw(); } });
  const date = h("div"), clock = h("div", { class: "time" }), passed = h("div"), chart = h("div", { class: "chart" }), code = codePanel();
  const play = h("button", { class: "primary", style: "width:90px", onclick: () => {
    if (timer) return stop();
    tick = 0;
    play.textContent = "Stop";
    timer = setInterval(() => move(1), 1000);
    draw();
  } }, "Play");
  let leaps = [], tick = BEFORE, timer = 0;
  const stop = () => { clearInterval(timer); timer = 0; play.textContent = "Play"; };
  const move = change => {
    tick = Math.max(0, Math.min(leaps[0].ticks.length - 1, tick + change));
    if (tick === leaps[0].ticks.length - 1) stop();
    draw();
  };
  const step = change => () => { stop(); move(change); };
  function draw() {
    const leap = leaps[dates.selectedIndex], now = leap.ticks[tick], two = n => String(n).padStart(2, "0"), time = t => t.slice(1, 4).map(two).join(":");
    [date.textContent, clock.textContent] = [now[0], time(now)];
    clock.classList.toggle("leap", now[3] === 60);
    passed.textContent = now[3] === 60 ? "The leap second" : `${now[4]} ${now[4] === 1 ? "second" : "seconds"} since ${time(leap.ticks[0])}`;
    code.draw("leaps", { year: leap.year, month: leap.month, after: now[4] - BEFORE, text: `${now[0]} ${time(now)}` });
    drawChart();
  }
  function drawChart() {
    const width = chart.clientWidth, height = chart.clientHeight, bottom = height - 24, first = 1972, last = 2030, most = 40;
    if (width < 100 || height < 80) return;
    const x = year => 34 + (year - first) / (last - first) * (width - 50), y = value => bottom - value / most * (bottom - 8);
    const picture = svg("svg", { width, height, role: "img", "aria-label": "Seconds that TAI is ahead of UTC, from 10 in 1972 to 37 since 2017" });
    for (let value = 0; value <= most; value += 10)
      picture.append(svg("line", { x1: x(first), x2: x(last), y1: y(value), y2: y(value), stroke: "#d8dee8" }), svg("text", { x: 8, y: y(value) + 4 }, String(value)));
    for (let year = 1980; year <= last; year += 10) picture.append(svg("text", { x: x(year), y: bottom + 16, "text-anchor": "middle" }, String(year)));
    let ahead = 10, dot;
    const points = [[x(first), y(ahead)]];
    leaps.forEach((leap, i) => {
      const at = x(leap.year + (leap.month === 6 ? .5 : 1));
      points.push([at, y(ahead)], [at, y(++ahead)]);
      if (i === dates.selectedIndex) dot = [svg("circle", { cx: at, cy: y(ahead), r: 6, fill: "#b45309" }), svg("text", { x: at - 12, y: y(ahead) - 7, "text-anchor": "end" }, `${ahead} seconds`)];
    });
    points.push([x(new Date().getUTCFullYear()), y(ahead)]);
    picture.append(svg("polyline", { points: points.join(" "), fill: "none", stroke: "#0f766e", "stroke-width": 2.5 }), ...dot);
    chart.replaceChildren(picture);
  }
  page.append(h("div", { class: "leaps fill" }, dates, h("div", { class: "side" }, h("div", { class: "clock" }, date, clock, passed),
    h("div", {}, play, h("button", { onclick: step(-1) }, "One second back"), h("button", { onclick: step(1) }, "One second forward")),
    h("div", { class: "card" }, h("h3", {}, "Seconds that atomic time (TAI) is ahead of UTC"), chart))), code.element);
  const resized = () => { chart.replaceChildren(); drawChart(); };
  window.addEventListener("resize", resized);
  leave = () => { stop(); window.removeEventListener("resize", resized); };
  redraw = async () => {
    const selected = dates.selectedIndex;
    leaps = (await ask("leaps")).leaps;
    dates.replaceChildren(...leaps.map(leap => h("option", {}, leap.date)));
    dates.selectedIndex = selected < 0 ? leaps.length - 1 : selected;
    draw();
  };
  await redraw();
}

async function timelinePage() {
  heading("Timeline", "One type holds a moment in 1969 and the age of the Earth, each with its own precision.  Equal steps along the line are each 10 times further from today.  Select an event.");
  const picture = h("div", { class: "timeline" }), frame = h("div", { class: "card fill", style: "display:grid" }, picture);
  const [title, when, code, label, distance, atomic] = [h("h3", { style: "margin:0 0 2px" }), h("div", { class: "result" }), h("div", { class: "code", style: "margin-top:10px;color:var(--muted)" }),
    h("div", { class: "label" }), h("div", { class: "result", style: "font-size:16px;color:var(--ink)" }), h("div", { class: "code" })];
  let events = [], chosen = 9;
  page.append(frame, h("div", { class: "card two" }, h("div", {}, title, when, code),
    h("div", {}, label, distance, h("div", { class: "label", style: "margin-top:10px" }, "Attoseconds since the Big Bang, as the library stores it"), atomic)));
  function draw() {
    const item = events[chosen], width = picture.clientWidth, axis = picture.clientHeight - 40, most = 11.2, narrow = width < 500;
    [title.textContent, when.textContent, code.textContent, distance.textContent] = [text.events[chosen], item.text, item.code, item.distance];
    label.textContent = item.years < 0 ? "How long before today" : "How long after today";
    atomic.textContent = item.tai.replace(/\B(?=(\d{3})+$)/g, ",");
    const x = years => width / 2 + Math.sign(years) * Math.log10(1 + Math.abs(years)) / most * (width / 2 - 14);
    picture.replaceChildren(h("div", { class: "axis", style: `top:${axis}px` }));
    const mark = (name, at, top) => {
      const element = h("div", { class: "tick", style: `top:${top}px` }, name);
      picture.append(element);
      element.style.left = Math.max(0, Math.min(width - element.offsetWidth, at - element.offsetWidth / 2)) + "px";
    };
    for (const [years, name] of [[10, "10"], [1e3, "1,000"], [1e5, "100,000"], [1e7, "10 million"], [1e9, "1 billion"], [1e11, "100 billion"]]) {
      if (narrow && years !== 1e3 && years !== 1e9) continue; // The others do not fit on a phone
      if (years < 1e10) mark(name, x(-years), axis + 6);
      mark(name, x(years), axis + 6);
    }
    mark("← years ago", 0, axis + 21);
    mark("Today", width / 2, axis + 21);
    mark("years from now →", width, axis + 21);
    // Put each name in the lowest row that has room
    const ends = [], spacing = narrow ? 48 : Math.max(34, Math.min(84, (axis - 40) / 4.5));
    const stems = events.map(() => h("div")), buttons = events.map((event, i) => h("button", { class: i === chosen ? "primary" : "", title: event.text, onclick: () => { chosen = i; draw(); } }, text.events[i]));
    picture.append(...stems, ...buttons);
    events.forEach((event, i) => {
      const at = x(event.years), size = buttons[i].offsetWidth, left = Math.max(0, Math.min(width - size, at - size / 2)), on = i === chosen ? " on" : "";
      let row = ends.findIndex(end => end + 6 < left);
      if (row < 0) row = ends.length;
      ends[row] = left + size;
      const top = axis - 26 - spacing / 2 - row * spacing;
      buttons[i].style.cssText = `left:${left}px;top:${top}px`;
      stems[i].className = "stem" + on;
      stems[i].style.cssText = `left:${at}px;top:${top + 20}px;height:${axis - top - 20}px`;
      picture.append(h("div", { class: "dot" + on, style: `left:${at - 4.5}px;top:${axis - 3.5}px` }));
    });
    const needed = ends.length * spacing + 50; // A narrow picture has more rows, so it must be higher
    if (narrow && picture.clientHeight < needed) {
      picture.style.minHeight = needed + "px";
      draw();
    }
  }
  const resized = () => { picture.replaceChildren(); draw(); };
  window.addEventListener("resize", resized);
  leave = () => window.removeEventListener("resize", resized);
  redraw = async () => {
    events = (await ask("timeline")).events;
    draw();
  };
  await redraw();
}

async function speedPage() {
  heading("Speed", "The Python package has two versions that give the same answers.  The compiled one is a small C extension.  The other uses ctypes, and needs no compiler.");
  const chart = h("div", { class: "speed" }), summary = h("p", { class: "result" }), again = h("button", { onclick: () => redraw() }, "Measure again");
  page.append(h("div", { class: "card" }, h("h3", {}, "Nanoseconds for one operation.  Less is better."), chart, summary, again));
  redraw = async () => {
    again.disabled = true;
    const results = (await ask("speed")).results, most = Math.max(...Object.values(results).flat()), names = Object.keys(results);
    chart.replaceChildren(...text.speed.flatMap((name, i) => [h("div", {}, name), h("div", { class: "bars" }, names.map(version =>
      h("div", { class: version, style: `width:${results[version][i] / most * 100}%` }, `${version}: ${Math.round(results[version][i]).toLocaleString("en-US")}`)))]));
    const total = version => results[version].reduce((sum, value) => sum + Math.log(value), 0) / text.speed.length;
    summary.textContent = names.length === 2 ? `The compiled version is ${Math.exp(total("ctypes") - total("compiled")).toFixed(1)} times faster on average.`
      : "The compiled version was not built, since there was no C compiler when the package was installed.";
    again.disabled = false;
  };
  await redraw();
}

// Start ------------------------------------------------------------------------------------------------------------

const PAGES = [["tour", "Guided tour", tourPage], ["zones", "Time zones", zonesPage], ["arithmetic", "Arithmetic", arithmeticPage], ["uncertainty", "Uncertainty", uncertaintyPage],
  ["calendars", "Calendars", calendarsPage], ["leaps", "Leap seconds", leapSecondsPage], ["timeline", "Timeline", timelinePage],
  ["speed", "Speed", speedPage]];

// The address can end with #page.  With #page/test, press all of its buttons, one at a time.
async function open() {
  const [name, test] = location.hash.slice(1).split("/"), chosen = PAGES.find(entry => entry[0] === name && (name !== "speed" || info.implementations)) || PAGES[0];
  leave();
  leave = () => {};
  redraw = () => {};
  for (const button of document.querySelectorAll("#menu button")) button.toggleAttribute("aria-current", button.dataset.page === chosen[0]);
  // On a phone the menu is a row, which can be wider than the screen, and the page before this one may have been scrolled
  const menu = document.getElementById("menu"), current = menu.querySelector("[aria-current]");
  menu.scrollLeft = current.offsetLeft - (menu.clientWidth - current.offsetWidth) / 2;
  window.scrollTo(0, 0);
  await chosen[2]();
  const settle = async () => { do await new Promise(resolve => setTimeout(resolve, 5)); while (waiting); };
  for (let i = 0; test && i < page.querySelectorAll("button").length; i++) {
    page.querySelectorAll("button")[i].click();
    await settle();
  }
  for (let i = 0; test && i < document.querySelectorAll("#languages button, #switch button").length; i++) {
    document.querySelectorAll("#languages button, #switch button")[i].click();
    await settle();
  }
  document.body.dataset.ready = chosen[0];
}

function drawSwitch() {
  const area = document.getElementById("switch");
  area.hidden = !info.implementations;
  area.replaceChildren();
  if (!info.implementations) return;
  const missing = !info.implementations.includes("compiled");
  area.replaceChildren(h("div", { role: "group", "aria-label": "Version of the Python package" }, ["compiled", "ctypes"].map(name =>
    h("button", { "aria-pressed": String(name === implementation), disabled: name === "compiled" && missing, onclick: () => {
      implementation = name;
      drawSwitch();
      redraw();
    } }, name))), h("small", {}, missing ? "The compiled version was not built." : "Version of the Python package"));
}

// The launcher has a button for each language.  Some may not be installed.
function drawLanguages() {
  const area = document.getElementById("languages"), missing = languages.filter(entry => entry.missing);
  area.hidden = !languages.length;
  area.replaceChildren(...languages.map(entry => h("button", { "aria-pressed": String(entry.id === language), disabled: !!entry.missing, title: entry.missing || undefined,
    onclick: () => choose(entry.id) }, entry.name)), ...(missing.length ? [h("small", {}, missing.map(entry => entry.missing).join("  "))] : []));
}

async function choose(id) {
  if (id === language) return;
  const before = [language, implementation], entry = languages.find(item => item.id === id), starting = document.getElementById("starting");
  [language, implementation] = [id, ""];
  waiting++;
  if (!entry.started) {
    starting.replaceChildren(`Starting ${entry.name}...`, h("p", {}, entry.note || ""));
    starting.hidden = false;
  }
  try {
    const answer = await ask("info");
    if (language !== id) return; // Another one was chosen while this one started
    if (answer.error) {
      entry.missing = answer.error;
      throw new Error(answer.error);
    }
    entry.started = true;
    use(answer);
    if (location.hash.startsWith("#speed") && !info.implementations) location.hash = "tour";
    else await redraw();
  } catch (error) {
    if (language === id) [language, implementation] = before;
    show(error.message);
    drawLanguages();
  } finally {
    starting.hidden = true;
    waiting--;
  }
}

function use(answer) {
  info = answer;
  implementation = info.implementations ? info.implementations[0] : "";
  document.title = languages.length ? "Ultimate Datetime" : `Ultimate Datetime in ${info.language}`;
  document.getElementById("language").textContent = info.language + " demonstration";
  document.getElementById("zones").replaceChildren(...info.zones.map(zone => h("option", { value: zone })));
  document.querySelector("#menu [data-page=speed]").hidden = !info.implementations;
  drawSwitch();
  drawLanguages();
}

let languages = [];

async function start() {
  const [answer, words] = [await ask("info"), await (await fetch("text.json")).json()];
  text = words;
  document.getElementById("menu").append(...PAGES.map(([name, title]) => h("button", { "data-page": name, onclick: () => { location.hash = name; } }, title)));
  if (answer.languages) {
    languages = answer.languages;
    language = answer.chosen;
    languages.find(entry => entry.id === language).started = true;
  }
  use(answer);
  window.addEventListener("hashchange", open);
  if (window.answerHere) return open();
  // The program stops soon after the window closes, unless something asks again, such as when the page is reloaded
  window.addEventListener("pagehide", () => navigator.sendBeacon("api/quit"));
  window.addEventListener("pageshow", event => event.persisted && ask("ping"));
  setInterval(() => ask("ping").catch(() => {}), 2000);
  await open();
}

window.addEventListener("unhandledrejection", event => show(document.body.dataset.problem || String(event.reason)));
window.addEventListener("error", event => show(event.message));
start().catch(error => {
  if (document.getElementById("problem").hidden) show(error.message);
});
