#!/bin/sh
# Build Ultimate Datetime on Linux or macOS.  On Windows, use Ultimate Datetime.sln.
#
#   sh build.sh         Build the libraries and the test program in the build directory
#   sh build.sh test    Build, then run the C tests
#
# To use a different compiler, set CC.  E.g., CC=clang sh build.sh
set -e
cd "$(dirname "$0")"
CC="${CC:-cc}"
FLAGS="-std=gnu11 -O2 -fPIC -fvisibility=hidden ${CFLAGS:-}"
mkdir -p build

if [ "$(uname)" = "Darwin" ]; then
	EXT=dylib
	shared() { echo "-dynamiclib -install_name @rpath/$1"; }
	RPATH="-Wl,-rpath,@loader_path"
else
	EXT=so
	shared() { echo "-shared -Wl,-soname,$1"; }
	RPATH="-Wl,-rpath,\$ORIGIN"
fi

LIB=libUltimateDatetimeDLL.$EXT
$CC $FLAGS $(shared $LIB) UltimateDatetimeDLL/UltimateDatetime.c -o build/$LIB -lm
LIB=libLocalDatetimeDLL.$EXT
$CC $FLAGS $(shared $LIB) LocalDatetimeDLL/LocalDatetime.c -o build/$LIB -Lbuild -lUltimateDatetimeDLL "$RPATH" -lm
LIB=libTZLocaltime.$EXT
$CC $FLAGS $(shared $LIB) "TZ Localtime/localtime.c" "TZ Localtime/asctime.c" -o build/$LIB
$CC $FLAGS "Ultimate Datetime/main.c" -o "build/Ultimate Datetime Test" -Lbuild -lLocalDatetimeDLL -lUltimateDatetimeDLL -lTZLocaltime "$RPATH" -lm
echo "Built in $(pwd)/build"

if [ "${1:-}" = "test" ]; then
	# Run in a separate directory, since the test program writes its results to the current directory
	mkdir -p build/test
	cp "Ultimate Datetime/"*.input build/test/
	cd build/test
	"../Ultimate Datetime Test" < /dev/null | tail -1
	echo
	grep "^FAILED" datetimetest.output || echo "$(grep -c "^PASSED" datetimetest.output) tests passed"
	! grep -q "^FAILED" datetimetest.output
fi
