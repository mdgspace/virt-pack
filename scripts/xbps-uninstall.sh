#!/bin/bash
. "$(dirname "$0")/xbps-common.sh"

pkgname=$(xbps_name)
xbps-query "$pkgname" >/dev/null 2>&1 || die "virt-pack has not installed anything for this folder"

as_root xbps-remove -R "$pkgname" || die "failed to remove the packages"
