#!/bin/sh
# Install everything from a folder with the files of a release, update it, and remove it.  For GitHub's computers, not yours:
# it installs and removes programs.
#
#   sh packaging/unix/test_installer.sh FOLDER        With the files of a release
#   sh packaging/unix/test_installer.sh FOLDER new    With new files, and the source in this folder
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
ULTIMATE_DATETIME_FILES=$(cd "$1" && pwd)
export ULTIMATE_DATETIME_FILES
if [ "${2:-}" = new ]; then # GitHub has no source for a version that is not released
	ULTIMATE_DATETIME_SOURCE="$ULTIMATE_DATETIME_FILES/../source.tar.gz"
	export ULTIMATE_DATETIME_SOURCE
	(cd "$HERE/../.." && git archive --prefix=source/ HEAD | gzip > "$ULTIMATE_DATETIME_SOURCE") || exit 1
fi
if [ "$(uname)" = Darwin ]; then TARGET="$HOME/Applications/Ultimate Datetime" ENDING=command; else TARGET="$HOME/.local/share/ultimate-datetime" ENDING=sh; fi
LOG=$(mktemp)
fact() { name=$1; shift; if "$@"; then echo "ok: $name"; else echo "NOT TRUE: $name"; exit 1; fi; }
says() { grep -q "$1" "$LOG"; }
missing() { [ ! -e "$1" ]; }
run() { # CODE ANSWERS PROGRAM...
	code=$1 answers=$2
	shift 2
	echo "=== Answers: $answers"
	{ printf '%s' "$answers" | tr ' ' '\n'; echo; } | "$@" > "$LOG" 2>&1
	result=$?
	cat "$LOG"
	fact "the exit code is $code" [ "$result" = "$code" ]
}
# The demonstrations, Python, R, Julia, PostgreSQL, and start
if [ "$(uname -sm)" = "Darwin x86_64" ]; then
	# The installer cannot add PostgreSQL here, and says where to get it.  R came from its own web site.
	run 1 "y y y y y y" sh "$HERE/install-ultimate-datetime.sh"
	fact "it says where to get PostgreSQL" says "FAILED  PostgreSQL: .*https://www.postgresql.org"
else
	run 0 "y y y y y y" sh "$HERE/install-ultimate-datetime.sh"
	fact "PostgreSQL works" says "OK      PostgreSQL:"
fi
for part in "Ultimate Datetime" Demonstrations Python R Julia; do fact "$part works" says "OK      $part:"; done
fact "the manual" [ -f "$TARGET/Ultimate Datetime manual.pdf" ]
echo "Programs that it installed:"; cat "$TARGET/installed programs.txt" 2>/dev/null
cp "$TARGET/installed programs.txt" "$LOG.programs" 2>/dev/null || : > "$LOG.programs"
cp "$TARGET/new packages.txt" "$LOG.new" 2>/dev/null || : > "$LOG.new"
# Build and use the demonstrations, and leave what they make
(cd "$TARGET/project" && PATH="$HOME/.juliaup/bin:$PATH" ../python/bin/python demos/test_demos.py c cpp python r julia)
fact "the demonstrations answer" [ $? = 0 ]

# Update it.  A file of the user stays, and an old file of ours goes.
echo mine > "$TARGET/project/mine.txt"
echo old > "$TARGET/project/old.txt"
echo project/old.txt >> "$TARGET/installed files.txt"
run 0 "n n n n n n y" sh "$HERE/install-ultimate-datetime.sh"
fact "an old file of ours was deleted" missing "$TARGET/project/old.txt"
fact "the file of the user is still there" [ -f "$TARGET/project/mine.txt" ]
fact "Python still works" "$TARGET/python/bin/python" -c "import ultimate_datetime"

# A damaged file is not used
good=$ULTIMATE_DATETIME_FILES
cp -R "$good" "$good-damaged"
for file in "$good-damaged"/*-libraries-*; do echo x >> "$file"; done
ULTIMATE_DATETIME_FILES="$good-damaged"
run 1 "n n n n n n y" sh "$HERE/install-ultimate-datetime.sh"
fact "a damaged file is refused" says damaged
fact "the earlier files are still there" [ -d "$TARGET/project/demos" ]

# Uninstall.  The first time, do not go on.
run 0 "n" "$TARGET/Uninstall.$ENDING"
fact "nothing is removed without a yes" [ -d "$TARGET/project/demos" ]
run 0 "y y y y y y y y y y y y" "$TARGET/Uninstall.$ENDING"
fact "nothing was left behind" [ "$(cd "$TARGET" && find . -type f)" = ./project/mine.txt ]
fact "every program could be removed" eval '! says "could not be removed"'
while IFS='|' read -r title _; do fact "$title was considered" says "Removing $title"; done < "$LOG.programs"
# Nothing else here needs these, if the installer added them
if grep -q "^R|" "$LOG.programs"; then fact "R was removed" eval '! command -v Rscript > /dev/null'; fi
if grep -q "^PostgreSQL|" "$LOG.programs"; then fact "PostgreSQL was removed" eval '! says "So PostgreSQL was kept"'; fi
if grep -qE '^postgresql-[0-9]+$' "$LOG.new"; then fact "the server was removed" eval '! ls /usr/lib/postgresql/*/bin/postgres > /dev/null 2>&1'; fi
if grep -q "^CMake|" "$LOG.programs"; then fact "CMake was removed" eval '! command -v cmake > /dev/null'; fi
echo "The installer works"
