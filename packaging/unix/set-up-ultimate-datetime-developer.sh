#!/bin/sh
# For people who will change Ultimate Datetime, on Linux or macOS: copy the project from GitHub, install what it needs, build
# it, and test it.  To only use it, run install-ultimate-datetime.sh instead.
#
#   curl -fsSLO https://github.com/JayDweck/Ultimate-Datetime/releases/latest/download/set-up-ultimate-datetime-developer.sh
#   sh set-up-ultimate-datetime-developer.sh
#
# install-ultimate-datetime.sh does the work.  If it is not in this folder, this downloads it from the latest release.
set -u
SCRIPT="$(dirname "$0")/install-ultimate-datetime.sh"
if [ ! -f "$SCRIPT" ]; then
	FOLDER=$(mktemp -d "${TMPDIR:-/tmp}/ultimate-datetime-setup.XXXXXX") || exit 1
	trap 'rm -rf "$FOLDER"' EXIT
	SCRIPT="$FOLDER/install-ultimate-datetime.sh"
	ADDRESS=https://github.com/JayDweck/Ultimate-Datetime/releases/latest/download/install-ultimate-datetime.sh
	if command -v curl > /dev/null 2>&1; then curl -fsSL -o "$SCRIPT" "$ADDRESS"; else wget -q -O "$SCRIPT" "$ADDRESS"; fi ||
		{ echo "Could not download it.  Check the connection to the internet."; exit 1; }
fi
sh "$SCRIPT" --developer
