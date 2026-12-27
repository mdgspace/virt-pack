#!/bin/bash
. "$(dirname "$0")/apt-common.sh"

pkgname=$(apt_name)
is_installed "$pkgname" || die "virt-pack has not installed anything for this folder"
dpkg -s "$pkgname"
