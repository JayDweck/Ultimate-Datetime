#!/bin/sh
# Build and run the checks that need no other files, and write their results to a file.
# The results must be the same on every platform.
#
#   sh codebase-analysis-docs/assets/run_checks.sh RESULTS_FILE
#
# Build the libraries first: build.sh on Linux or macOS, or the Release x64 configuration on Windows.
# On Windows, run this with Git Bash from an "x64 Native Tools Command Prompt".
set -eu
[ $# -eq 1 ] || { echo "Usage: sh run_checks.sh RESULTS_FILE"; exit 2; }
mkdir -p "$(dirname "$1")"
results="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"
cd "$(dirname "$0")/../.."
root="$(pwd)"
assets=codebase-analysis-docs/assets
work=build/checks
mkdir -p $work
: > "$results"

# compile NAME: compile a check, with its second file if there is one
sources() {
	echo "$assets/$1.c"
	[ ! -f "$assets/$1_2.c" ] || echo "$assets/$1_2.c"
}
case "$(uname)" in
MINGW*|MSYS*)
	compile() {
		cl -nologo -O2 -w -I. $(sources $1) "-Fo$work/" "-Fe$work/$1.exe" -link x64/Release/UltimateDatetimeDLL.lib x64/Release/LocalDatetimeDLL.lib > $work/$1.log ||
			{ cat $work/$1.log; exit 1; }
	}
	cp x64/Release/UltimateDatetimeDLL.dll x64/Release/LocalDatetimeDLL.dll $work/
	;;
*)
	compile() {
		${CC:-cc} -std=gnu11 -O2 -w -I. $(sources $1) -o "$work/$1" -Lbuild -lLocalDatetimeDLL -lUltimateDatetimeDLL "-Wl,-rpath,$root/build" -lm -lpthread
	}
	;;
esac

# run NAME EXPECTED LINES: run a check, which must print this many lines that contain EXPECTED
run() {
	echo "Running $1"
	compile $1
	"$work/$1" > $work/$1.txt || { cat $work/$1.txt; echo "$1 stopped with an error"; exit 1; }
	tr -d '\r' < $work/$1.txt > $work/$1.out
	if [ "$(grep -c "$2" $work/$1.out)" -ne "$3" ]; then
		cat $work/$1.out
		echo "$1 FAILED: expected $3 lines with: $2"
		exit 1
	fi
	{ echo "== $1"; cat $work/$1.out; } >> "$results"
}

run check_ticks_roundtrip "calcBad=0 rtBad=0" 8
run check_julian_gregorian " bad=0" 3
run check_country_calendars "wrong label 0, wrong via Julian 0, wrong via Gregorian 0" 1
run check_far_calendars "wrong 0$" 1
run check_calendar_changeovers "rejected 0, wrong ticks 0, +0h changed 0 | to 8 zones each: wrong 0, compare unequal 0, translate() skipped or wrong 0" 13
run check_time_zone_threads "threads that disagree: 0 of 16" 1
run check_threads_dates "wrong results with 8 threads: 0" 1
run check_edge_cases "failed 0" 1
run check_read_text "failed 0" 1
run check_clock_changes "failed 0" 1
run check_counts_rounding "failed 0" 1

# Results of the time zone functions, in 8 parts.  These are only compared between platforms.
echo "Running compare_time_zone_versions"
compile compare_time_zone_versions
echo "== compare_time_zone_versions" >> "$results"
for part in 0 1 2 3 4 5 6 7; do
	"$work/compare_time_zone_versions" $part $work/part.txt > /dev/null
	tr -d '\r' < $work/part.txt >> "$results"
done
echo "All checks passed"
