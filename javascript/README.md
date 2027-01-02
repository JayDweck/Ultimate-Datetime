# Ultimate Datetime for JavaScript and TypeScript

Dates and times from the Big Bang to the year 100 billion, to a resolution of one attosecond, with precision, uncertainty, leap seconds, time zones and historical calendars. It works in browsers and in Node 18 or later, and needs no other package. It is the same C library that the other languages use, compiled as WebAssembly, and is about 265 KB when compressed.

```js
import { LocalDatetime, RelCalCoords } from 'ultimate-datetime';

const meet = new LocalDatetime({ zone: 'America/New_York', year: 2019, month: 7, day: 23, hour: 10, precision: 'minute', uncertainty: 1 });
console.log(`${meet.toZone('Asia/Kathmandu')}`);            // 23-Jul-2019 19:45 ± 1 minute Asia/Kathmandu
console.log(`${meet.add(new RelCalCoords({ months: 1 }))}`); // 23-Aug-2019 10:00 ± 1 minute America/New_York
```

- **Months are from 1 to 12**, unlike those of `Date`. `fromDate` and `toDate` convert.
- **JavaScript has no operators for objects**, so use `add`, `subtract`, `multiply` and `divide`, and to compare, `equals`, `compareTo`, `mustBeLess`, `canEqual` and so on. `a < b` is an error, and not a wrong answer.
- To sort, use `times.sort((a, b) => a.compareTo(b))`.
- An invalid date or time throws a `DatetimeError`, such as `SkippedTimeError`. A misspelled name throws a `TypeError`.

[The manual](https://github.com/JayDweck/Ultimate-Datetime/blob/master/MANUAL.md) explains the ideas, which are the same in every language. `src/index.d.ts` lists everything.

## Build and test

This needs [Emscripten](https://emscripten.org) and Node. In this folder:

```sh
sh build.sh
node test/test.js
```
