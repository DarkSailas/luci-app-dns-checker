#!/bin/sh
set -e
lab=$(mktemp -d)
trap 'rm -rf "$lab"' EXIT
STATE_DIR=$lab
eval "$(sed -n '/^fo_allowed() {/,/^}/p; /^fo_reject() {/,/^}/p; /^fo_budget() {/,/^}/p; /^fo_apply() {/,/^}/p; /^fo_pick() {/,/^}/p; /^fo_dot_rescue() {/,/^}/p; /^fo_path_check() {/,/^}/p; /^fo_switch() {/,/^}/p; /^fo_return() {/,/^}/p; /^fo_clear() {/,/^}/p' "$1")"
measurement_room(){ [ "$low" = 0 ]; }
bench_running(){ return 1; }
ap_running(){ return 0; }
fo_current(){ echo "$running"; }
fo_set_server(){ running=$1; changes=$((changes+1)); }
fo_entry(){ printf '{"server":"%s"}' "$2"; }
fo_ready(){ [ "$running" != '{"server":"bad"}' ]; }
fo_log(){ :; }
fo_local_dns(){ return 0; }
fo_listener(){ return 0; }
fo_web(){ [ "$web" = 1 ]; }
fo_probe_retry(){ FO_MS=50; return 0; }
fo_candidates(){ return 1; }
fo_probe(){ [ "$1:$2" = dot:free.pereval.top ]; }
uci(){ echo 1; }
low=0; changes=0; web=0
fo_path_check
if fo_path_check; then exit 1; fi
web=1; fo_path_check; [ "$FO_PATH_BAD" = 0 ]
p_type=doh; p_server=main; FO_TYPE=doh; FO_SERVER=bad
cur=$(fo_entry doh main); running=$cur
echo "$cur" > "$lab/primary_entry"
fo_pick; [ "$PK_SERVER" = bad ]
low=1
if fo_switch; then exit 1; fi
[ "$changes" = 0 ]
low=0
if fo_switch; then exit 1; fi
[ "$running" = "$cur" ] && [ "$changes" = 2 ] && [ ! -f "$lab/active" ] || exit 1
if fo_allowed bad; then exit 1; fi
fo_pick; [ "$PK_TYPE" = dot ]; fo_switch; [ -f "$lab/active" ]
cur=$running; fo_return ok; [ ! -f "$lab/active" ]
if fo_budget; then exit 1; fi
echo 1 > "$lab/attempts"; fo_budget
FO_TYPE=udp; FO_SERVER=plain
fo_pick; [ "$PK_TYPE" = dot ]
for n in 1 2 3 4 5 6 7 8 9; do fo_reject "$n"; done
[ "$(wc -l < "$lab/rejected")" = 8 ]
(
    eval "$(sed -n '/^fo_matches() {/,/^}/p; /^fo_wait_primary() {/,/^}/p; /^fo_rollback_check() {/,/^}/p; /^fo_web() {/,/^}/p; /^fo_local_dns() {/,/^}/p' "$1")"
    fo_busy(){ return 1; }
    fo_entry(){ printf '{"server":"%s","type":"https","path":"%s"}' "$2" "${path:-/dns-query}"; }
    ticks=0
    sleep(){ ticks=$((ticks+1)); }
    pidof(){ [ "$ticks" -gt 3 ]; }
    fo_current(){ [ "$ticks" -ge 5 ] && echo '{"type":"https","server":"new"}'; }
    fo_ready(){ return 0; }
    fo_wait_primary doh new
    [ "$ticks" = 5 ]
    if fo_wait_primary doh wrong; then exit 1; fi
    [ "$ticks" = 20 ]
    path=/wrong
    if fo_wait_primary doh new; then exit 1; fi
    path=/dns-query
    fo_ready(){ return 1; }
    fo_log(){ :; }
    if fo_rollback_check doh new; then exit 1; fi
    test -f "$STATE_DIR/repair"
    uci(){ echo 1; }
    curl(){ echo "200:$ip"; }
    ip=1.2.3.4
    if fo_web; then exit 1; fi
    ip=198.18.1.1
    fo_web
    dig(){ echo "$ip"; }
    if fo_local_dns; then exit 1; fi
    ip=1.2.3.4
    fo_local_dns
)
(
    eval "$(sed -n '/^ap_set_primary() {/,/^}/p; /^action_apply_primary() {/,/^}/p; /^fo_rollback_check() {/,/^}/p' "$1" | sed 's@/etc/init.d/podkop restart@mock_restart@g')"
    mock_restart(){ echo restart >> "$lab/calls"; }
    fo_allowed(){ return 0; }
    fo_probe(){ return 0; }
    measurement_room(){ return 0; }
    fo_busy(){ return 1; }
    uci(){ case "$*" in *get*type) echo doh;; *get*server) echo old;; esac; }
    pk_address(){ echo "$2"; }
    fo_reject(){ echo "$1" > "$lab/reject"; }
    fo_log(){ :; }
    fo_wait_primary(){ [ "$2" = "$working" ]; }
    rm -f "$lab/repair"
    working=old
    action_apply_primary doh new ip | jq -e '.status=="error"' >/dev/null
    [ "$(wc -l < "$lab/calls")" = 2 ] && [ "$(cat "$lab/reject")" = new ] || exit 1
    test ! -f "$lab/repair"
    working=none
    action_apply_primary doh new ip | jq -e '.status=="error"' >/dev/null
    test -f "$lab/repair"
    working=new
    action_apply_primary doh new ip | jq -e '.status=="ok"' >/dev/null
)
echo recovery-ok
