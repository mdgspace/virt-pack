#!/bin/bash
# Run a build under bear, and list the libraries it asked pkg-config for.
# Usage: bear-intercept.sh <build_command> [args...]
#
# Writes the list to $VIRT_PACK_TMP/packages.txt and returns the exit code of
# the build. A build that fails is normal here: CMake and others stop at the
# first missing library. If there is no list at the end, something went wrong.
. "$(dirname "$0")/common.sh"

[ $# -gt 0 ] || die "no build command given"
[ -d "$VIRT_PACK_TMP" ] || die "run this through virt-pack, not directly"

need bear "your package manager, the package is called bear or Bear"
need jq "your package manager, the package is called jq"
need pkg-config "your package manager, the package is called pkg-config or pkgconf"

events="$VIRT_PACK_TMP/events.json"
list="$VIRT_PACK_TMP/packages.txt"
rm -f "${events:?}" "${list:?}"

bear intercept --output "$events" -- "$@"
build=$?
[ -s "$events" ] || die "bear did not record the build. Is the build command correct?"

libs=$(jq -r -f "$(dirname "$0")/pkgconfig-libs.jq" "$events") || die "could not read the events from bear"
printf '%s\n' "$libs" | sed '/^$/d' | sort -u > "$list"

if [ -s "$list" ]; then
    echo "Libraries used by the build: $(paste -sd' ' "$list")"
else
    echo "The build did not ask pkg-config for any library."
    echo "If the project was already built, clean it first and try again."
fi
exit "$build"
