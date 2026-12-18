#!/bin/bash
# camera_info.sh - device info, snapshot, and server report from an Axis camera
set -euo pipefail

read -rp "Camera IP: " CAM
read -rp "User: " CAMUSER
read -rsp "Password: " CAMPASS; echo

stamp="$(date +%Y%m%d-%H%M%S)"
mkdir -p reports

echo
report="reports/serverreport-$stamp.zip"
if curl -sf --digest -u "$CAMUSER:$CAMPASS" \
  "http://$CAM/axis-cgi/serverreport.cgi?mode=zip_with_image" -o "$report"; then
  echo "Saved server report to $report ($(du -h "$report" | cut -f1))"
else
  rm -f "$report"
  echo "Server report failed (does this account have admin rights?)" >&2
fi
