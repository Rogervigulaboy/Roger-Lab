#!/bin/bash
# generate_log.sh - create a sample web access log
out="${1:-access.log}"
ips=(192.168.1.10 192.168.1.11 192.168.1.12 10.0.0.5 10.0.0.8 172.16.0.20)
paths=(/index.html /login /admin /api/status /api/data /about)
methods=(GET GET GET POST)
codes=(200 200 200 200 301 401 403 404 500)

: > "$out"
for i in $(seq 1 500); do
  ip=${ips[RANDOM % ${#ips[@]}]}
  path=${paths[RANDOM % ${#paths[@]}]}
  method=${methods[RANDOM % ${#methods[@]}]}
  code=${codes[RANDOM % ${#codes[@]}]}
  ts=$(date -d "-$((RANDOM % 1440)) minutes" +"%d/%b/%Y:%H:%M:%S %z")
  printf '%s - - [%s] "%s %s HTTP/1.1" %s %d\n' \
    "$ip" "$ts" "$method" "$path" "$code" $((RANDOM % 5000 + 200)) >> "$out"
done
echo "Wrote 500 lines to $out"
