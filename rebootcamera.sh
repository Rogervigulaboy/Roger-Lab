#!/bin/bash
# reboot_camera.sh - restart an Axis device and time how long it takes to come back
# Usage: ./reboot_camera.sh [camera_ip]
set -uo pipefail

CAM="${1:-}"
[[ -z "$CAM" ]] && read -rp "Camera IP: " CAM
read -rp "User: " CAMUSER
read -rsp "Password: " CAMPASS; echo

timeout=300   # seconds to wait for the device to return

api() { curl -sf --digest -u "$CAMUSER:$CAMPASS" --max-time 5 "$@"; }

# --- Pre-check: reachable, credentials work, show what we're about to reboot
info="$(api "http://$CAM/axis-cgi/param.cgi?action=list&group=Brand.ProdNbr,Properties.Firmware.Version" | tr -d '\r')" \
  || { echo "Cannot reach $CAM or login failed. Nothing was sent." >&2; exit 1; }
model="$(awk -F= '/Brand.ProdNbr/{print $2}' <<< "$info")"
fw_before="$(awk -F= '/Firmware.Version/{print $2}' <<< "$info")"

echo
echo "Target: $CAM   Model: ${model:-?}   Firmware: ${fw_before:-?}"
echo "This will REBOOT the device. Use it on a lab device only."
read -rp "Type the IP address again to confirm: " confirm
[[ "$confirm" == "$CAM" ]] || { echo "Cancelled."; exit 1; }

# --- Send the restart command
start=$(date +%s)
api "http://$CAM/axis-cgi/restart.cgi" >/dev/null \
  || api "http://$CAM/axis-cgi/admin/restart.cgi" >/dev/null \
  || true     # the device may drop the connection while restarting
echo "Restart command sent at $(date +%T)"

# --- Wait for it to go down
echo -n "Waiting for the device to go down"
down_at=""
for ((i = 0; i < 30; i++)); do
  if ! ping -c1 -W1 "$CAM" >/dev/null 2>&1; then
    down_at=$(date +%s); break
  fi
  echo -n "."; sleep 1
done
echo
if [[ -z "$down_at" ]]; then
  echo "The device kept answering ping for 30s, so the restart was probably not accepted." >&2
  echo "Check that the account has admin rights and that this firmware supports restart.cgi." >&2
  exit 1
fi
echo "Went down ${i}s after the command."

# --- Wait for it to come back
echo -n "Waiting for it to come back"
ping_back=""; api_back=""
while (( $(date +%s) - down_at < timeout )); do
  if [[ -z "$ping_back" ]] && ping -c1 -W1 "$CAM" >/dev/null 2>&1; then
    ping_back=$(date +%s)
  fi
  if api "http://$CAM/axis-cgi/param.cgi?action=list&group=Brand.ProdNbr" >/dev/null 2>&1; then
    api_back=$(date +%s); break
  fi
  echo -n "."; sleep 2
done
echo

# --- Report
mkdir -p reports
log="reports/reboot-log.csv"
[[ -f "$log" ]] || echo "timestamp,ip,model,firmware_before,firmware_after,secs_to_ping,secs_to_api,total_secs" > "$log"

if [[ -z "$api_back" ]]; then
  echo "Device did not come back within ${timeout}s." >&2
  echo "$(date '+%F %T'),$CAM,$model,$fw_before,,,,TIMEOUT" >> "$log"
  exit 1
fi

fw_after="$(api "http://$CAM/axis-cgi/param.cgi?action=list&group=Properties.Firmware.Version" | tr -d '\r' | awk -F= '/Firmware.Version/{print $2}')"
t_ping="n/a"; [[ -n "$ping_back" ]] && t_ping=$((ping_back - down_at))
t_api=$((api_back - down_at))
t_total=$((api_back - start))

echo
echo "Back online."
echo "  Ping answered after:     ${t_ping}s"
echo "  Web/API ready after:     ${t_api}s"
echo "  Total (command to API):  ${t_total}s"
echo "  Firmware: ${fw_before:-?} -> ${fw_after:-?}"
echo "$(date '+%F %T'),$CAM,$model,$fw_before,$fw_after,$t_ping,$t_api,$t_total" >> "$log"
