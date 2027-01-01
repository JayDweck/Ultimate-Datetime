#!/bin/sh
# Install everything from a folder with the files of a release, update it, and remove it.  For GitHub's computers, not yours:
# it installs and removes programs.
#
#   sh packaging/unix/test_installer.sh FOLDER
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
ULTIMATE_DATETIME_FILES=$(cd "$1" && pwd)
ULTIMATE_DATETIME_SOURCE="$ULTIMATE_DATETIME_FILES/../source.tar.gz"
export ULTIMATE_DATETIME_FILES ULTIMATE_DATETIME_SOURCE
(cd "$HERE/../.." && git archive --prefix=source/ HEAD 2>/dev/null | gzip > "$ULTIMATE_DATETIME_SOURCE")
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
run 0 "y y y y y y" sh "$HERE/install-ultimate-datetime.sh"
for part in "Ultimate Datetime" Demonstrations Python R Julia PostgreSQL; do fact "$part works" says "OK      $part:"; done
fact "the manual" [ -f "$TARGET/Ultimate Datetime manual.pdf" ]
echo "Programs that it installed:"; cat "$TARGET/installed programs.txt" 2>/dev/null
cp "$TARGET/installed programs.txt" "$LOG.programs" 2>/dev/null || : > "$LOG.programs"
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
while IFS='|' read -r title by packages; do fact "$title was removed" says "Removing $title"; done < "$LOG.programs"
echo "The installer works"
