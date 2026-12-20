#!/bin/bash
# factory_default.sh - factory default an Axis device and wait for ping to return
# Usage: ./factory_default.sh [camera_ip] [--hard]
set -uo pipefail

CAM=""; endpoint="factorydefault.cgi"
for arg in "$@"; do
  case "$arg" in
    --hard) endpoint="hardfactorydefault.cgi" ;;
    *) CAM="$arg" ;;
  esac
done
[[ -z "$CAM" ]] && read -rp "Camera IP: " CAM
read -rp "User: " CAMUSER
read -rsp "Password: " CAMPASS; echo

timeout=300

curl -s --digest -u "$CAMUSER:$CAMPASS" --max-time 8 \
  "http://$CAM/axis-cgi/$endpoint" >/dev/null
echo "Sent $endpoint to $CAM at $(date +%T)"

# Wait for it to go down
echo -n "Waiting for the device to go down"
down_at=""
for ((i = 0; i < 30; i++)); do
  if ! ping -c1 -W1 "$CAM" >/dev/null 2>&1; then down_at=$(date +%s); break; fi
  echo -n "."; sleep 1
done
echo
if [[ -z "$down_at" ]]; then
  echo "Device never stopped answering ping. The command was probably not accepted." >&2
  exit 1
fi

# Wait for it to come back
echo -n "Waiting for ping to return"
while (( $(date +%s) - down_at < timeout )); do
  if ping -c1 -W1 "$CAM" >/dev/null 2>&1; then
    echo
    echo "Back on the network after $(( $(date +%s) - down_at ))s."
    exit 0
  fi
  echo -n "."; sleep 2
done
echo
echo "No ping from $CAM within ${timeout}s." >&2
exit 1
