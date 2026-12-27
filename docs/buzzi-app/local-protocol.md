# How the app and plug talk

```
Setup:   phone --(open BUZZI-... hotspot)--> plug
At home: phone --(SSDP, then TCP)----------> plug
Away:    phone --(MQTT broker from cloud)--> plug
Updates: plug  --(unknown address)---------> firmware server
```

## Setup

1. The app looks for a Wi-Fi name containing `BUZZI-` (or `BUZZILGT-`, a light version).
2. It joins with an empty password, so the hotspot is open.
3. It finds the plug with SSDP and connects over TCP.
4. It sends `scan_wifi`, then `scan_list`, to get nearby networks.
5. It sends `connect_wifi` with the network name, security type, password and user ID.

No pairing or login step was seen before step 5. That the plug accepts these from anyone is **inferred**.

## Discovery

SSDP on UDP port 1900, over IPv4 (`239.255.255.250`) and IPv6 (`FF02::C`, `FF05::C`). A `NOTIFY` looks like this:

```
NOTIFY * HTTP/1.1
HOST:239.255.255.250:1900
CACHE-CONTROL:max-age=120
LOCATION:<address of the plug>
SERVER:OS/version product/version
NT:<search target>
NTS:ssdp:alive
USN:<device id>
LIB_VERS:<library version>
SM_ID:<id>
CLIENT_ID:<id>
DEV_TYPE:BUZZI
PROFILE:<text>
```

The app keeps only peers whose device type is `BUZZI`. The TCP port is not fixed in the app; it should be learned from discovery (**inferred**).

## Packets

Each TCP message has a 12-byte header, then the data. Numbers are big-endian.

| Bytes | Meaning |
|---|---|
| 0 | `0xFF` |
| 1 | `0x01`, probably the version |
| 2 | `0` for data; `1` is used for one message with no data, probably a keepalive |
| 3 | `0` in the messages we saw |
| 4-5 | Checksum of the data, internet style (16-bit one's complement). Check its byte order against a real capture |
| 6-9 | Length of the data |
| 10-11 | Not worked out, probably reserved |

The data is a list of fields: **2-byte type, 4-byte length, value**. One outer field of type `0xFFFF` wraps these:

| Type | Field | Value |
|---|---|---|
| 0 | Command type | 2-byte number |
| 1 | Class | 2-byte number |
| 2 | Command | Text, such as `set_power` |
| 3 | Value | Text, usually JSON |
| 4 | Peer ID | Text |
| 5 | Time | Text |
| 6 | User | Text |
| 7 | Nonce | Text, from pairing |
| 8 | Serial | Text, matches replies to requests |
| 9 | Result code | 2-byte number; `200` is success, `connect_wifi` returns `202` |

No encryption was found on this connection.

## Pairing and login

Both use command type 1, class 3, and the same steps:

| Step | Pairing (uses the PIN) | Login (uses the user key) |
|---|---|---|
| App sends | `pair_start` `{"id"}` | `auth_start` `{"id"}` |
| Plug replies | `pair_challenge` `{"id","challenge"}` | `auth_challenge` `{"id","challenge"}` |
| App sends | `pair_response` `{"id","response"}` | `auth_response` `{"id","response"}` |
| Plug replies | `pair_result` | `auth_result` |

With `secret` as the PIN or user key:

```
response = MD5(id + secret + challenge)
result   = MD5(id + challenge + secret)
```

After pairing, `result` is handed back as the new key. After login, it is the nonce sent with later commands. Which commands the plug refuses without a nonce is **unknown**.

## Remote control

- The API's service list gives the MQTT server, port and topics.
- The app signs in to MQTT with a username and password.
- The app's own code never calls the MQTT library's TLS functions, so this looks unencrypted. The default port in the library is 1883.
- Connections start with `conn_req` and `conn_resp` JSON messages, and end with `disconnect`.
- `@SYS/notify/online` is a built-in topic for online status.
