#!/bin/sh
set -eu
eval "$(sed -n '/^pk_address() {/,/^}/p; /^pk_url() {/,/^}/p' "$1")"
for host in freedns.controld.com/p0 dns.comss.one/dns-query dns.example.org:8443/path/; do
    url="https://$host"
    [ "$(pk_address doh "$url")" = "$host" ]
    [ "$(pk_address doh "$host")" = "$host" ]
    [ "$(pk_url doh "$host")" = "$url" ]
    [ "$(pk_url doh "$url")" = "$url" ]
done
[ -z "$(pk_url doh '')" ]
[ "$(pk_address udp 1.1.1.1)" = 1.1.1.1 ]
[ "$(pk_url dot dns.example.org)" = dns.example.org ]
echo podkop-ok
