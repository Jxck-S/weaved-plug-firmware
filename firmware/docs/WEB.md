# Web page and REST API (0.2.0)
- `files/www/index.html`: the whole page in one file. `files/www/api`: the API, a ucode CGI under uhttpd (`plug-web` service, port 80, plain HTTP).
- Login: session cookie. First login is `admin` with the plug's root password; it is separate from SSH afterwards. Scripts: `Authorization: Bearer <key>`, scope `switch` or `full`; only hashes are stored.
- Endpoints: `GET/POST /api/switch`, `GET /api/status`, `GET/POST /api/wifi`, `GET /api/wifi/scan`, `GET/POST /api/mqtt`, `GET/POST/DELETE /api/keys`, `GET/POST /api/account`, `GET /api/logs`, `POST /api/system/{restart,hotspot,reset,keep,update}`.
- On the setup hotspot, the Wi-Fi endpoints need no login (the hotspot password is the login). Everything else does.
- Network changes are tried first: `/etc/plug/net.trial` + `*.prev`. DHCP must connect and reach the router; a static IP must also be opened by someone logged in within 3 minutes. Otherwise `plug-net` restores the old settings.
- Updates: `plug-update apply <file>` arms `bootstate=3` BEFORE writing and never disarms once sysupgrade may have taken over. Rollback goes to slot A, the old Weaved firmware.
- Tests: `t20` API, `t21` static IP, `t22` dead router, `t23`/`t26`/`t27` update, `t24` hotspot setup, `t25` wrong password, `t28` + `ui_test.mjs` real browser.
