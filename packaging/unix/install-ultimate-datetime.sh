#!/bin/sh
# Install Ultimate Datetime on Linux or macOS, and the programs that it can be used from:
#
#   curl -fsSLO https://github.com/JayDweck/Ultimate-Datetime/releases/latest/download/install-ultimate-datetime.sh
#   sh install-ultimate-datetime.sh
#
# It asks what to install, shows the list, and then asks again before it changes anything.  Run it again to update or remove
# Ultimate Datetime.  Do not run it with sudo: it asks for your password if it needs to install a program.
#
# For people who will change Ultimate Datetime, set-up-ultimate-datetime-developer.sh runs this with --developer.  It copies the
# whole project from GitHub, installs what it needs, builds it, and runs its tests.
#
# It is for any POSIX shell, not only bash.  To test a release before it is published, set ULTIMATE_DATETIME_FILES to a folder
# with its files, and ULTIMATE_DATETIME_SOURCE to an archive of the source.

set -u
PROJECT=https://github.com/JayDweck/Ultimate-Datetime
SYSTEM=$(uname -s)
MACHINE=$(uname -m)
case "$SYSTEM" in
	Linux)
		TARGET="${XDG_DATA_HOME:-$HOME/.local/share}/ultimate-datetime"
		WHEELS=manylinux
		ENDING='sh' ;;
	Darwin)
		TARGET="$HOME/Applications/Ultimate Datetime"
		WHEELS=macosx
		ENDING='command' ;; # Finder runs these after a double-click
	*) echo "This is for Linux and macOS.  On Windows, use Install-Ultimate-Datetime.bat."; exit 1 ;;
esac
FOLDER="$TARGET/project"
LIST="$TARGET/installed files.txt"
PROGRAMS="$TARGET/installed programs.txt" # The other programs that this installed
NEW="$TARGET/new packages.txt" # With everything that they needed
MENU="${XDG_DATA_HOME:-$HOME/.local/share}/applications/ultimate-datetime.desktop"
WORK=$(mktemp -d "${TMPDIR:-/tmp}/ultimate-datetime.XXXXXX") || exit 1
trap 'rm -rf "$WORK"' EXIT
trap 'exit 1' INT TERM HUP
RESULTS="$WORK/results"
: > "$RESULTS"
# Homebrew has no ready-made programs for these Macs, and building some of them takes hours.  Use those from their own web sites.
if [ "$SYSTEM-$MACHINE" = Darwin-x86_64 ]; then INTEL_MAC=y; else INTEL_MAC=n; fi
if [ "$(id -u)" = 0 ]; then SUDO=; else SUDO=sudo; fi

# Questions.  If the script itself came through a pipe, get the answers from the terminal.
if [ ! -t 0 ] && [ -z "${ULTIMATE_DATETIME_FILES:-}" ] && (: < /dev/tty) 2>/dev/null; then exec 3< /dev/tty; else exec 3<&0; fi
exec < /dev/null # So that no program takes an answer

ask() { # QUESTION DEFAULT
	while :; do
		if [ "$2" = y ]; then printf '%s [Y/n] ' "$1"; else printf '%s [y/N] ' "$1"; fi
		read -r answer <&3 || { echo; echo "There was no answer, so nothing else was changed."; exit 1; }
		case "${answer:-$2}" in
			y|Y|yes|Yes|YES) return 0 ;;
			n|N|no|No|NO) return 1 ;;
			*) echo "Please type y or n." ;;
		esac
	done
}

step() { printf '\n== %s\n' "$1"; }
problem() { echo "  $1"; echo "$1" > "$WORK/problem"; return 1; }
have() { command -v "$1" > /dev/null 2>&1; }

fetch() { # ADDRESS FILE
	if have curl; then curl -fsSL -o "$2" "$1"; else wget -q -O "$2" "$1"; fi
}

# ---- Files of the release

sums() { if have sha256sum; then sha256sum "$1"; else shasum -a 256 "$1"; fi | cut -d ' ' -f 1; }
name_of() { sed -n 's/^[0-9a-f]\{64\} [ *]//p' "$WORK/SHA256SUMS.txt" | grep -E -e "$1" | head -n 1; }

get_file() { # NAME.  Download it, and check that it is the one that GitHub built
	[ -n "$1" ] || { problem "The release has no file for this system"; return 1; }
	if [ ! -f "$WORK/$1" ]; then
		echo "  Getting $1"
		if [ -n "${ULTIMATE_DATETIME_FILES:-}" ]; then cp "$ULTIMATE_DATETIME_FILES/$1" "$WORK/$1"
		else fetch "$PROJECT/releases/download/v$VERSION/$1" "$WORK/$1"; fi || { problem "Could not download $1"; return 1; }
	fi
	pattern=$(printf '%s' "$1" | sed 's/[.]/[.]/g')
	expected=$(sed -n "s/^\([0-9a-f]*\) [ *]$pattern\$/\1/p" "$WORK/SHA256SUMS.txt")
	if [ -z "$expected" ] || [ "$(sums "$WORK/$1")" != "$expected" ]; then
		rm -f "$WORK/$1"
		problem "$1 was damaged on the way, so it was not used.  Please try again."
	fi
}

remove_files() {
	# Delete only what this installed, and what the programs make when they run.  Then delete the folders that are empty.
	[ -f "$LIST" ] || return 0
	while IFS= read -r file; do
		case "$file" in ''|/*|*..*) continue ;; esac
		rm -f "$TARGET/$file"
	done < "$LIST"
	rm -f "$LIST"
	if [ -d "$FOLDER" ]; then
		find "$FOLDER" -name __pycache__ -type d -prune -exec rm -rf {} +
		rm -rf "$FOLDER/build/demos" "$FOLDER/demos/csharp/bin" "$FOLDER/demos/csharp/obj" "$FOLDER/csharp/UltimateDatetime/bin" "$FOLDER/csharp/UltimateDatetime/obj"
		find "$FOLDER" -depth -type d -exec rmdir {} \; 2>/dev/null
	fi
	return 0
}

install_project() {
	step "Copying Ultimate Datetime"
	case "$SYSTEM-$MACHINE" in
		Linux-x86_64) platform=Linux-x64 ;;
		Linux-aarch64|Linux-arm64) platform=Linux-ARM64 ;;
		Darwin-arm64) platform=macOS-Apple-silicon ;;
		Darwin-x86_64) platform=macOS-Intel ;;
		*) problem "There are no libraries for $SYSTEM on $MACHINE.  The manual says how to build them."; return 1 ;;
	esac
	libraries=$(name_of "-libraries-${platform}[.]tar[.]gz\$")
	manual=$(name_of '-manual[.]pdf$')
	get_file "$libraries" && get_file "$manual" || return 1
	echo "  Getting the source"
	if [ -n "${ULTIMATE_DATETIME_SOURCE:-}" ]; then cp "$ULTIMATE_DATETIME_SOURCE" "$WORK/source.tar.gz"
	else fetch "$PROJECT/archive/refs/tags/v$VERSION.tar.gz" "$WORK/source.tar.gz"; fi || { problem "Could not download the source"; return 1; }
	# Put it together in another folder first, so that a failure leaves what is there now
	new="$WORK/new/project"
	mkdir -p "$new"
	tar -xzf "$WORK/source.tar.gz" -C "$new" --strip-components 1 && tar -xzf "$WORK/$libraries" -C "$new" --strip-components 1 ||
		{ problem "Could not extract the files"; return 1; }
	cp "$WORK/$manual" "$WORK/new/Ultimate Datetime manual.pdf"
	cp "$SCRIPT" "$WORK/new/install-ultimate-datetime.sh"
	printf '#!/bin/sh\nexec sh "$(dirname "$0")/install-ultimate-datetime.sh" --remove\n' > "$WORK/new/Uninstall.$ENDING"
	# Use the separate Python, if it was installed
	printf '#!/bin/sh\ncd "$(dirname "$0")" || exit 1\nPATH="$HOME/.juliaup/bin:/opt/homebrew/bin:/usr/local/bin:$PATH"\nexport PATH\nif [ -x python/bin/python ]; then exec python/bin/python project/demos/launcher.py; fi\nexec python3 project/demos/launcher.py\n' > "$WORK/new/Demonstrations.$ENDING"
	chmod +x "$WORK/new/Uninstall.$ENDING" "$WORK/new/Demonstrations.$ENDING"
	remove_files
	mkdir -p "$TARGET"
	(cd "$WORK/new" && find . -type f | sed 's|^\./||') > "$LIST"
	echo "installed files.txt" >> "$LIST"
	cp -R "$WORK/new/." "$TARGET/" || { problem "Could not copy the files to $TARGET"; return 1; }
	# Be sure that the libraries work here
	case "$SYSTEM" in
		Linux) ldd "$FOLDER/build/libLocalDatetimeDLL.so" > "$WORK/ldd" 2>&1 && ! grep -q "not found" "$WORK/ldd" || { problem "The libraries do not work on this system.  Run: sh '$FOLDER/build.sh'"; return 1; } ;;
	esac
	NOTE="in $TARGET"
}

# ---- Other programs

manager() {
	if [ $INTEL_MAC = y ]; then :
	elif [ "$SYSTEM" = Darwin ]; then have brew && echo brew
	elif have apt-get; then echo apt
	elif have dnf; then echo dnf
	elif have pacman; then echo pacman
	fi
	return 0
}

installed() { # PACKAGE
	case "$MANAGER" in
		apt) dpkg-query -W -f '${Status}' "$1" 2>/dev/null | grep -q "ok installed" ;;
		dnf) rpm -q "$1" > /dev/null 2>&1 ;;
		pacman) pacman -Q "$1" > /dev/null 2>&1 ;;
		brew) brew list --versions "$1" > /dev/null 2>&1 ;;
	esac
}

all_packages() {
	case "$MANAGER" in
		apt) dpkg-query -W -f '${Package}\n' ;;
		dnf) rpm -qa ;;
	esac | sort
}

site() { # NAME
	case "$1" in
		Python*) echo https://www.python.org ;;
		R*) echo https://cran.r-project.org/bin/macosx ;;
		PostgreSQL*) echo https://www.postgresql.org/download/macosx ;;
		*CMake*) echo https://cmake.org/download ;;
		*NET*) echo https://dotnet.microsoft.com/download ;;
		*) echo "its web site" ;;
	esac
}

install_packages() { # NAME PACKAGE...  Install those that are missing, and remember them
	title=$1
	shift
	if [ $INTEL_MAC = y ]; then problem "On a Mac with an Intel processor, get $title from $(site "$title") and install it.  Then run this again."; return 1; fi
	[ -n "$MANAGER" ] || { problem "This does not know how to install programs on this system.  Install $title, then run this again."; return 1; }
	new=
	for package in "$@"; do installed "$package" || new="$new $package"; done
	[ -n "$new" ] || return 0
	step "Installing $title"
	all_packages > "$WORK/before"
	# shellcheck disable=SC2086 # The names have no spaces
	case "$MANAGER" in
		apt)
			[ -f "$WORK/updated" ] || { $SUDO apt-get update -q && : > "$WORK/updated"; }
			$SUDO env DEBIAN_FRONTEND=noninteractive apt-get install -y -q $new ;;
		dnf) $SUDO dnf install -y -q $new ;;
		pacman) $SUDO pacman -Sy --noconfirm --needed $new ;;
		brew) brew install $new ;;
	esac < /dev/null || { problem "$title could not be installed"; return 1; }
	mkdir -p "$TARGET"
	echo "$title|$MANAGER|${new# }" >> "$PROGRAMS"
	all_packages > "$WORK/after"
	comm -13 "$WORK/before" "$WORK/after" >> "$NEW"
}

find_python() {
	# The newest Python that the release has a package for
	PYTHON=''
	WHEEL=''
	for program in python3.15 python3.14 python3.13 python3.12 python3.11 python3.10 python3.9 python3; do
		have "$program" || continue
		# On a new Mac, python3 only offers to install the tools for developers
		if [ "$SYSTEM" = Darwin ] && [ "$(command -v "$program")" = /usr/bin/python3 ] && ! xcode-select -p > /dev/null 2>&1; then continue; fi
		tag=$("$program" -c 'import sys, platform; print("cp%d%d-" % sys.version_info[:2] + platform.machine() if sys.maxsize > 2**32 else "")' 2>/dev/null) || continue
		[ -n "$tag" ] || continue
		found=$(name_of "^ultimate_datetime-.*-${tag%%-*}-.*$WHEELS.*_${tag#*-}[.]whl\$")
		if [ -n "$found" ]; then PYTHON=$program WHEEL=$found; return 0; fi
	done
	return 1
}

find_r() { R=; if have Rscript && Rscript -e 'quit(status = getRversion() < "4.2")' > /dev/null 2>&1; then R=$(command -v Rscript); return 0; fi; return 1; }

find_julia() {
	for JULIA in "$(command -v julia 2>/dev/null)" "$HOME/.juliaup/bin/julia"; do
		if [ -x "$JULIA" ] && "$JULIA" --startup-file=no -e 'exit(VERSION >= v"1.10" ? 0 : 1)' > /dev/null 2>&1; then return 0; fi
	done
	JULIA=
	return 1
}

find_postgres() {
	# Every PostgreSQL from 16 that has the files to build an extension
	POSTGRES=
	for config in /usr/lib/postgresql/*/bin/pg_config /usr/pgsql-*/bin/pg_config /opt/homebrew/opt/postgresql@*/bin/pg_config /usr/local/opt/postgresql@*/bin/pg_config \
		/Library/PostgreSQL/*/bin/pg_config /Applications/Postgres.app/Contents/Versions/*/bin/pg_config "$(command -v pg_config 2>/dev/null)"; do
		[ -x "$config" ] || continue
		number=$("$config" --version 2>/dev/null | sed -n 's/^PostgreSQL \([0-9]*\).*/\1/p')
		[ "${number:-0}" -ge 16 ] 2>/dev/null && [ -f "$("$config" --pgxs)" ] && [ -f "$("$config" --includedir-server)/postgres.h" ] && [ -x "$("$config" --bindir)/postgres" ] || continue
		case "$POSTGRES" in *" $number="*) continue ;; esac
		POSTGRES="$POSTGRES $number=$config"
	done
	[ -n "$POSTGRES" ]
}

find_compiler() {
	if [ "$SYSTEM" = Darwin ]; then xcode-select -p > /dev/null 2>&1; else have cc && have c++ && have make; fi
}

install_compiler() {
	find_compiler && return 0
	case "$SYSTEM-$MANAGER" in
		Darwin-*)
			step "Installing Apple's tools for developers"
			echo "  A window asks you to agree.  This waits until they are installed."
			xcode-select --install > /dev/null 2>&1
			waited=0
			until xcode-select -p > /dev/null 2>&1; do
				sleep 10
				waited=$((waited + 1))
				[ $waited -lt 360 ] || { problem "Apple's tools for developers were not installed"; return 1; }
			done ;;
		*-apt) install_packages "a C and C++ compiler" build-essential ;;
		*-dnf) install_packages "a C and C++ compiler" gcc gcc-c++ make redhat-rpm-config ;;
		*-pacman) install_packages "a C and C++ compiler" base-devel ;;
		*) problem "Install a C and C++ compiler, then run this again." ;;
	esac
}

# ---- Each part

install_demonstrations() {
	case "$MANAGER" in '') ;; *) have cmake || install_packages CMake cmake || return 1 ;; esac
	if [ "$SYSTEM" = Linux ]; then
		mkdir -p "$(dirname "$MENU")"
		printf '[Desktop Entry]\nType=Application\nName=Ultimate Datetime\nComment=Dates and times from the Big Bang to the year 100 billion\nExec="%s"\nIcon=%s\nTerminal=false\nCategories=Education;Science;\n' \
			"$TARGET/Demonstrations.sh" "$FOLDER/demos/picture.png" > "$MENU"
	fi
	NOTE="run: '$TARGET/Demonstrations.$ENDING'"
}

install_python() {
	if ! find_python; then
		case "$MANAGER" in
			brew) install_packages Python python@3.13 ;;
			pacman) install_packages Python python ;;
			*) install_packages Python python3 ;;
		esac || return 1
		find_python || { problem "The release has no package for this version of Python"; return 1; }
	fi
	# Debian keeps this in another package
	if [ "$MANAGER" = apt ] && ! "$PYTHON" -c 'import ensurepip' 2>/dev/null; then
		install_packages "Python's virtual environments" "python$("$PYTHON" -c 'import sys; print("%d.%d" % sys.version_info[:2])')-venv" || return 1
	fi
	step "Making a Python for Ultimate Datetime"
	get_file "$WHEEL" || return 1
	place="$TARGET/python"
	"$PYTHON" -m venv --clear "$place" || { problem "Python could not make a virtual environment"; return 1; }
	"$place/bin/python" -m pip install -q --disable-pip-version-check --no-deps "$WORK/$WHEEL" || { problem "pip could not install the package"; return 1; }
	"$place/bin/python" -m pip install -q --disable-pip-version-check numpy || echo "  NumPy could not be installed"
	text=$("$place/bin/python" -c 'import ultimate_datetime as u; print(u.__version__, u.UTCDatetime(2019, 7, 23, precision=u.Precision.DAY))')
	[ "$text" = "$VERSION 23-Jul-2019 UTC" ] || { problem "The test of the package failed"; return 1; }
	NOTE="run: '$place/bin/python'"
}

get_r() {
	install_compiler || return 1
	if ! find_r; then
		! have Rscript || { problem "This computer has an older R than 4.2.  Get a new one from https://cran.r-project.org."; return 1; }
		case "$MANAGER" in
			apt) install_packages R r-base-dev ;;
			dnf) install_packages R R-core R-core-devel ;;
			*) install_packages R r ;;
		esac || return 1
		find_r || { problem "The R of this system is older than 4.2.  Get a new one from https://cran.r-project.org."; return 1; }
	fi
}

install_r() {
	get_r || return 1
	step "Building the R package, which takes about a minute"
	package=$(name_of '^ultimatedatetime_.*[.]tar[.]gz$')
	get_file "$package" || return 1
	cat > "$WORK/install.R" <<'END'
file <- commandArgs(TRUE)[1]
folder <- strsplit(Sys.getenv("R_LIBS_USER"), ":")[[1]][1]
dir.create(path.expand(folder), recursive = TRUE, showWarnings = FALSE)
install.packages(file, lib = folder, repos = NULL, type = "source")
library(ultimatedatetime, lib.loc = folder)
cat("works", as.character(packageVersion("ultimatedatetime", lib.loc = folder)), "\n")
END
	"$R" "$WORK/install.R" "$WORK/$package" > "$WORK/r.txt" 2>&1
	grep -q "^works $VERSION" "$WORK/r.txt" || { tail -n 15 "$WORK/r.txt"; problem "R could not build the package"; return 1; }
	NOTE="in R: library(ultimatedatetime)"
}

get_julia() {
	if ! find_julia; then
		step "Installing Julia, with Julia's own installer"
		fetch https://install.julialang.org "$WORK/julia.sh" && sh "$WORK/julia.sh" --yes < /dev/null || { problem "Julia could not be installed"; return 1; }
		echo "Julia|juliaup|" >> "$PROGRAMS"
		find_julia || { problem "Julia was not installed"; return 1; }
	fi
}

get_old_julia_packages() { # Version 2.0.0 was not a package
	step "Adding the packages Nullables and UnicodePlots to Julia"
	"$JULIA" -e 'using Pkg; Pkg.add(["Nullables", "UnicodePlots"])' > "$WORK/julia.txt" 2>&1 || { tail -n 15 "$WORK/julia.txt"; problem "Julia could not install its packages"; return 1; }
}

install_julia() {
	get_julia || return 1
	if [ -f "$FOLDER/julia/Project.toml" ]; then
		step "Adding Ultimate Datetime to Julia"
		"$JULIA" -e 'using Pkg; Pkg.develop(path=ARGS[1]); using UltimateDatetime; println("works ", DateCoords(7, 23, 2019))' "$FOLDER/julia" > "$WORK/julia.txt" 2>&1
		grep -q "^works 23-Jul-2019" "$WORK/julia.txt" || { tail -n 15 "$WORK/julia.txt"; problem "Julia could not add the package"; return 1; }
		NOTE="in Julia: using UltimateDatetime"
		return 0
	fi
	get_old_julia_packages || return 1
	step "Running the Julia tests, which takes a minute or two"
	"$JULIA" "$FOLDER/Julia Integration/UltimateDT.jl" < /dev/null > "$WORK/julia.txt" 2>&1 || { tail -n 15 "$WORK/julia.txt"; problem "The Julia tests failed"; return 1; }
	NOTE="in Julia: include(\"$FOLDER/Julia Integration/UltimateDT.jl\")"
}

get_postgres() {
	install_compiler || return 1
	if ! find_postgres; then
		case "$MANAGER" in
			apt)
				install_packages PostgreSQL postgresql || return 1
				number=$(ls /usr/lib/postgresql 2>/dev/null | sort -n | tail -n 1)
				[ "${number:-0}" -ge 16 ] || { problem "The extension needs PostgreSQL 16, and this system has ${number:-none}.  See https://www.postgresql.org/download."; return 1; }
				install_packages "PostgreSQL's files for developers" "postgresql-server-dev-$number" ;;
			dnf) install_packages PostgreSQL postgresql-server postgresql-server-devel ;;
			pacman) install_packages PostgreSQL postgresql ;;
			brew) install_packages PostgreSQL postgresql@18 ;;
			*) install_packages PostgreSQL ;;
		esac || return 1
		find_postgres || { problem "The extension needs PostgreSQL 16 or later.  See https://www.postgresql.org/download."; return 1; }
	fi
}

install_postgres() {
	get_postgres || return 1
	numbers=
	for server in $POSTGRES; do
		step "Building the extension for PostgreSQL ${server%%=*}"
		rm -rf "$WORK/build"
		mkdir "$WORK/build"
		for part in postgres UltimateDatetimeDLL LocalDatetimeDLL; do cp -R "$FOLDER/$part" "$WORK/build/"; done
		make -C "$WORK/build/postgres" PG_CONFIG="${server#*=}" > "$WORK/make.txt" 2>&1 || { tail -n 15 "$WORK/make.txt"; problem "The extension could not be built"; return 1; }
		# A server of Homebrew belongs to the user
		if [ -w "$("${server#*=}" --pkglibdir)" ]; then run=; else run=$SUDO; fi
		$run make -C "$WORK/build/postgres" PG_CONFIG="${server#*=}" install > "$WORK/make.txt" 2>&1 || { tail -n 15 "$WORK/make.txt"; problem "The extension could not be installed"; return 1; }
		numbers="$numbers ${server%%=*}"
	done
	NOTE="version$numbers.  In each database, run: CREATE EXTENSION ultimate_datetime;"
}

part() { # NAME FUNCTION.  One part that fails does not stop the others
	NOTE=
	rm -f "$WORK/problem"
	if "$2"; then echo "  OK      $1: $NOTE" >> "$RESULTS"; return 0; fi
	echo "  FAILED  $1: $(cat "$WORK/problem" 2>/dev/null)" >> "$RESULTS"
	return 1
}

# ---- Removing it

only_new() { # Succeed if this installed every package in the standard input, so that nothing of the user needs them
	while read -r package; do grep -qxF -e "$package" "$WORK/new packages" || { echo "  $package needs it"; return 1; }; done
}

remove_program() { # TITLE MANAGER PACKAGES.  Returns 2 if something else needs it, so that it was kept
	step "Removing $1"
	# shellcheck disable=SC2086 # The names have no spaces
	case "$2" in
		apt)
			names=$3
			# Debian never removes a database server unless it is named
			[ "$1" != PostgreSQL ] || names="$names $(grep -E '^postgresql-[0-9]+$' "$WORK/new packages" | tr '\n' ' ')"
			apt-get -s remove $names 2>/dev/null | sed -n 's/^Remv \([^ ]*\).*/\1/p' > "$WORK/remove"
			only_new < "$WORK/remove" || return 2
			$SUDO env DEBIAN_FRONTEND=noninteractive apt-get remove -y -q $names || return 1
			# Some packages only bring in others, such as r-base-dev, which brings in R.  Also remove those that this installed and
			# that nothing needs now.
			apt-get -s autoremove 2>/dev/null | sed -n 's/^Remv \([^ ]*\).*/\1/p' | grep -xF -f "$WORK/new packages" > "$WORK/unused" || return 0
			names=$(tr '\n' ' ' < "$WORK/unused")
			apt-get -s remove $names 2>/dev/null | sed -n 's/^Remv \([^ ]*\).*/\1/p' > "$WORK/remove"
			only_new < "$WORK/remove" > /dev/null || return 0
			$SUDO env DEBIAN_FRONTEND=noninteractive apt-get remove -y -q $names ;;
		dnf)
			# dnf would also remove everything that needs these, so use rpm, and only add packages that this installed
			names=$3
			until rpm -e --test $names > "$WORK/rpm" 2>&1; do
				sed -n 's/.*is needed by (installed) //p' "$WORK/rpm" | sed 's/-[0-9]*:/-/' | sort -u > "$WORK/remove"
				[ -s "$WORK/remove" ] || { cat "$WORK/rpm"; return 1; }
				only_new < "$WORK/remove" || return 2
				names="$names $(tr '\n' ' ' < "$WORK/remove")"
			done
			$SUDO rpm -e $names ;;
		pacman)
			pacman -Rs --print $3 > /dev/null 2> "$WORK/remove" || { sed -n 's/^:: /  /p' "$WORK/remove"; return 2; }
			$SUDO pacman -Rs --noconfirm $3 ;;
		brew)
			for package in $3; do
				others=$(brew uses --installed "$package" 2>/dev/null | tr '\n' ' ')
				[ -z "$others" ] || { echo "  These need it: $others"; return 2; }
			done
			brew uninstall $3 ;;
		juliaup)
			program="$HOME/.juliaup/bin/juliaup"
			[ -x "$program" ] || program=juliaup
			# It only asks in a terminal
			if [ ! -t 3 ] || [ ! -t 1 ]; then echo "  Run this in a terminal: $program self uninstall"; return 2; fi
			echo "  Julia's own program asks once more."
			"$program" self uninstall <&3 ;;
	esac
}

uninstall() {
	: > "$WORK/chosen"
	if [ -s "$PROGRAMS" ]; then
		echo
		echo "These programs were installed with Ultimate Datetime.  Something else could be using them by now."
		# The last first, as it can need the others
		awk '!seen[$0]++' "$PROGRAMS" | sed '1!G;h;$!d' > "$WORK/programs"
		while IFS='|' read -r title by packages <&4; do
			[ "$title" != PostgreSQL ] || echo "  (Its databases stay in its data folder, but you need PostgreSQL to read them)"
			if ask "Remove $title too?" n; then echo "$title|$by|$packages" >> "$WORK/chosen"; fi
		done 4< "$WORK/programs"
	fi
	cat "$NEW" > "$WORK/new packages" 2>/dev/null || : > "$WORK/new packages"
	step "Removing Ultimate Datetime"
	if have Rscript; then
		Rscript -e 'if (nzchar(system.file(package = "ultimatedatetime"))) remove.packages("ultimatedatetime", dirname(find.package("ultimatedatetime")))' > /dev/null 2>&1
	fi
	if find_julia; then
		"$JULIA" -e 'using Pkg; haskey(Pkg.project().dependencies, "UltimateDatetime") && Pkg.rm("UltimateDatetime")' > /dev/null 2>&1
	fi
	remove_files
	# This made the folder for Python, and nothing else should be in it
	if [ -f "$TARGET/python/pyvenv.cfg" ]; then rm -rf "$TARGET/python"; fi
	rm -f "$PROGRAMS" "$NEW" "$MENU"
	if [ -d "$TARGET" ]; then rmdir "$TARGET" 2>/dev/null || echo "  Your own files are still in $TARGET"; fi
	while IFS='|' read -r title by packages <&4; do
		remove_program "$title" "$by" "$packages"
		case $? in 0) ;; 2) echo "  So $title was kept." ;; *) CODE=1; echo "  $title could not be removed" ;; esac
	done 4< "$WORK/chosen"
	echo
	echo "Ultimate Datetime was removed."
	if find_postgres; then echo "If you added the PostgreSQL extension, it is still there, as your databases could need it to read their data."; fi
}

# ---- The questions

about() { # FOUND NAME
	if [ "$1" = 0 ]; then echo "  ($2 is on this computer)"
	elif [ $INTEL_MAC = y ] && [ "${2#Julia}" = "$2" ]; then echo "  ($2 was not found.  Get it from $(site "${2#The }") first, as this cannot install it on a Mac with an Intel processor)"; else echo "  ($2 was not found, so this will install it too)"; fi
}

also() { [ "$1" = 0 ] || [ $INTEL_MAC = y ] || printf '%s' "$2"; } # FOUND TEXT.  What this will install too

choose() {
	echo "What would you like to install?  Press Enter for the answer in capitals."
	echo
	WANT_DEMOS=n WANT_PYTHON=n WANT_R=n WANT_JULIA=n WANT_COMPILER=n WANT_POSTGRES=n
	: > "$WORK/choices"
	ask "The demonstrations, which show dates and times in a window?" y && WANT_DEMOS=y
	find_python; found=$?
	about $found Python
	ask "Ultimate Datetime for Python?" y && WANT_PYTHON=y
	find_r; found_r=$?
	about $found_r "R 4.2 or later"
	ask "Ultimate Datetime for R?" "$([ $found_r = 0 ] && echo y || echo n)" && WANT_R=y
	find_julia; found_julia=$?
	about $found_julia "Julia 1.10 or later"
	ask "Ultimate Datetime for Julia?" "$([ $found_julia = 0 ] && echo y || echo n)" && WANT_JULIA=y
	find_postgres; found_postgres=$?
	about $found_postgres "PostgreSQL 16 or later, with its files for developers,"
	ask "The PostgreSQL extension, to keep these dates and times in a database?" "$([ $found_postgres = 0 ] && echo y || echo n)" && WANT_POSTGRES=y
	need=
	if ! find_compiler; then
		if [ $WANT_R$WANT_POSTGRES != nn ]; then need=y
		elif ask "There is no C and C++ compiler.  Install one, to use the libraries from C or C++?" n; then WANT_COMPILER=y; need=y; fi
	fi
	{
		echo "Ultimate Datetime, with the libraries for C, C++ and C#, and the manual"
		[ -z "$need" ] || echo "A C and C++ compiler"
		[ $WANT_DEMOS = n ] || echo "The demonstrations$(have cmake || also 1 ', and CMake to build those in C and C++')"
		[ $WANT_PYTHON = n ] || echo "$(also $found 'Python, and ')Ultimate Datetime and NumPy in a separate Python environment"
		[ $WANT_R = n ] || echo "$(also $found_r 'R, and ')Ultimate Datetime for R"
		[ $WANT_JULIA = n ] || echo "$([ $found_julia = 0 ] || printf '%s' 'Julia, and ')Ultimate Datetime for Julia, with the packages that it needs"
		[ $WANT_POSTGRES = n ] || echo "$(also $found_postgres 'PostgreSQL, and ')the PostgreSQL extension"
	} > "$WORK/choices"
	# On a Mac, other programs come from Homebrew
	WANT_BREW=n
	if [ "$SYSTEM" = Darwin ] && [ $INTEL_MAC = n ] && [ -z "$MANAGER" ]; then
		if [ $WANT_PYTHON$found = y1 ] || [ $WANT_R$found_r = y1 ] || [ $WANT_POSTGRES$found_postgres = y1 ]; then
			WANT_BREW=y
			echo "Homebrew, from https://brew.sh, to install the other programs" >> "$WORK/choices"
		fi
	fi
	echo
	echo "This will install:"
	sed 's/^/  - /' "$WORK/choices"
	echo "The files go in $TARGET"
	ask "Start?" y || { echo "Nothing was changed."; exit 0; }

	[ $WANT_BREW = n ] || install_homebrew
	if part "Ultimate Datetime" install_project; then
		[ $WANT_COMPILER = n ] || part "Compiler" install_compiler
		[ $WANT_DEMOS = n ] || part "Demonstrations" install_demonstrations
		[ $WANT_PYTHON = n ] || part "Python" install_python
		[ $WANT_R = n ] || part "R" install_r
		[ $WANT_JULIA = n ] || part "Julia" install_julia
		[ $WANT_POSTGRES = n ] || part "PostgreSQL" install_postgres
	fi
	show_results
}

show_results() {
	step "The results"
	cat "$RESULTS"
	[ ! -f "$TARGET/Uninstall.$ENDING" ] || echo "To remove what this installed, run: '$TARGET/Uninstall.$ENDING'"
	if grep -q "^  FAILED" "$RESULTS"; then CODE=1; echo "To try again, run this again.  It keeps what already works."; fi
}

install_homebrew() {
	step "Installing Homebrew"
	fetch https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh "$WORK/brew.sh" && /bin/bash "$WORK/brew.sh" <&3
	for folder in /opt/homebrew/bin /usr/local/bin; do [ ! -x "$folder/brew" ] || PATH="$folder:$PATH"; done
	export PATH
	MANAGER=$(manager)
}

# ---- For developers

try() { # NAME PROGRAM...  Run something in the project folder, and only show the end of what it says if it fails
	title=$1
	shift
	step "$title"
	if (cd "$CLONE" && "$@") > "$WORK/log" 2>&1; then grep . "$WORK/log" | tail -n 2 | sed 's/^/  /'; return 0; fi
	tail -n 25 "$WORK/log" | sed 's/^/  /'
	problem "This failed: $title"
}

get_clone() {
	have git || install_packages Git git || return 1
	if [ -e "$CLONE/.git" ]; then NOTE="$CLONE, which was there already and was not changed"; return 0; fi
	step "Copying the project from GitHub"
	git clone --quiet "${ULTIMATE_DATETIME_REPOSITORY:-$PROJECT.git}" "$CLONE" || { problem "Git could not copy the project"; return 1; }
	NOTE="$CLONE"
}

test_c() { install_compiler && try "Building the libraries, and running the C tests" sh build.sh test && NOTE="sh build.sh test"; }

test_cpp() {
	have cmake || install_packages CMake cmake || return 1
	try "Preparing the C++ tests" cmake -S cpp -B build/cpp -DCMAKE_BUILD_TYPE=Release && try "Building the C++ tests" cmake --build build/cpp &&
		try "Running the C++ tests" ctest --test-dir build/cpp --output-on-failure && NOTE="the tests are in cpp"
}

test_csharp() {
	if ! have dotnet; then
		case "$MANAGER" in
			apt) apt-cache show dotnet-sdk-10.0 > /dev/null 2>&1 || $SUDO apt-get update -q > /dev/null
				apt-cache show dotnet-sdk-10.0 > /dev/null 2>&1 || { problem "This system does not have the .NET SDK.  Get it from https://dotnet.microsoft.com/download."; return 1; }
				install_packages ".NET SDK" dotnet-sdk-10.0 ;;
			dnf) install_packages ".NET SDK" dotnet-sdk-10.0 ;;
			pacman) install_packages ".NET SDK" dotnet-sdk ;;
			*) install_packages ".NET SDK" dotnet ;;
		esac || return 1
	fi
	try "Running the C# tests" dotnet run --project csharp/Tests -c Release && NOTE="dotnet run --project csharp/Tests -c Release"
}

find_any_python() {
	for PYTHON in python3 python3.15 python3.14 python3.13 python3.12 python3.11 python3.10 python3.9; do
		have "$PYTHON" && "$PYTHON" -c 'import sys; sys.exit(sys.version_info < (3, 9))' 2>/dev/null && return 0
	done
	PYTHON=
	return 1
}

test_python() {
	if ! find_any_python; then
		case "$MANAGER" in brew) install_packages Python python@3.13 ;; pacman) install_packages Python python ;; *) install_packages Python python3 ;; esac || return 1
		find_any_python || { problem "Python 3.9 or later was not installed"; return 1; }
	fi
	# The package has a part in C, which needs Python's files for developers
	case "$MANAGER" in
		apt) install_packages "Python's files for developers" python3-venv python3-dev ;;
		dnf) install_packages "Python's files for developers" python3-devel ;;
	esac || return 1
	try "Making a Python environment in build/venv" "$PYTHON" -m venv build/venv &&
		try "Adding NumPy and the time zones that the tests compare with" build/venv/bin/python -m pip install -q --disable-pip-version-check numpy tzdata &&
		try "Building the Python package" build/venv/bin/python -m pip install -q --disable-pip-version-check --force-reinstall --no-deps ./python &&
		try "Running the Python tests" build/venv/bin/python python/tests/test_ultimate_datetime.py &&
		NOTE="build/venv/bin/python python/tests/test_ultimate_datetime.py"
}

test_r() {
	get_r && mkdir -p "$CLONE/build/rlib" && try "Building the R package, which takes about a minute" R CMD INSTALL --library=build/rlib r &&
		try "Running the R tests" env R_LIBS="$CLONE/build/rlib" "$R" -e 'setwd("r/tests"); source("test.R")' && NOTE="the tests are in r/tests"
}

test_julia() {
	get_julia || return 1
	if [ -f "$CLONE/julia/Project.toml" ]; then
		try "Running the Julia tests, which takes a minute or two" "$JULIA" --project=julia -e 'using Pkg; Pkg.test()' && NOTE="julia --project=julia -e 'using Pkg; Pkg.test()'"
		return
	fi
	get_old_julia_packages && try "Running the Julia tests, which takes a minute or two" "$JULIA" "Julia Integration/UltimateDT.jl" && NOTE='julia "Julia Integration/UltimateDT.jl"'
}

test_postgres() {
	get_postgres || return 1
	config=${POSTGRES##* }
	config=${config#*=}
	try "Building the extension for PostgreSQL" make -C postgres PG_CONFIG="$config" &&
		NOTE="built in postgres, but not installed or tested.  Then: sudo make install PG_CONFIG=$config"
}

yes_if() { if [ "$1" = 0 ]; then echo y; else echo n; fi; }

developer() {
	echo "Set up a computer to change Ultimate Datetime"
	echo "This copies the whole project, installs what it needs, builds it, and runs its tests."
	echo "You do not need a GitHub account, except to send changes.  To only use the library, run install-ultimate-datetime.sh."
	echo
	# If this is already in a copy of the project, use that
	CLONE=$(cd "$(dirname "$SCRIPT")/../.." 2>/dev/null && pwd)
	if [ ! -e "$CLONE/.git" ] || [ ! -f "$CLONE/build.sh" ]; then
		printf 'Which folder should it go in? [%s] ' "$HOME/Ultimate-Datetime"
		read -r CLONE <&3
		# shellcheck disable=SC2088 # Someone could type a ~, which the shell does not expand here
		case "$CLONE" in '') CLONE="$HOME/Ultimate-Datetime" ;; "~/"*) CLONE="$HOME/${CLONE#"~/"}" ;; /*) ;; *) CLONE="$(pwd)/$CLONE" ;; esac
		if [ ! -e "$CLONE/.git" ] && [ -d "$CLONE" ] && [ -n "$(ls -A "$CLONE")" ]; then echo "$CLONE has other files.  Choose a new folder."; exit 1; fi
	fi
	WANT=
	: > "$WORK/choices"
	have git || echo "Install Git" >> "$WORK/choices"
	find_compiler || echo "Install a C and C++ compiler" >> "$WORK/choices"
	have cmake || echo "Install CMake" >> "$WORK/choices"
	echo "The C library is always needed.  Which others will you work on?"
	have dotnet; found=$?
	about $found "The .NET SDK"
	if ask "C#?" "$(yes_if $found)"; then WANT="$WANT csharp"; [ $found = 0 ] || echo "Install the .NET SDK" >> "$WORK/choices"; fi
	find_any_python; found=$?
	about $found "Python 3.9 or later"
	if ask "Python?" "$(yes_if $found)"; then WANT="$WANT python"; [ $found = 0 ] || echo "Install Python" >> "$WORK/choices"; fi
	find_r; found=$?
	about $found "R 4.2 or later"
	if ask "R?" "$(yes_if $found)"; then WANT="$WANT r"; [ $found = 0 ] || echo "Install R" >> "$WORK/choices"; fi
	find_julia; found=$?
	about $found "Julia 1.10 or later"
	if ask "Julia?" "$(yes_if $found)"; then WANT="$WANT julia"; [ $found = 0 ] || echo "Install Julia" >> "$WORK/choices"; fi
	find_postgres; found=$?
	about $found "PostgreSQL 16 or later, with its files for developers,"
	if ask "PostgreSQL?" "$(yes_if $found)"; then WANT="$WANT postgres"; [ $found = 0 ] || echo "Install PostgreSQL" >> "$WORK/choices"; fi
	WANT_BREW=n
	if [ "$SYSTEM" = Darwin ] && [ $INTEL_MAC = n ] && [ -z "$MANAGER" ] && grep -vqE 'compiler|Julia' "$WORK/choices"; then
		WANT_BREW=y
		echo "Install Homebrew, from https://brew.sh, to install the others" >> "$WORK/choices"
	fi
	if [ -e "$CLONE/.git" ]; then echo "Use the copy of the project in $CLONE"; else echo "Copy the project to $CLONE"; fi >> "$WORK/choices"
	echo "Build it, and run the tests for C and C++, and for what you chose" >> "$WORK/choices"
	echo
	echo "This will:"
	sed 's/^/  - /' "$WORK/choices"
	ask "Start?" y || { echo "Nothing was changed."; exit 0; }
	[ $WANT_BREW = n ] || install_homebrew
	if part "The project" get_clone && part C test_c; then
		part C++ test_cpp
		for language in $WANT; do
			case "$language" in csharp) title='C#' ;; python) title=Python ;; r) title=R ;; julia) title=Julia ;; *) title=PostgreSQL ;; esac
			part "$title" "test_$language"
		done
	fi
	# Only keep an uninstaller if there is something to remove.  It never deletes the project.
	if [ -f "$PROGRAMS" ] && [ ! -f "$LIST" ]; then
		cp "$SCRIPT" "$TARGET/install-ultimate-datetime.sh"
		printf '#!/bin/sh\nexec sh "$(dirname "$0")/install-ultimate-datetime.sh" --remove\n' > "$TARGET/Uninstall.$ENDING"
		chmod +x "$TARGET/Uninstall.$ENDING"
		printf '%s\n' install-ultimate-datetime.sh "Uninstall.$ENDING" "installed files.txt" > "$LIST"
	fi
	show_results
	echo
	echo "Start with DEVELOPER_GUIDE.md in $CLONE"
	[ -n "$(git config user.email 2>/dev/null)" ] || echo 'Before your first commit, tell Git who you are: git config --global user.name "Your Name", and the same for user.email.'
	echo "To send changes, fork the project on GitHub, and push to your fork."
}

CODE=0
MANAGER=$(manager)
SCRIPT=$0
if [ "${1:-}" = --remove ]; then
	if ask "Remove Ultimate Datetime from this computer?" n; then uninstall; else echo "Nothing was changed."; fi
	exit $CODE
fi
if [ "${1:-}" = --developer ]; then developer; exit $CODE; fi
if [ -n "${ULTIMATE_DATETIME_FILES:-}" ]; then cp "$ULTIMATE_DATETIME_FILES/SHA256SUMS.txt" "$WORK/"
else
	have curl || have wget || { echo "This needs curl or wget.  Install one, then run this again."; exit 1; }
	fetch "$PROJECT/releases/latest/download/SHA256SUMS.txt" "$WORK/SHA256SUMS.txt"
fi || { echo "Could not reach GitHub.  Check the connection to the internet."; exit 1; }
VERSION=$(name_of '-manual[.]pdf$' | sed 's/^Ultimate-Datetime-\(.*\)-manual[.]pdf$/\1/')
[ -n "$VERSION" ] || { echo "The release does not have the files that this needs"; exit 1; }
if [ ! -f "$SCRIPT" ]; then # It came through a pipe
	SCRIPT="$WORK/install-ultimate-datetime.sh"
	fetch "$PROJECT/releases/latest/download/install-ultimate-datetime.sh" "$SCRIPT" || { echo "Save this script in a file, then run it again."; exit 1; }
fi
echo "Ultimate Datetime $VERSION"
echo "Dates and times from the Big Bang to the year 100 billion."
echo
if [ -d "$FOLDER" ] && [ -f "$LIST" ] && ask "It is already installed.  Do you want to remove it?" n; then uninstall; else choose; fi
exit $CODE
