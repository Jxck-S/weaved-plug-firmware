# Tests

`./run-tests.sh` runs everything your setup allows, and `./run-tests.sh t1 ui` runs only those named. Logs go to `out/tests/`.

| Setting | Meaning |
|---|---|
| `BACKUP=/path` | Your plug's flash backup. Needed for the bootloader, installer and update tests |
| `JOBS=3` | How many run at once. Lower it if tests fail on a slow computer |
| `CHROME=/path` | Browser for the `ui` test |

| Test | What it proves |
|---|---|
| `t1` | First start: hotspot, a phone joining it, DHCP and DNS, then joining the Wi-Fi typed in |
| `t2`, `t9`, `t29` | Recovery when Wi-Fi programs or the network manager are killed |
| `t3`, `t14`, `t32` | MQTT: control, discovery, broker restarts and outages, failed messages |
| `t4` | An unconfirmed trial restarts by itself |
| `t5` | `plug-confirm` writes the boot settings in the bootloader's format, and admits when it can't |
| `t6`, `t7`, `t10` | Router outage, changed router password and wrong typed password: hotspot opens, then recovery |
| `t8` | A button request opens the hotspot, then the plug returns to Wi-Fi |
| `t11` | Everything running in 32 MB |
| `t12` | The original settings survive being moved out of slot B |
| `t13` | An ordinary `sysupgrade` is refused, because it has no rollback |
| `image` | The finished image's structure and contents |
| `t20` | The whole REST API, including logins, keys and bad input |
| `t21`, `t22`, `t24`, `t25` | Static IP trial, dead router, hotspot setup, wrong password |
| `t23`, `t26`, `t27` | Updates: damaged files, upload with little memory, an installer that never starts |
| `ui` | The page in a real browser, 320 to 1280 pixels wide. Runs last and alone (`t28` is the emulated plug it uses) |
| `matter-pair` | Home Assistant's Matter Server pairs with the plug over IPv6. Matter, MQTT, web API and button all agree. Recovery after a crash and a Wi-Fi restart |
| `matter-share` | Plug restart, turning Matter off and on, a second controller, removing both, pairing again, unpairing |
| `matter-lowmem`, `matter-slow` | The same with the real plug's memory, and slowed down to about its speed |
| `matter-secure` | Wrong codes and the public demo code are refused, and every Matter call needs a login |
| `loader` | The kernel unpacks correctly in 32 MB, byte for byte |
| `boot-rules` | The plug's own bootloader code: trial, rollback, confirm |
| `boot-junk`, `boot-empty`, `boot-damaged`, `boot-real` | The same code given bad and good images |
| `i-install`, `i-rehearse`, `i-lowmem` | The installer on virtual flash holding your real backup |
| `i-cut1` to `i-cut6` | Power cut at six points: always still boots the original |
| Other `i-` tests | Damaged, cut-off or wrong images, and unexpected plug states: refused |

## Checking a real plug

`python3 tools/plug-check.py http://PLUG_IP <password file>` checks the page, login, API, MQTT and Wi-Fi scan without changing the relay.

Still to be proven on real hardware: Matter, the physical button, a phone joining the hotspot, a static IP, turning back on after a power cut, and the watchdog after a real freeze.
