# AirCast

A small macOS menu bar app that lets your iPhone, iPad or Mac play AirPlay audio on Chromecast and Google Home
speakers. Your Cast devices show up as AirPlay speakers while the app runs.

It's a front end for `aircast` from [AirConnect](https://github.com/philippe44/AirConnect) by philippe44, which
does the actual bridging. The app runs that binary for you and keeps it running.

## Features

- Start, stop and restart the bridge from the menu bar, with its status in the menu bar icon.
- **Devices** window: scan for Cast devices, rename them (the names your iPhone shows in the AirPlay menu) and
  turn them on or off. A rescan adds new devices and keeps your names.
- Restarts the bridge on its own if it crashes, and stops retrying after 3 crashes in 2 minutes.
- **Logs & Diagnostics** window with the bridge's live log.
- Launch at login and start the bridge when the app opens.
- Universal: Apple silicon and Intel, macOS 13 Ventura or later.

## Install

1. Download `AirCast-x.y.z.dmg` from [Releases](../../releases) and drag AirCast to Applications.
2. Open it. Allow **Local Network** access when macOS asks; without it no devices are found.
3. Choose **Devices… → Rescan**, then pick a speaker from AirPlay on your iPhone.

The Mac and the speakers must be on the same network. VPNs, firewalls and endpoint-security software can block
device discovery (mDNS, UDP 5353).

Settings live in `~/Library/Application Support/AirCastMenuBar/config.xml` (aircast's own format; the app
writes `config.xml.bak` before each change).

## Build from source

Needs Xcode (for the Swift toolchain with the SwiftUI macros).

```bash
./build.sh
open build/AirCast.app
```

`build.sh` downloads the AirConnect release once, checks the aircast binaries against pinned SHA-256 hashes and
builds a universal, ad-hoc signed `build/AirCast.app`. To use an AirConnect release you already unpacked:
`AIRCONNECT_DIR=/path/to/it ./build.sh`.

`Package.swift` is there so Xcode can open the project. `build.sh` calls `swiftc` directly.

## Releasing

Needs a Developer ID Application certificate and a `notarytool` keychain profile (see the top of
[scripts/release.sh](scripts/release.sh)).

```bash
./scripts/release.sh --check
./scripts/release.sh
```

That builds, signs, notarizes and staples `build/release/AirCast-x.y.z.dmg`, then prints the `git tag` and
`gh release create` commands to publish it. Bump `CFBundleShortVersionString` and `CFBundleVersion` in
[Resources/Info.plist](Resources/Info.plist) first.

## License

AirCast is MIT licensed ([LICENSE](LICENSE)). The bundled `aircast` binary is distributed under the GPL-3.0
terms it declares, with its source at AirConnect's `1.12.4` tag. See
[THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

Not affiliated with Apple, Google or the AirConnect project. AirPlay is a trademark of Apple Inc.; Chromecast
and Google Home are trademarks of Google LLC.
