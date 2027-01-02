// Run the JavaScript examples of MANUAL.md, and compare each value with the comment after it.
import * as package_ from '../src/index.js';

const browser = typeof document !== 'undefined';
const manual = browser ? await (await fetch('MANUAL.md')).text() : (await import('node:fs')).readFileSync(new URL('../../MANUAL.md', import.meta.url), 'utf8');
const chapter = manual.replaceAll('\r', '').split('\n## 18. JavaScript\n')[1].split(/\n#{1,2} /)[0];
const names = { ...package_ };
let passed = 0;
const failures = [];
for (const [, block] of chapter.matchAll(/```js\n(.*?)```/gs)) {
  for (const line of block.trim().split('\n')) {
    if (line.startsWith('import')) continue;
    const [, name, expression, expected] = line.match(/^(?:const (\w+) = )?(.*?);(?:\s*\/\/ (.*))?$/) ?? [];
    if (!expression) { failures.push(`Cannot read: ${line}`); continue; }
    let value;
    try {
      value = new Function(...Object.keys(names), `'use strict'; return ${expression}`)(...Object.values(names));
    } catch (error) {
      value = `${error.name}: ${error.message}`;
      if (!expected) failures.push(`${line}\n    ${value}`);
    }
    if (name) names[name] = value;
    if (expected === undefined) continue;
    if (String(value.toString()) === expected) passed++;
    else failures.push(`${line}\n    ${value.toString()}`);
  }
}
const result = `${passed} examples are right, ${failures.length} wrong\n${failures.join('\n')}`;
console.log(result);
if (browser) document.body.append(Object.assign(document.createElement('pre'), { textContent: result }));
else if (failures.length || !passed) process.exitCode = 1;
