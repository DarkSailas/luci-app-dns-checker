#!/bin/sh
set -e
lab=$(mktemp -d)
trap 'rm -rf "$lab"' EXIT
BACKUP_DIR=$lab
AP_PENDING=$lab/pending
eval "$(sed -n '/^ap_ready() {/,/^}/p' "$1")"
yesterday=$(date -d "@$(($(date +%s)-86400))" +%F)
echo "x|X|$yesterday|doh|one|two" > "$AP_PENDING"
ap_ready doh one x two
if ap_ready doh three x two || ap_ready doh one x three; then exit 1; fi
date +%s > "$lab/autopick.last"
if ap_ready doh one x two; then exit 1; fi
echo 0 > "$lab/autopick.last"
echo "x|X|$(date +%F)|doh|one|two" > "$AP_PENDING"
if ap_ready doh one x two; then exit 1; fi
ap_ready udp one x two
cur=one; c_ok=0
ap_ready doh one x two
c_ok=100; c_f24=3; b_f24=0
ap_ready doh one x two
c_f24=0; AP_TRIGGER=incident
ap_ready doh one x two
date +%s > "$lab/autopick.last"
if ap_ready doh one x two; then exit 1; fi
[ "$AP_PAUSE" = 1 ]
(
    CONFIG_FILE=$lab/config
    eval "$(sed -n '/^fo_save() {/,/^}/p' "$1")"
    uci(){ echo "$*" >> "$lab/ops"; }
    fo_save "" none
    grep -Fxq -- "-q del dns-checker.failover.server" "$lab/ops"
    grep -Fxq -- "-q del dns-checker.failover.type" "$lab/ops"
    if grep -Eq 'failover$|web_check' "$lab/ops"; then exit 1; fi
)
(
    eval "$(sed -n '/^fo_recover() {/,/^}/p' "$1" | sed 's@/proc/uptime@$lab/up@g;s@/etc/init.d/podkop@service_stub@g')"
    STATE_DIR=$lab; AP_PENDING=$lab/pending
    AP_PROVIDERS='test|T|new|ip|test'
    measurement_room(){ return 0; }
    ap_running(){ return 1; }
    bench_running(){ return 1; }
    fo_expected(){ [ "$expect" = 1 ]; }
    fo_log(){ :; }
    pidof(){ [ "$live" = 1 ]; }
    fo_current(){ echo valid; }
    service_stub(){ calls=$((calls+1)); }
    uci(){ echo old; }
    pk_url(){ echo old; }
    fo_candidates(){ PK_SERVER=new; }
    ap_set_primary(){ [ "$1 $2" = "new ip" ] || exit 1; swaps=$((swaps+1)); }
    echo '225.0 0' > "$lab/up"
    calls=0; swaps=0; expect=0; live=0
    fo_recover; fo_recover
    [ "$calls" = 0 ]
    expect=1; FO_MISSING=0
    fo_recover; [ "$calls" = 0 ]
    fo_recover; fo_recover; [ "$calls" = 1 ]; [ "$swaps" = 0 ]
    echo '316.0 0' > "$lab/up"
    live=1; fo_recover; [ "$swaps" = 0 ]
    live=0; fo_recover; fo_recover; [ "$swaps" = 1 ]
    echo '1250.0 0' > "$lab/up"
    fo_recover; [ "$calls" = 2 ]
    echo '1350.0 0' > "$lab/up"
    fo_recover; [ "$swaps" = 1 ]
)
(
    STATE_DIR=$lab
    eval "$(sed -n '/^fo_locked() {/,/^}/p; /^ap_valid() {/,/^}/p; /^ap_promote() {/,/^}/p' "$1")"
    take(){ mark=done; }
    mark=idle
    (flock -n 8; if fo_locked take; then exit 1; fi; [ "$mark" = idle ]) 8>"$lab/change.lock"
    fo_locked take
    [ "$mark" = done ]
    fo_busy(){ [ "$busy" = yes ]; }
    pidof(){ echo 1; }
    uci(){ echo "$pending"; }
    measurement_room(){ return 0; }
    ap_snapshot(){ echo "$live"; }
    snapshot=A; live=A; busy=no; pending=""
    ap_valid
    live=B; if ap_valid; then exit 1; fi
    live=A; busy=yes; if ap_valid; then exit 1; fi
    busy=no; pending=edit; if ap_valid; then exit 1; fi
    pending=""
    echo doh > "$lab/active_type"
    echo two > "$lab/active_server"
    echo '{}' > "$lab/backup_entry"
    fo_current(){ echo '{}'; }
    fo_allowed(){ return 0; }
    fo_ready(){ [ "$ready" = yes ]; }
    ready=yes
    ap_promote two
    if ap_promote three; then exit 1; fi
    ready=no
    if ap_promote two; then exit 1; fi
    eval "$(sed -n '/^ap_set_primary() {/,/^}/p' "$1" | sed 's@/etc/init.d/podkop@service_stub@g')"
    service_stub(){ exit 1; }
    pk_address(){ echo "$2"; }
    fo_probe(){ return 0; }
    fo_clear(){ cleared=yes; }
    touch "$lab/active"
    cleared=no
    ap_set_primary two boot
    [ "$cleared" = yes ]
)
echo "gate OK"
