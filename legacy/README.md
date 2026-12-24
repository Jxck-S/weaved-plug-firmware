# Weaved's original source code

`plug_openwrt/` is an unmodified copy of `github.com/weaved/plug_openwrt` at commit `29e2b9854f935c70c834fae2f69a16e5043cdb75`: OpenWrt 14.07 plus Weaved's changes for the plug.

The original repo now returns 404. This copy came from [Software Heritage](https://archive.softwareheritage.org/swh:1:dir:9766789edc5bff3d5a192e98ae2dab47a72baff7). It holds the files at that commit, not the repo's 65-commit history.

**Check it yourself.** This must print `9766789edc5bff3d5a192e98ae2dab47a72baff7`, the fingerprint of the original folder:

```sh
git rev-parse HEAD:legacy/plug_openwrt
```

## Where to look

| Path in `plug_openwrt/` | What it is |
|---|---|
| `target/linux/ramips/dts/WEAVEDSMARTPLUG.dts` | Board description: pins and flash layout |
| `package/base-files/files/lib/functions/weavediot*.sh` | Relay, LED and button functions |
| `package/base-files/files/etc/init.d/weaved*` | Weaved's services |
| `package/network/services/uhttpd/files/www/` | Original web page and scripts |
| `bin/ramips/` | Weaved's prebuilt firmware images |
| `.config` | Weaved's build settings |

## Before you use it

- **It is insecure by today's standards.** It is from 2015, has a known default root password (`password`) and web scripts with no login. Keep it for reference and recovery.
- **Not all of it is open source.** OpenWrt and most files are GPL-2.0 or similar. Two programs, `connectd` and `discovery` in `package/base-files/files/usr/bin/`, came without source and say "All Rights Reserved". They, and the prebuilt images containing them, are here only because Weaved published them in the same repo.
- Links under `package/feeds/` point to OpenWrt feeds that are downloaded during a build, so they look broken here.
