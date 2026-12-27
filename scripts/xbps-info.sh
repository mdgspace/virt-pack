#!/bin/bash
. "$(dirname "$0")/xbps-common.sh"

xbps-query "$(xbps_name)" || die "virt-pack has not installed anything for this folder"
