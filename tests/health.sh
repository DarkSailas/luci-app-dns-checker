#!/bin/sh
set -e
lab=$(mktemp -d)
trap 'rm -rf "$lab"' EXIT
STATE_DIR=$lab
fo_allowed(){ return 0; }
eval "$(sed -n '/^fo_candidates() {/,/^}/p; /^fo_health() {/,/^}/p; /^fo_summary() {/,/^}/p; /^fo_pick() {/,/^}/p; /^fo_primary() {/,/^}/p' "$1")"
FO_TYPE=doh; FO_SERVER=b; p_type=doh; p_server=p
AP_PROVIDERS="omit|O|x|1|X
main|M|p|1|P
other|B|b|1|B
one|C|c|1|C
two|D|d|1|D
three|E|e|1|E"
AP_EXCLUDE=omit
enabled=1; busy=0; calls=0
uci(){ echo "$enabled"; }
measurement_room(){ [ "$low" != 1 ]; }
bench_running(){ [ "$busy" = 1 ]; }
ap_running(){ return 1; }
sleep(){ :; }
fo_probe_retry(){ return 1; }
fo_probe(){
    calls=$((calls+1))
    case "$2" in
        p|b) FO_MS=1800;;
        c) return 1;;
        d) FO_MS=25;;
        *) exit 2;;
    esac
}
FO_NEXT=0; FO_SCAN=0
now=$(date +%s)
low=1; fo_health "$now" 1; [ "$calls" = 0 ]; low=0
busy=1; fo_health "$now" 1; [ "$calls" = 0 ]
busy=0; fo_health "$now" 1; fo_health "$((now+299))" 0; [ "$calls" = 3 ]
fo_health "$((now+300))" 0; [ "$calls" = 4 ]
fo_pick; [ "$PK_SERVER:$PK_TIER" = d:alternative ]
calls=0; fo_pick; [ "$calls" = 1 ]
if fo_primary doh p; then exit 1; fi
[ "$FO_SLOW:$PK_SERVER" = 1:d ]
enabled=0
if fo_candidates pick "$now"; then exit 1; fi
awk -v t="$now" 'BEGIN{for(i=300;i>0;i--) print t-i,1,1}' > "$lab/samples"
FO_NEXT=0
fo_health "$now" 0
[ "$(wc -l < "$lab/samples")" -eq 288 ]
fo_summary | jq -e '.samples==288 and .primary==287 and .backup==287 and .ready==0' >/dev/null
echo 'health tests OK'
