#!/bin/bash
# Helpers shared by the package manager scripts. Sourced, not run directly.
#
# Exit codes of the *-install.sh scripts, read by src/make.c:
#   0   installed something new
#   1   error
#   10  nothing new to install
#   11  installed something new, but some libraries had no package

EXIT_NOTHING_NEW=10
EXIT_SOME_MISSING=11

STATE_DIR="$HOME/.local/share/virt-pack"

die() {
    echo "[ERROR] $*" >&2
    exit 1
}

need() {
    local tool=$1 hint=$2
    command -v "$tool" >/dev/null 2>&1 || die "$tool is not installed. Install it with: $hint"
}

as_root() {
    if [ "$(id -u)" -eq 0 ]; then
        "$@"
    elif command -v sudo >/dev/null 2>&1; then
        sudo "$@"
    elif command -v doas >/dev/null 2>&1; then
        doas "$@"
    else
        die "root access is needed, but neither sudo nor doas is installed"
    fi
}

# Make a package name from the raw name in $1. Characters outside the set $2
# are replaced, and a hash of the folder keeps two such names from clashing.
safe_name() {
    local raw=$1 allowed=$2 clean
    clean=$(printf '%s' "$raw" | LC_ALL=C tr -c "$allowed" '-')
    if [ "$clean" = "$raw" ] && [[ "$clean" =~ ^[A-Za-z0-9_].+ ]]; then
        printf '%s\n' "$clean"
    else
        printf 'virt-pack-%s-%s\n' "$clean" "$(printf '%s' "$PWD" | cksum | cut -d' ' -f1)"
    fi
}

# Escape a library name for use inside a regular expression.
escape_regex() {
    printf '%s' "$1" | sed 's/[.+]/\\&/g'
}

# Pick one package for library $1 from the candidates on stdin, one per line.
choose() {
    local lib=$1 list
    list=$(sort -u)
    if [ -z "$list" ] || [ "$(printf '%s\n' "$list" | wc -l)" -eq 1 ]; then
        printf '%s' "$list"
        return 0
    fi
    if ! { : < /dev/tty; } 2>/dev/null; then
        echo "[ERROR] Several packages provide $lib, and there is no terminal to choose one:" >&2
        printf '%s\n' "$list" | sed 's/^/  /' >&2
        return 1
    fi
    printf '%s\n' "$list" | fzf --prompt="Package for $lib: "
}

# Turn the library names in $VIRT_PACK_TMP/packages.txt into package names.
# The calling script must define find_packages, which prints every package that
# provides the .pc file of library $1. Packages already picked for this folder
# are passed as arguments, and are kept.
# Sets the arrays PKGS (all packages) and MISSING (libraries with no package).
resolve_libs() {
    local lib found pkg old known new=0
    local -a libs
    PKGS=("$@")
    MISSING=()

    [ -f "$VIRT_PACK_TMP/packages.txt" ] || die "run this through virt-pack, not directly"
    mapfile -t libs < "$VIRT_PACK_TMP/packages.txt"

    for lib in "${libs[@]}"; do
        found=$(find_packages "$lib") || die "could not search for $lib"
        if [ -z "$found" ]; then
            # A .pc file that no package owns may have been installed by hand.
            pkg-config --exists "$lib" 2>/dev/null || MISSING+=("$lib")
            continue
        fi

        # Do not ask again about a library that was answered earlier.
        known=0
        for old in "${PKGS[@]}"; do
            if printf '%s\n' "$found" | grep -qxF -- "$old"; then
                known=1
            fi
        done
        [ "$known" -eq 1 ] && continue

        pkg=$(printf '%s\n' "$found" | choose "$lib") || die "no package chosen for $lib"
        echo "$lib is provided by $pkg"
        PKGS+=("$pkg")
        new=1
    done

    if [ "${#MISSING[@]}" -gt 0 ]; then
        echo "[WARNING] No package found for: ${MISSING[*]}" >&2
    fi
    if [ "$new" -eq 0 ]; then
        [ "${#MISSING[@]}" -gt 0 ] && exit 1
        echo "Nothing new to install."
        exit "$EXIT_NOTHING_NEW"
    fi
}

finish() {
    [ "${#MISSING[@]}" -gt 0 ] && exit "$EXIT_SOME_MISSING"
    exit 0
}
