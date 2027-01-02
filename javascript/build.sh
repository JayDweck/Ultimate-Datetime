#!/bin/sh
# Compile the C library as WebAssembly, and put it in src/library.js.  This needs Emscripten and Node.
set -e
cd "$(dirname "$0")/.."
mkdir -p build
# The functions that C# uses are also those that JavaScript needs
functions=$(sed -nE 's/.*static extern [^ ]+ ([A-Za-z0-9]+)\(.*/_\1/p' csharp/UltimateDatetime/Native.cs | tr '\n' ',')
emcc -std=gnu11 -O2 UltimateDatetimeDLL/UltimateDatetime.c LocalDatetimeDLL/LocalDatetime.c -o build/ultimate-datetime.wasm \
	--no-entry -sSTANDALONE_WASM=1 -sALLOW_MEMORY_GROWTH=1 -sEXPORTED_FUNCTIONS="${functions}_malloc,_free"
node -e "const fs = require('fs'); fs.writeFileSync('javascript/src/library.js',
	'// The C library as WebAssembly, made by build.sh\nexport const library = \'' + fs.readFileSync('build/ultimate-datetime.wasm').toString('base64') + '\';\n')"
