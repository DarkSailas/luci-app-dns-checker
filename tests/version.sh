#!/bin/sh
set -e
eval "$(sed -n '/^version_newer() {/,/^}/p' "$1")"
version_newer 1.10.0 1.4.2
! version_newer 1.4.1 1.4.2 || exit 1
! version_newer 1.4.2 1.4.2 || exit 1
version_newer 1.4.3 1.4.2
echo 'Version OK'
