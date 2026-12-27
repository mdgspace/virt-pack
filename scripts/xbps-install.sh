#!/bin/bash
. "$(dirname "$0")/xbps-common.sh"

need xlocate "sudo xbps-install xtools"
need git "sudo xbps-install git"
need fzf "sudo xbps-install fzf"

if [ ! -d "${XLOCATE_GIT:-${XDG_CACHE_HOME:-$HOME/.cache}/xlocate.git}" ]; then
    echo "Downloading the xlocate index, needed only once"
    xlocate -S || die "xlocate -S failed"
fi

# xlocate prints "name-version_revision  /path". Only the name is kept, so that
# the project does not hold back later updates of the library.
find_packages() {
    xlocate -E "^/usr/(lib|share)/pkgconfig/$(escape_regex "$1")\.pc( |\$)" |
        awk '{ print $1 }' | sed -E 's/-[^-]+_[0-9]+$//' | sort -u
}

pkgname=$(xbps_name)
revision=1
current=()
if installed=$(xbps-query -p pkgver "$pkgname") && [ -n "$installed" ]; then
    revision=$(( ${installed##*_} + 1 ))
    mapfile -t current < <(xbps-query -p run_depends "$pkgname" | sed -E 's/[<>=].*$//; /^$/d')
fi
resolve_libs "${current[@]}"

tmpdir=$(mktemp -d) || die "could not create a temporary folder"
trap 'rm -rf "${tmpdir:?}"' EXIT
mkdir -p "$XBPS_REPO" "$tmpdir/empty"

# An empty package that depends on the libraries.
pkgver="$pkgname-1.0_$revision"
rm -f "${XBPS_REPO:?}/${pkgname:?}"-1.0_*.noarch.xbps
(
    cd "$XBPS_REPO" &&
    xbps-create -q -A noarch -n "$pkgver" \
        -s "Libraries installed by virt-pack for one project" \
        -D "$(printf '%s>=0 ' "${PKGS[@]}")" "$tmpdir/empty" &&
    xbps-rindex -c "$XBPS_REPO" >/dev/null &&
    xbps-rindex -f -a "$XBPS_REPO/$pkgver.noarch.xbps"
) || die "failed to build the package"

as_root xbps-install -y -S -R "$XBPS_REPO" "$pkgver" || die "failed to install the packages"

echo
echo "Installed for this project: ${PKGS[*]}"
finish
