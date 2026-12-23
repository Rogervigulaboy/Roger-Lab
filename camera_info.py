import getpass
import os
import sys

import requests
from requests.auth import HTTPDigestAuth

cam = os.environ.get("CAM_IP") or input("Camera IP: ")
user = os.environ.get("CAM_USER") or input("User: ")
password = os.environ.get("CAM_PASS") or getpass.getpass("Password: ")

url = f"http://{cam}/axis-cgi/param.cgi"
params = {"action": "list", "group": "Brand.ProdNbr,Properties.Firmware.Version"}

try:
    r = requests.get(url, params=params, auth=HTTPDigestAuth(user, password), timeout=5)
    r.raise_for_status()
except requests.exceptions.RequestException as e:
    sys.exit(f"Request failed: {e}")

info = {}
for line in r.text.splitlines():
    key, _, value = line.partition("=")
    info[key.strip()] = value.strip()

for key, value in info.items():
    print(f"{key}: {value}")
