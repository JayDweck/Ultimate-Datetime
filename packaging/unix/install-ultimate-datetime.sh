#!/bin/sh
# Install Ultimate Datetime on Linux or macOS, and the programs that it can be used from:
#
#   curl -fsSLO https://github.com/JayDweck/Ultimate-Datetime/releases/latest/download/install-ultimate-datetime.sh
#   sh install-ultimate-datetime.sh
#
# It asks what to install, shows the list, and then asks again before it changes anything.  Run it again to update or remove
# Ultimate Datetime.  Do not run it with sudo: it asks for your password if it needs to install a program.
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
		ENDING=sh ;;
	Darwin)
		TARGET="$HOME/Applications/Ultimate Datetime"
		WHEELS=macosx
		ENDING=command ;; # Finder runs these after a double-click
	*) echo "This is for Linux and macOS.  On Windows, use Install-Ultimate-Datetime.bat."; exit 1 ;;
esac
FOLDER="$TARGET/project"
LIST="$TARGET/installed files.txt"
PROGRAMS="$TARGET/installed programs.txt" # The other programs that this installed
MENU="${XDG_DATA_HOME:-$HOME/.local/share}/applications/ultimate-datetime.desktop"
WORK=$(mktemp -d "${TMPDIR:-/tmp}/ultimate-datetime.XXXXXX") || exit 1
trap 'rm -rf "$WORK"' EXIT
trap 'exit 1' INT TERM HUP
RESULTS="$WORK/results"
: > "$RESULTS"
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
name_of() { sed -n 's/^[0-9a-f]\{64\} [ *]//p' "$WORK/SHA256SUMS.txt" | grep -E "$1" | head -n 1; }

get_file() { # NAME.  Download it, and check that it is the one that GitHub built
	[ -n "$1" ] || { problem "The release has no file for this system"; return 1; }
	if [ ! -f "$WORK/$1" ]; then
		echo "  Getting $1"
		if [ -n "${ULTIMATE_DATETIME_FILES:-}" ]; then cp "$ULTIMATE_DATETIME_FILES/$1" "$WORK/$1"
		else fetch "$PROJECT/releases/download/v$VERSION/$1" "$WORK/$1"; fi || { problem "Could not download $1"; return 1; }
	fi
	expected=$(grep -F " $1" "$WORK/SHA256SUMS.txt" | grep -E "[ *]$(printf '%s' "$1" | sed 's/[.]/[.]/g')\$" | cut -c 1-64)
	if [ "$(sums "$WORK/$1")" != "$expected" ]; then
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
	libraries=$(name_of "-libraries-$platform[.]tar[.]gz\$")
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
	if [ "$SYSTEM" = Darwin ]; then have brew && echo brew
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

install_packages() { # NAME PACKAGE...  Install those that are missing, and remember them
	title=$1
	shift
	[ -n "$MANAGER" ] || { problem "This does not know how to install programs on this system.  Install $title, then run this again."; return 1; }
	new=
	for package in "$@"; do installed "$package" || new="$new $package"; done
	[ -n "$new" ] || return 0
	step "Installing $title"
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
}

find_python() {
	# The newest Python that the release has a package for
	PYTHON= WHEEL=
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
	for config in /usr/lib/postgresql/*/bin/pg_config /usr/pgsql-*/bin/pg_config /opt/homebrew/opt/postgresql@*/bin/pg_config /usr/local/opt/postgresql@*/bin/pg_config "$(command -v pg_config 2>/dev/null)"; do
		[ -x "$config" ] || continue
		number=$("$config" --version 2>/dev/null | sed -n 's/^PostgreSQL \([0-9]*\).*/\1/p')
		[ "${number:-0}" -ge 16 ] 2>/dev/null && [ -f "$("$config" --pgxs)" ] && [ -x "$("$config" --bindir)/postgres" ] || continue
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

install_r() {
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

install_julia() {
	if ! find_julia; then
		step "Installing Julia, with Julia's own installer"
		fetch https://install.julialang.org "$WORK/julia.sh" && sh "$WORK/julia.sh" --yes < /dev/null || { problem "Julia could not be installed"; return 1; }
		echo "Julia|juliaup|" >> "$PROGRAMS"
		find_julia || { problem "Julia was not installed"; return 1; }
	fi
	step "Adding packages to Julia, and running the Julia tests, which takes a minute or two"
	"$JULIA" -e 'using Pkg; Pkg.add(["Nullables", "UnicodePlots"])' > "$WORK/julia.txt" 2>&1 || { tail -n 15 "$WORK/julia.txt"; problem "Julia could not install its packages"; return 1; }
	"$JULIA" "$FOLDER/Julia Integration/UltimateDT.jl" < /dev/null > "$WORK/julia.txt" 2>&1 || { tail -n 15 "$WORK/julia.txt"; problem "The Julia tests failed"; return 1; }
	NOTE="in Julia: include(\"$FOLDER/Julia Integration/UltimateDT.jl\")"
}

install_postgres() {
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

remove_program() { # TITLE MANAGER PACKAGES.  Never remove something that another program needs
	step "Removing $1"
	# shellcheck disable=SC2086 # The names have no spaces
	case "$2" in
		apt)
			extra=$(apt-get -s remove $3 2>/dev/null | sed -n 's/^Remv \([^ ]*\).*/\1/p' | while read -r package; do
				case " $3 " in (*" $package "*) ;; (*) echo "$package" ;; esac; done | tr '\n' ' ')
			if [ -n "$extra" ]; then echo "  Not removed, as these need it: $extra"; return 1; fi
			$SUDO env DEBIAN_FRONTEND=noninteractive apt-get remove -y -q $3 ;;
		dnf) # rpm stops if another program needs it
			$SUDO rpm -e $3 ;;
		pacman) $SUDO pacman -R --noconfirm $3 ;;
		brew) brew uninstall $3 ;;
		juliaup) if have juliaup; then juliaup self uninstall; else "$HOME/.juliaup/bin/juliaup" self uninstall; fi <<-END
			y
			END
			;;
	esac
}

uninstall() {
	: > "$WORK/chosen"
	if [ -s "$PROGRAMS" ]; then
		echo
		echo "These programs were installed with Ultimate Datetime.  Something else could be using them by now."
		sort -u "$PROGRAMS" > "$WORK/programs"
		while IFS='|' read -r title by packages <&4; do
			[ "$title" != PostgreSQL ] || echo "  (Its databases stay in its data folder, but you need PostgreSQL to read them)"
			if ask "Remove $title too?" n; then echo "$title|$by|$packages" >> "$WORK/chosen"; fi
		done 4< "$WORK/programs"
	fi
	step "Removing Ultimate Datetime"
	if have Rscript; then
		Rscript -e 'if (nzchar(system.file(package = "ultimatedatetime"))) remove.packages("ultimatedatetime", dirname(find.package("ultimatedatetime")))' > /dev/null 2>&1
	fi
	remove_files
	# This made the folder for Python, and nothing else should be in it
	if [ -f "$TARGET/python/pyvenv.cfg" ]; then rm -rf "$TARGET/python"; fi
	rm -f "$PROGRAMS" "$MENU"
	if [ -d "$TARGET" ]; then rmdir "$TARGET" 2>/dev/null || echo "  Your own files are still in $TARGET"; fi
	while IFS='|' read -r title by packages <&4; do
		remove_program "$title" "$by" "$packages" || { CODE=1; echo "  $title could not be removed"; }
	done 4< "$WORK/chosen"
	echo
	echo "Ultimate Datetime was removed."
	if find_postgres; then echo "If you added the PostgreSQL extension, it is still there, as your databases could need it to read their data."; fi
}

# ---- The questions

about() { # FOUND NAME
	if [ "$1" = 0 ]; then echo "  ($2 is on this computer)"; else echo "  ($2 was not found, so this will install it too)"; fi
}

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
		[ $WANT_DEMOS = n ] || echo "The demonstrations$(have cmake || echo ', and CMake to build those in C and C++')"
		[ $WANT_PYTHON = n ] || echo "$([ $found = 0 ] || echo 'Python, and ')Ultimate Datetime and NumPy in a separate Python environment"
		[ $WANT_R = n ] || echo "$([ $found_r = 0 ] || echo 'R, and ')Ultimate Datetime for R"
		[ $WANT_JULIA = n ] || echo "$([ $found_julia = 0 ] || echo 'Julia, and ')the Julia packages Nullables and UnicodePlots"
		[ $WANT_POSTGRES = n ] || echo "$([ $found_postgres = 0 ] || echo 'PostgreSQL, and ')the PostgreSQL extension"
	} > "$WORK/choices"
	# On a Mac, other programs come from Homebrew
	WANT_BREW=n
	if [ "$SYSTEM" = Darwin ] && [ -z "$MANAGER" ]; then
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

	if [ $WANT_BREW = y ]; then
		step "Installing Homebrew"
		fetch https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh "$WORK/brew.sh" && /bin/bash "$WORK/brew.sh" <&3
		for folder in /opt/homebrew/bin /usr/local/bin; do [ ! -x "$folder/brew" ] || PATH="$folder:$PATH"; done
		export PATH
		MANAGER=$(manager)
	fi
	if part "Ultimate Datetime" install_project; then
		[ $WANT_COMPILER = n ] || part "Compiler" install_compiler
		[ $WANT_DEMOS = n ] || part "Demonstrations" install_demonstrations
		[ $WANT_PYTHON = n ] || part "Python" install_python
		[ $WANT_R = n ] || part "R" install_r
		[ $WANT_JULIA = n ] || part "Julia" install_julia
		[ $WANT_POSTGRES = n ] || part "PostgreSQL" install_postgres
	fi
	step "The results"
	cat "$RESULTS"
	echo "To remove it later, run: '$TARGET/Uninstall.$ENDING'"
	if grep -q "^  FAILED" "$RESULTS"; then CODE=1; echo "To try again, run this again.  It keeps what already works."; fi
}

CODE=0
MANAGER=$(manager)
SCRIPT=$0
if [ "${1:-}" = --remove ]; then
	if ask "Remove Ultimate Datetime from this computer?" n; then uninstall; else echo "Nothing was changed."; fi
	exit $CODE
fi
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
if [ -f "$LIST" ] && ask "It is already installed.  Do you want to remove it?" n; then uninstall; else choose; fi
exit $CODE
