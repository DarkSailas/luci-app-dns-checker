#!/bin/sh
set -e
lab=$(mktemp -d)
trap 'rm -rf "$lab"' EXIT
STATE_DIR=$lab
BACKUP_DIR=$lab
FO_HISTORY=$lab/history
eval "$(sed -n '/^fo_incident() {/,/^}/p; /^fo_record_fail() {/,/^}/p; /^fo_fails_recent() {/,/^}/p; /^fo_held_bad() {/,/^}/p; /^ap_incident_due() {/,/^}/p; /^fo_dispatch() {/,/^}/p; /^action_autopick() {/,/^}/p; /^ap_running() {/,/^}/p' "$1")"
enabled=1
uci(){ echo "$enabled"; }
bench_running(){ return 1; }
measurement_room(){ return 1; }
AP_PID=$lab/pid
p_server=A
now=$(date +%s)
echo "$((now-3601))|A" > "$FO_HISTORY"
fo_incident A
fo_incident B
fo_incident A
if ap_incident_due A; then exit 1; fi
FO_ARMED=1
fo_held_bad A
fo_held_bad A
[ -z "$FO_PENDING" ]
fo_held_bad A
fo_held_bad A
[ "$(fo_fails_recent A 3600)" = 3 ]
ap_incident_due A
fo_dispatch
[ "$FO_PENDING" = A ]
ap_run(){ [ "$AP_TRIGGER" = incident ]; touch "$lab/ran"; }
measurement_busy(){ :; }
action_autopick incident
[ ! -f "$lab/ran" ]
measurement_room(){ return 0; }
echo $$ > "$AP_PID"
action_autopick incident
[ ! -f "$lab/ran" ]
rm "$AP_PID"
action_autopick incident
[ -f "$lab/ran" ] && [ ! -f "$AP_PID" ]
date +%s > "$lab/incident.last"
if ap_incident_due A; then exit 1; fi
echo "$((now-3600))" > "$lab/incident.last"
ap_incident_due A
enabled=0
if ap_incident_due A; then exit 1; fi
echo incident-ok
