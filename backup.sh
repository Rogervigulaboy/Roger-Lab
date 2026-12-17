#!/bin/bash
# backup.sh - create a timestamped .tar.gz backup and keep the newest N
set -euo pipefail

src="${1:-}"
dest="${2:-$HOME/backups}"
keep=5

if [[ -z "$src" || ! -d "$src" ]]; then
  echo "Usage: $0 <source_dir> [backup_dir]" >&2
  exit 1
fi

mkdir -p "$dest"
name="$(basename "$src")"
stamp="$(date +%Y%m%d-%H%M%S)"
archive="$dest/${name}-${stamp}.tar.gz"

tar -czf "$archive" -C "$(dirname "$src")" "$name"
echo "Created $archive ($(du -h "$archive" | cut -f1))"

# Delete everything except the newest $keep backups
ls -1t "$dest/${name}-"*.tar.gz | tail -n +$((keep + 1)) | xargs -r rm --
echo "Keeping the newest $keep backups"
