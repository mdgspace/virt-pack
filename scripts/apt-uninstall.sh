#!/bin/bash
. "$(dirname "$0")/apt-common.sh"

pkgname=$(apt_name)
is_installed "$pkgname" || die "virt-pack has not installed anything for this folder"

# Remove what is no longer needed, but only if virt-pack installed it.
remove=("$pkgname")
if [ -f "$APT_RECORD" ]; then
    plan=$(LC_ALL=C apt-get -s remove --autoremove "$pkgname") || die "apt could not plan the removal"
    while read -r pkg; do
        # apt leaves out the architecture for packages of the native one
        if grep -qxF -e "$pkg" -e "$pkg:$(dpkg --print-architecture)" "$APT_RECORD"; then
            remove+=("$pkg")
        fi
    done < <(printf '%s\n' "$plan" | awk '$1 == "Remv" { print $2 }')
fi

as_root apt-get remove "${remove[@]}" || die "failed to remove the packages"
is_installed "$pkgname" && exit 1

# Forget the packages that are gone.
if [ -f "$APT_RECORD" ]; then
    left=$(LC_ALL=C comm -12 "$APT_RECORD" <(list_installed))
    printf '%s\n' "$left" | sed '/^$/d' > "$APT_RECORD"
fi
exit 0
