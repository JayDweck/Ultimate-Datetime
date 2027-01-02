// Call the C library, which is compiled as WebAssembly.  A C structure is a Uint8Array with its bytes.
import { library } from './library.js'; // Made by build.sh

const bytes = Uint8Array.from(atob(library), (c) => c.charCodeAt(0));
const module = await WebAssembly.compile(bytes);
// The library only needs these to stop after an internal error
const imports = {};
for (const { module: from, name } of WebAssembly.Module.imports(module)) {
  (imports[from] ??= {})[name] = () => { throw new Error('Internal error in the Ultimate Datetime library'); };
}
const C = (await WebAssembly.instantiate(module, imports)).exports;
C._initialize?.();
const scratchSize = 8192;
const scratch = C.malloc(scratchSize);

// The sizes of the structures, in bytes
export const UTC = 40, LOCAL = 48, REL = 40, DATE = 20, CAL = 40, RELCAL = 32, LOCALCAL = 88, OFFSET = 8, UNCERTAIN = 24, TEXT = -1, NUMBER = 0;
export const BUFFER = Symbol('A place for the C library to write text');
if (C.getTickBits() !== 64 || C.getMaxTZNameLength() !== 33) throw new Error('The Ultimate Datetime library does not match this package');

function readText(address) {
  const memory = new Uint8Array(C.memory.buffer);
  let text = '';
  for (let i = address; memory[i] !== 0; i++) text += String.fromCharCode(memory[i]);
  return text;
}
/** Call a C function with a list of structures of the same size, and two more for it to fill in.  Returns those, or null if the function returns 0. */
export function callList(name, size, list) {
  const at = C.malloc(size * (list.length + 2)) >>> 0, end = at + size * list.length;
  try {
    list.forEach((data, i) => new Uint8Array(C.memory.buffer).set(data, at + size * i));
    if (!C[name](at, list.length, end, end + size)) return null;
    return [end, end + size].map((place) => new Uint8Array(C.memory.buffer, place, size).slice());
  } finally {
    C.free(at);
  }
}
/** Call a C function.  The result is a structure with this many bytes, TEXT or NUMBER. */
export function call(name, result, ...values) {
  let next = scratch;
  const place = (size) => {
    const at = next;
    next = (next + size + 15) & ~15;
    if (next > scratch + scratchSize) throw new RangeError('The text is too long');
    return at;
  };
  const put = (data) => {
    const at = place(data.length);
    new Uint8Array(C.memory.buffer).set(data, at);
    return at;
  };
  // C functions receive structures, and return them, by their address
  const returned = result > 0 ? place(result) : 0;
  const given = values.map((value) => {
    if (value === BUFFER) return place(1600);
    if (value instanceof Uint8Array) return put(value);
    if (typeof value === 'string') {
      // A time zone that does not exist is an error in the C library, so only make sure that it can be read
      return put(Uint8Array.from(value.slice(0, 200) + '\0', (c, i) => (i === Math.min(value.length, 200) ? 0 : c > '\0' && c < '\x80' ? c.charCodeAt(0) : 63)));
    }
    return value;
  });
  if (returned) {
    C[name](returned, ...given);
    return new Uint8Array(C.memory.buffer, returned, result).slice();
  }
  const number = C[name](...given);
  return result === TEXT ? readText(number) : number;
}
