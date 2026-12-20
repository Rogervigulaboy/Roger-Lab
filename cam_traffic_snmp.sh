#!/bin/bash
# cam_traffic.sh - show an Axis camera's network throughput in kbps via SNMP
# Usage: ./cam_traffic.sh [camera_ip] [interval_seconds]
# Optional: IFACE=eth0 (interface name to monitor)
set -uo pipefail

CAM="${1:-}"; interval="${2:-5}"; iface="${IFACE:-eth0}"
[[ -z "$CAM" ]] && read -rp "Camera IP: " CAM
read -rsp "SNMP community: " COMM; echo

command -v snmpget >/dev/null || { echo "Install first: sudo apt install snmp" >&2; exit 1; }
snmp_opts=(-v2c -c "$COMM" -t 2 -r 1)

# Find the interface index by name (IF-MIB ifDescr)
idx="$(snmpwalk "${snmp_opts[@]}" -Oqn "$CAM" 1.3.6.1.2.1.2.2.1.2 2>/dev/null \
  | awk -v want="$iface" '{gsub(/"/,"",$2)} $2==want {n=split($1,a,"."); print a[n]}')"
[[ -z "$idx" ]] && { echo "Interface '$iface' not found (or SNMP not reachable)." >&2; exit 1; }

# Read both counters in one request; prints "in out" or nothing on failure
read_counters() {
  local out
  out="$(snmpget "${snmp_opts[@]}" -Oqv "$CAM" "$1" "$2" 2>/dev/null | tr '\n' ' ')"
  read -r a b <<< "$out"
  [[ "$a" =~ ^[0-9]+$ && "$b" =~ ^[0-9]+$ ]] && echo "$a $b"
}

# Pick 64-bit counters if available, else 32-bit
IN_OID="1.3.6.1.2.1.31.1.1.1.6.$idx"; OUT_OID="1.3.6.1.2.1.31.1.1.1.10.$idx"; bits=64
if [[ -z "$(read_counters "$IN_OID" "$OUT_OID")" ]]; then
  IN_OID="1.3.6.1.2.1.2.2.1.10.$idx"; OUT_OID="1.3.6.1.2.1.2.2.1.16.$idx"; bits=32
  if [[ -z "$(read_counters "$IN_OID" "$OUT_OID")" ]]; then
    echo "Neither 64-bit nor 32-bit counters returned data for index $idx." >&2
    echo "Run snmpwalk on 1.3.6.1.2.1.2.2.1 and check what the camera exposes." >&2
    exit 1
  fi
fi

mkdir -p reports
csv="reports/traffic-$(date +%Y%m%d-%H%M%S).csv"
echo "timestamp,in_kbps,out_kbps" > "$csv"
echo "Monitoring $iface (index $idx, ${bits}-bit counters) on $CAM every ${interval}s. Ctrl+C to stop."
printf '%-10s %12s %12s\n' TIME "IN kbps" "OUT kbps"

prev_in=""; prev_out=""; prev_t=""
while true; do
  vals="$(read_counters "$IN_OID" "$OUT_OID")"
  now="$(date +%s.%N)"

  if [[ -n "$vals" ]]; then
    read -r cin cout <<< "$vals"
    if [[ -n "$prev_t" ]]; then
      din=$((cin - prev_in)); dout=$((cout - prev_out))
      if (( bits == 32 )); then            # handle 32-bit wraparound
        (( din < 0 )) && din=$((din + 4294967296))
        (( dout < 0 )) && dout=$((dout + 4294967296))
      fi
      if (( din >= 0 && dout >= 0 )); then
        read -r kin kout <<< "$(awk -v i="$din" -v o="$dout" -v a="$now" -v b="$prev_t" \
          'BEGIN{dt=a-b; printf "%.1f %.1f", i*8/1000/dt, o*8/1000/dt}')"
        printf '%-10s %12s %12s\n' "$(date +%T)" "$kin" "$kout"
        echo "$(date '+%F %T'),$kin,$kout" >> "$csv"
      else
        echo "$(date +%T)  counter reset (device rebooted?), skipping sample"
      fi
    fi
    prev_in=$cin; prev_out=$cout; prev_t=$now
  else
    echo "$(date +%T)  no data from camera (SNMP timeout?)" >&2
  fi
  sleep "$interval"
done
