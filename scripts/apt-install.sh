#!/bin/bash
. "$(dirname "$0")/apt-common.sh"

need apt-file "sudo apt install apt-file"
need fzf "sudo apt install fzf"

[ -f "$VIRT_PACK_TMP/packages.txt" ] || die "run this through virt-pack, not directly"
found_files="$VIRT_PACK_TMP/apt-file.txt"

# A search takes several seconds, so look up all libraries at once.
search_all() {
    local names
    names=$(sed 's/[.+]/\\&/g' "$VIRT_PACK_TMP/packages.txt" | paste -sd'|')
    apt-file search -x "^/usr/(lib|share|lib/[^/]+-linux-gnu[^/]*)/pkgconfig/($names)\.pc\$" > "$found_files"
}

# Lines look like "zlib1g-dev: /usr/lib/x86_64-linux-gnu/pkgconfig/zlib.pc"
find_packages() {
    awk -F': ' -v file="/$1.pc" \
        'substr($2, length($2) - length(file) + 1) == file { print $1 }' "$found_files" | sort -u
}

if [ -s "$VIRT_PACK_TMP/packages.txt" ]; then
    echo "Searching for the packages, this can take a few seconds"
    search_all
    ret=$?
    # 0 is found, 1 is no match, more means that there is no index yet
    if [ "$ret" -gt 1 ]; then
        echo "Downloading the apt-file index, needed only once"
        as_root apt-file update || die "apt-file update failed"
        search_all
        ret=$?
    fi
    [ "$ret" -le 1 ] || die "apt-file search failed"
fi

pkgname=$(apt_name)
current=()
if is_installed "$pkgname"; then
    mapfile -t current < <(dpkg-query -W -f='${Depends}\n' "$pkgname" | tr -d ' ' | tr ',' '\n' | sed '/^$/d')
fi
resolve_libs "${current[@]}"

depends=$(printf '%s, ' "${PKGS[@]}")
depends=${depends%, }

tmpdir=$(mktemp -d) || die "could not create a temporary folder"
trap 'rm -rf "${tmpdir:?}"' EXIT
chmod 755 "$tmpdir"
mkdir -p "$tmpdir/pkg/DEBIAN"
cat > "$tmpdir/pkg/DEBIAN/control" <<EOF
Package: $pkgname
Version: 1.0
Section: misc
Priority: optional
Architecture: all
Depends: $depends
Maintainer: virt-pack <virt-pack@localhost>
Description: Libraries installed by virt-pack for one project
EOF

debfile="$tmpdir/virt-pack.deb"
dpkg-deb --build "$tmpdir/pkg" "$debfile" >/dev/null || die "failed to build the .deb package"

list_installed > "$tmpdir/before"
as_root apt-get install -y "$debfile" || die "failed to install the packages"
list_installed > "$tmpdir/after"

# Remember what is new, so that --remove only touches these packages.
mkdir -p "$STATE_DIR"
touch "$APT_RECORD"
{ cat "$APT_RECORD"; LC_ALL=C comm -13 "$tmpdir/before" "$tmpdir/after"; } |
    grep -vxF -- "$pkgname" | LC_ALL=C sort -u > "$tmpdir/record"
cat "$tmpdir/record" > "$APT_RECORD"

echo
echo "Installed for this project: $depends"
finish
