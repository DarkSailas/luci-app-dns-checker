#!/bin/sh
set -e
lab=$(mktemp -d)
trap 'rm -rf "$lab"' EXIT
STATE_DIR=$lab
BACKUP_DIR=$lab
FO_HISTORY=$lab/fail_history
fo_allowed(){ return 0; }
eval "$(sed -n '/^fo_wire_ok() {/,/^}/p; /^fo_primary() {/,/^}/p; /^fo_log() {/,/^}/p; /^fo_record_fail() {/,/^}/p' "$1")"
wire() {
    printf '\000\000\201' > "$lab/r"
    printf "$1" >> "$lab/r"
    printf '\000\001\000\001\000\000\000\000\003www\006google\003com\000\000\001\000\001\300\014\000\001\000\001\000\000\000\074\000\004\001\002\003' >> "$lab/r"
}
wire '\200'
if fo_wire_ok "$lab/r"; then exit 1;fi
printf '\004' >> "$lab/r"
fo_wire_ok "$lab/r"
wire '\203'
printf '\004' >> "$lab/r"
if fo_wire_ok "$lab/r"; then exit 1;fi
FO_TYPE=doh; FO_SERVER=backup
sleep(){ :; }
fo_candidates(){ return 1; }
fo_probe(){
    if [ "$2" = backup ];then FO_MS=$reserve;return 0;fi
    FO_MS=$first;first=$next
    [ "$FO_MS" -ge 0 ]
}
first=1800;next=90;reserve=50
fo_primary doh primary
first=1800;next=2000;reserve=800
fo_primary doh primary
reserve=100
if fo_primary doh primary;then exit 1;fi
[ "$FO_SLOW:$PK_TIER" = 1:backup ]
first=-1;next=-1
if fo_primary doh primary;then exit 1;fi
[ "$FO_SLOW" = 0 ]
logger(){ :; }
i=0
while [ "$i" -lt 67 ];do
    fo_log "test https://example.com/private"
    fo_record_fail example
    i=$((i+1))
done
[ "$(wc -l < "$lab/events")" -eq 32 ]
[ "$(wc -l < "$FO_HISTORY")" -eq 64 ]
if grep -q private "$lab/events";then exit 1;fi
echo 'failover tests OK'
