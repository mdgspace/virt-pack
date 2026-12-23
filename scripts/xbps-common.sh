#!/bin/bash
# Helpers shared by the xbps scripts. Sourced, not run directly.
. "$(dirname "$0")/common.sh"

XBPS_REPO="$STATE_DIR/xbps-repo"

xbps_name() {
    safe_name "${PWD//\//_}" 'A-Za-z0-9+._-'
}
