#!/bin/bash
# cam_load.sh - poll an Axis camera's load average from its server report
set -euo pipefail

interval="${1:-60}"
read -rp "Camera IP: " CAM
read -rp "User: " CAMUSER
read -rsp "Password: " CAMPASS; echo

mkdir -p reports
csv="reports/camera-load-$(date +%Y%m%d-%H%M%S).csv"
echo "timestamp,load1,load5,load15" > "$csv"
echo "Polling every ${interval}s. Ctrl+C to stop. Logging to $csv"

while true; do
  ts="$(date '+%Y-%m-%d %H:%M:%S')"
  data="$(curl -sf --digest -u "$CAMUSER:$CAMPASS" \
    "http://$CAM/axis-cgi/serverreport.cgi?mode=text" || true)"
  line="$(grep -m1 -oE 'load average: [0-9.]+, [0-9.]+, [0-9.]+' <<< "$data" || true)"

  if [[ -z "$line" ]]; then
    echo "$ts  no load line found (check report format or credentials)" >&2
  else
    nums="${line#load average: }"
    nums="${nums//, /,}"
    echo "$ts,$nums" >> "$csv"
    echo "$ts  load 1/5/15 min: $nums"
  fi
  sleep "$interval"
done
