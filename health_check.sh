#!/bin/bash
# health_check.sh - check Axis devices listed in a file
# Usage: ./health_check.sh [devices_file]
set -uo pipefail

list="${1:-devices.txt}"
if [[ ! -f "$list" ]]; then
  echo "Usage: $0 [devices_file]" >&2
  exit 1
fi

read -rp "User: " CAMUSER
read -rsp "Password (same for all devices): " CAMPASS; echo

mkdir -p reports
csv="reports/health-$(date +%Y%m%d-%H%M%S).csv"
echo "timestamp,ip,ping,status,model,firmware,response_ms" > "$csv"

printf '\n%-16s %-5s %-13s %-10s %-12s %s\n' IP PING STATUS MODEL FIRMWARE MS
printf '%s\n' "-----------------------------------------------------------------"

total=0; ok=0

while IFS= read -r ip; do
  ip="${ip%%#*}"                 # strip comments
  ip="${ip//[[:space:]]/}"       # strip whitespace
  [[ -z "$ip" ]] && continue
  total=$((total + 1))

  if ping -c1 -W2 "$ip" >/dev/null 2>&1; then ping_ok="yes"; else ping_ok="no"; fi

  resp="$(curl -s --digest -u "$CAMUSER:$CAMPASS" --max-time 5 \
    -X POST -H "Content-Type: application/json" \
    -d '{"apiVersion":"1.0","method":"getAllProperties"}' \
    -w $'\n%{http_code} %{time_total}' \
    "http://$ip/axis-cgi/basicdeviceinfo.cgi" 2>/dev/null || true)"

  meta="$(tail -n1 <<< "$resp")"
  body="$(sed '$d' <<< "$resp")"
  code="${meta%% *}"
  secs="${meta##* }"
  ms="$(awk -v s="$secs" 'BEGIN{printf "%d", s*1000}')"

  model="-"; fw="-"

  case "$code" in
    200)
      model="$(jq -r '.data.propertyList.ProdNbr // empty' <<< "$body" 2>/dev/null)"
      fw="$(jq -r '.data.propertyList.Version // empty' <<< "$body" 2>/dev/null)"
      status="OK"
      ;;
    401) status="AUTH FAIL" ;;
    000) status="UNREACHABLE" ;;
    *)
      # Older firmware: fall back to param.cgi
      fb="$(curl -sf --digest -u "$CAMUSER:$CAMPASS" --max-time 5 \
        "http://$ip/axis-cgi/param.cgi?action=list&group=Properties.Firmware.Version,Brand.ProdNbr" \
        2>/dev/null | tr -d '\r' || true)"
      if [[ -n "$fb" ]]; then
        model="$(awk -F= '/Brand.ProdNbr/{print $2}' <<< "$fb")"
        fw="$(awk -F= '/Firmware.Version/{print $2}' <<< "$fb")"
        status="OK (legacy)"
      else
        status="NO API ($code)"
      fi
      ;;
  esac

  [[ -z "$model" ]] && model="-"
  [[ -z "$fw" ]] && fw="-"
  [[ "$status" == OK* ]] && ok=$((ok + 1))

  printf '%-16s %-5s %-13s %-10s %-12s %s\n' "$ip" "$ping_ok" "$status" "$model" "$fw" "$ms"
  echo "$(date '+%Y-%m-%d %H:%M:%S'),$ip,$ping_ok,$status,$model,$fw,$ms" >> "$csv"
done < "$list"

echo
echo "$ok of $total devices healthy. Results saved to $csv"
[[ "$ok" -eq "$total" ]]
