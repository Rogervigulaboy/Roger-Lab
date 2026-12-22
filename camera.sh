#!/bin/bash
# camera_info.sh - show firmware/model info and save a snapshot from an Axis camera
set -euo pipefail

read -rp "Camera IP: " CAM
read -rp "User: " CAMUSER
read -rsp "Password: " CAMPASS; echo

echo
echo "== Device info =="
curl -s --digest -u "$CAMUSER:$CAMPASS" \
  "http://$CAM/axis-cgi/param.cgi?action=list&group=Properties.Firmware,Brand.ProdNbr"

out="snapshot-$(date +%Y%m%d-%H%M%S).jpg"
curl -s --digest -u "$CAMUSER:$CAMPASS" \
  "http://$CAM/axis-cgi/jpg/image.cgi?resolution=640x480" -o "$out"

echo
echo "Saved snapshot to $out"
