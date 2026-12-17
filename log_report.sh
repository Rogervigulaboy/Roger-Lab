#!/bin/bash
# log_report.sh - summarize a web access log
log="${1:-access.log}"

if [[ ! -f "$log" ]]; then
  echo "Usage: $0 <logfile>" >&2
  exit 1
fi

echo "Total requests: $(wc -l < "$log")"

echo -e "\nTop 5 IPs:"
awk '{print $1}' "$log" | sort | uniq -c | sort -rn | head -5

echo -e "\nStatus code counts:"
awk '{print $9}' "$log" | sort | uniq -c | sort -rn

echo -e "\nTop 5 pages:"
awk '{print $7}' "$log" | sort | uniq -c | sort -rn | head -5

echo -e "\nDenied/unauthorized (401/403) by IP:"
awk '$9==401 || $9==403 {print $1}' "$log" | sort | uniq -c | sort -rn
