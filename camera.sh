read -rp "Camera IP: " CAM
read -rp "User: " CAMUSER
read -rsp "Password: " CAMPASS; echo

# Firmware and model info (works on most AXIS OS versions)
curl -s --digest -u "$CAMUSER:$CAMPASS" \
  "http://$CAM/axis-cgi/param.cgi?action=list&group=Properties.Firmware,Brand.ProdNbr"

# Snapshot
curl -s --digest -u "$CAMUSER:$CAMPASS" \
  "http://$CAM/axis-cgi/jpg/image.cgi?resolution=640x480" -o snapshot.jpg
