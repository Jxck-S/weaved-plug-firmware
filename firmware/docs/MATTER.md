# Matter

The plug can also work as a Matter **On/Off Plug-in Unit** over Wi-Fi. It is **off by default**, and MQTT, the web page, the API and the button keep working next to it.

**Status:** tested in the emulator with the Matter Server that Home Assistant uses. It also runs on the real plug, paired with Home Assistant. Not tested with Apple Home, Google Home or Alexa.

## Use it

1. Open the plug's web page, go to **Matter** and turn it on. A QR code and an 11-digit number appear.
2. In your app, add a Matter device and scan the code or type the number. Home Assistant needs its Matter integration, with the Matter Server running.
3. To add another app, use the sharing option of the app that already has the plug.

Pairing closes by itself after a while. **Open pairing again** restarts it. **Unpair** removes every app and makes a new code.

## Good to know

- **Same network needed.** Matter finds devices with IPv6 and multicast. The app or server must be in the same network (VLAN) as the plug, and the router or access point must not block multicast. The plug uses only a link-local IPv6 address, so it isn't reachable from the internet over IPv6.
- **Home Assistant refuses it at first** ("uses a test/development certificate"). Turn on `enable_test_net_dcl` in the Matter Server add-on and restart that add-on. It then accepts any test device you pair, not just this one.
- **Not certified.** The plug uses Matter's public test certificate (vendor `0xFFF1`), so apps may warn about it or refuse it. Google and Alexa may need developer setup.
- **It can appear twice in Home Assistant**, once through MQTT and once through Matter. Hide one.
- **"Power-on behavior" does nothing.** Apps may show that setting, but the plug doesn't save it. After a power cut it returns to its last state.
- **No Thread.** The chip only has Wi-Fi.
- **Every plug has its own code**, made on the plug from random numbers and stored in `/etc/plug/matter.conf`. The code is only shown after logging in.

## API

All need a login or a full-access key.

| Call | Does |
|---|---|
| `GET /api/matter` | `enabled`, `running`, number of `controllers`, and `pairing` (`qr`, `code`) while pairing is open |
| `POST /api/matter` | `{"enabled": true}` or `false`. Turning it off keeps the pairings |
| `POST /api/matter/pair` | Opens pairing again, if nothing is paired |
| `POST /api/matter/unpair` | Removes all pairings and makes a new code |

## How it works

`matter/` is a small Rust program built on [rs-matter](https://github.com/project-chip/rs-matter) (Apache-2.0, pinned to one commit). `build-matter.sh` compiles it, and `build.sh` runs that when needed.

- **The relay is the only truth.** The program checks the same relay file as everything else twice a second and reports changes. At start it reads the relay and never sets it.
- **Few flash writes.** Pairings are saved in `/etc/plug/matter/` only when they change. Switching writes nothing there.
- **Size:** 1.25 MB, about 0.39 MB in the image, and about 2 MB of memory while running. If memory runs out, Linux stops it before the Wi-Fi or the switch.
- **It starts last**, after Wi-Fi, MQTT and the web page, and stops during updates.
