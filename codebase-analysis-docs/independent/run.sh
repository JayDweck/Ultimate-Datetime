#!/bin/sh
# Compare the library with independent sources.  See README.md.
#
#   sh codebase-analysis-docs/independent/run.sh
#
# Build the libraries first, with build.bat or build.sh.  On Windows, use Git Bash.
# Set PYTHON, JAVA_HOME or CC to choose the programs.  Everything is downloaded to and made in build/independent.
set -eu
cd "$(dirname "$0")/../.."
root="$(pwd)"
here="$root/codebase-analysis-docs/independent"
version=2026f # Of the time zone data in the library
joda=2.15.2
windows=
case "$(uname)" in MINGW*|MSYS*) windows=1; root="$(pwd -W)"; here="$root/codebase-analysis-docs/independent" ;; esac
java="${JAVA_HOME:+$JAVA_HOME/bin/}java"
javac="${JAVA_HOME:+$JAVA_HOME/bin/}javac"
mkdir -p build/independent
cd build/independent
work="$root/build/independent"

echo "Getting the sources"
fetch() { [ -s "$1" ] || { curl -sSfL -o "$1.part" "$2" && mv "$1.part" "$1"; }; }
fetch tai-utc.dat https://maia.usno.navy.mil/ser7/tai-utc.dat
fetch leap-seconds.list https://hpiers.obspm.fr/iers/bul/bulc/ntp/leap-seconds.list
fetch tzcode.tar.gz https://data.iana.org/time-zones/releases/tzcode$version.tar.gz
fetch joda-time.jar https://repo1.maven.org/maven2/joda-time/joda-time/$joda/joda-time-$joda.jar
if [ ! -d env ]; then
	"${PYTHON:-python3}" -m venv env
	if [ -n "$windows" ]; then bin=env/Scripts; else bin=env/bin; fi
	$bin/python -m pip install -q numpy pyerfa python-dateutil tzdata
fi
if [ -n "$windows" ]; then python="$work/env/Scripts/python"; else python="$work/env/bin/python"; fi
# The package in this folder, with the libraries that were just built
export PYTHONPATH="$root/python" PYTHONDONTWRITEBYTECODE=1

echo "Compiling the time zones with IANA's zic and with Joda-Time"
if [ ! -d tzcode ]; then
	mkdir tzcode
	tar xzf tzcode.tar.gz -C tzcode
	(
		cd tzcode
		printf 'static char const PKGVERSION[]="";\nstatic char const TZVERSION[]="%s";\nstatic char const REPORT_BUGS_TO[]="";\n' $version > version.h
		printf '#define TZDEFAULT "localtime"\n#define TZDIR "zoneinfo"\n' > tzdir.h
		options="-DHAVE_GETTEXT=0"
		[ -z "$windows" ] || options="$options -DHAVE_DIRECT_H=1 -DHAVE_FCHMOD=0 -DHAVE_MEMPCPY=1 -DHAVE_LINK=0 -DHAVE_SYMLINK=0
			-DHAVE_GETRANDOM=0 -Dfchown(a,b,c)=0 -Dgetuid()=0 -Dgeteuid()=0 -Dgetgid()=0 -Dgetegid()=0"
		"${CC:-gcc}" -O2 -w $options zic.c -o zic
	) || { rm -rf tzcode; exit 1; }
fi
rm -rf zic joda joda-source classes
mkdir joda joda-source classes
tr -d '\r' < "$root/TZ Database/tzdata-$version-rearguard.zi" > zones.zi
tzcode/zic -b fat -d zic zones.zi
grep -vE "Etc/(UTC|UCT)" zones.zi > joda-source/zones # Joda-Time has its own UTC, and stops if it is given another
separator=:
[ -z "$windows" ] || separator=";"
"$java" -cp joda-time.jar org.joda.time.tz.ZoneInfoCompiler -src joda-source -dst joda zones > joda.txt 2>&1
"$javac" -cp joda-time.jar -d classes "$here/Calendars.java" "$here/Daylight.java"
"$java" -cp "joda-time.jar${separator}classes" Daylight joda daylight.txt
"$java" -cp classes Calendars .

# Run each line, four at a time
echo "Comparing"
rm -rf results
mkdir results
run() { "$python" "$here/$1.py" $(echo "$2" | sed "s/,/ /g") > "results/$1-$(echo "$2" | tr -c 'a-z0-9\n' -).txt" 2>&1 || echo "$1 $2" >> results/failed; }
group() { for job in "$@"; do run "${job%%:*}" "${job#*:}" & done; wait; }
group zones:0,4,./zic zones:1,4,./zic zones:2,4,./zic zones:3,4,./zic
group zones:0,4 zones:1,4 zones:2,4 zones:3,4
group utc:. local_math:1,./zic local_math:2,./zic uncertain:
group calendars:calendars,. calendars:far,. calendars:sums,. calendars:rules,. daylight:daylight.txt
cat results/*.txt
if [ -f results/failed ]; then echo; echo "FAILED:"; cat results/failed; exit 1; fi
echo; echo "The library agrees with every source"
