# Blackloud BUZZI app: how the original plug talks

Notes from decompiling the official Android app, to find out whether shop-bought BUZZI plugs can run this firmware.

**Short answer:** plausible, not proven. The app never handles a firmware file. It tells the plug which version to install and the plug fetches it by itself.

| File | What is in it |
|---|---|
| [cloud-endpoints.md](cloud-endpoints.md) | Every server and HTTP endpoint in the app |
| [local-protocol.md](local-protocol.md) | Setup hotspot, discovery, packets, pairing, MQTT |
| [device-commands.md](device-commands.md) | Every command the app can send to a plug |
| [firmware-options.md](firmware-options.md) | Ways to get our firmware on, and the test plan |

## How sure we are

- **Seen:** read directly in the decompiled code.
- **Inferred:** a reasonable conclusion from the code, not tested.
- **Unknown:** needs a real BUZZI or its firmware.

Unless marked otherwise, these notes are **seen**. They describe the *app*. No shop-bought BUZZI has been tested, and no Blackloud server was contacted beyond DNS and WHOIS lookups.

## The app

| | |
|---|---|
| Name | BUZZI - Smart Switch 3.0.0, files dated 2 May 2017 |
| Source | APKPure copy, 34,325,772 bytes |
| SHA-256 | `ae66044abeb4cb52344c587d1ee115acd0f3d7f7f16c0288cb3f13861c2e152c` |
| Signed by | A self-signed "Blackloud, Irvine, CA" certificate. We have no second copy to compare it with |
| App code | `com.blackloud.*`, `com.serviceManager`, `com.cloudAgent`, `com.bee`. Not obfuscated |
| Native code | `libbee.so`: discovery, local TCP, MQTT and most cloud calls |

The APK and decompiled code are not in this repo because they belong to Blackloud. The app's API keys and secrets are left out too; they are in `com.blackloud.cloud.Define`.

## Repeat it

```sh
shasum -a 256 buzzi.apk
unzip -q buzzi.apk -d raw
jadx --no-res -d src raw/classes.dex
strings -n 5 raw/lib/arm64-v8a/libbee.so
objdump -d raw/lib/arm64-v8a/libbee.so > bee.s
```

Start with `TLVCommand.java` (commands), `CloudAgent.java` (pairing), `CloudAgentCommand.java` (packets) and `OkhttpServiceManager.java` (cloud).
