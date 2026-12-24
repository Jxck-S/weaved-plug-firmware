#!/usr/bin/env python3
"""Turn the plug's own settings into the git-ignored private overlay. Prints no secrets."""
import hashlib, os, re, sys
P = os.path.dirname(os.path.abspath(__file__)); out = P + '/private/files'
u = {}
for l in open(P + '/private/wireless.uci'):
    k, _, v = l.rstrip('\n').partition('='); u[k] = v[1:-1].replace("'\\''", "'") if v[:1] == "'" else v
i = next(k[:-5] for k, v in u.items() if k.endswith('.mode') and v == 'sta')
ssid, key = u[i + '.ssid'], u[i + '.key']; assert 1 <= len(ssid.encode()) <= 32
if re.fullmatch('[0-9a-fA-F]{64}', key): psk = key.lower()
else:
    assert 8 <= len(key) <= 63; psk = hashlib.pbkdf2_hmac('sha1', key.encode(), ssid.encode(), 4096, 32).hex()
def w(p, t, m=0o600):
    p = out + p; os.makedirs(os.path.dirname(p), exist_ok=True)
    fd = os.open(p, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, m); os.write(fd, t.encode()); os.close(fd); os.chmod(p, m)
w('/etc/plug/wpa.conf', f"ctrl_interface=/var/run/wpa_supplicant\ncountry=US\nnetwork={{\n\tssid={ssid.encode().hex()}\n\tscan_ssid=1\n\tkey_mgmt=WPA-PSK\n\tpsk={psk}\n}}\n")
pw = open(P + '/private/root_password').read().strip(); assert len(pw) >= 8
apssid = 'WeavedPlug-Setup'
w('/etc/plug/ap.conf', f"interface=wlan0\ndriver=nl80211\nssid={apssid}\ncountry_code=US\nhw_mode=g\nchannel=6\nwpa=2\nwpa_key_mgmt=WPA-PSK\nrsn_pairwise=CCMP\nwpa_psk={hashlib.pbkdf2_hmac('sha1', pw.encode(), apssid.encode(), 4096, 32).hex()}\n")
keep = {l.partition('=')[0]: l for l in open(P + '/private/plug-mqtt.conf') if re.match('(MQTT_|NODE=|BASE=)', l)}
assert {'MQTT_HOST', 'MQTT_PORT', 'MQTT_USER', 'MQTT_PASS', 'NODE', 'BASE'} <= set(keep), sorted(keep)
w('/etc/plug/mqtt.conf', ''.join(keep.values()) + 'ENTITY=switch.weaved_plug\n')
w('/etc/dropbear/authorized_keys', open(P + '/private/authorized_key.pub').read())
w('/etc/shadow', f"root:{open(P + '/private/root_hash').read().strip()}:20000:0:99999:7:::\ndaemon:*:0:0:99999:7:::\nftp:*:0:0:99999:7:::\nnetwork:*:0:0:99999:7:::\nnobody:*:0:0:99999:7:::\n")
salt = os.urandom(16).hex(); hh = salt + pw
for _ in range(1500): hh = hashlib.sha256((hh + salt + pw).encode()).hexdigest()
import json; w('/etc/plug/web.json', json.dumps({'user': 'admin', 'salt': salt, 'hash': hh, 'keys': []}) + '\n')
print('private overlay written; Wi-Fi name length', len(ssid), '| MQTT keys', sorted(keep))
