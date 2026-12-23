#!/bin/bash
# Helpers shared by the apt scripts. Sourced, not run directly.
. "$(dirname "$0")/common.sh"

# Every package that virt-pack has pulled in, for all projects.
APT_RECORD="$STATE_DIR/apt-installed"

apt_name() {
    local raw=${PWD//\//}
    safe_name "${raw,,}" 'a-z0-9+.-'
}

is_installed() {
    [ "$(dpkg-query -W -f='${db:Status-Status}' "$1" 2>/dev/null)" = installed ]
}

list_installed() {
    dpkg-query -W -f='${db:Status-Status} ${binary:Package}\n' | sed -n 's/^installed //p' | LC_ALL=C sort
}
