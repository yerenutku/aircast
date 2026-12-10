# AirConnectMac menu bar app

A macOS menu bar app (SwiftUI `MenuBarExtra`, macOS 13+) that wraps the precompiled `aircast` binary from
AirConnect 1.12.4, so a Mac can bridge AirPlay to Chromecast / Google Home speakers. This repo has no AirConnect
source; the app only drives the binary through CLI flags, its `config.xml`, and its stdout/stderr.

## Build, run, release

```
./build.sh                  # universal build/AirConnectMac.app, ad-hoc signed with hardened runtime
open build/AirConnectMac.app
./scripts/release.sh        # Developer ID + notarized DMG in build/release/ (--check, --unsigned)
```

- `build.sh` calls `swiftc` per architecture and `lipo`s the results, instead of `swift build`.
  It needs Xcode's toolchain: the Command Line Tools lack the SwiftUI macro plugin (`@State` fails with
  "plugin for module 'SwiftUIMacros' not found"). `Package.swift` exists only so Xcode can open the project.
- aircast comes from the AirConnect GitHub release (or `AIRCONNECT_DIR=`), checked against SHA-256 hashes
  pinned in `build.sh`, cached in `build/airconnect-<version>/`. The arm64 and x86_64 `-static` builds are
  `lipo`ed into `Contents/MacOS/aircast`; the app finds it with `Bundle.main.url(forAuxiliaryExecutable:)`.
- `SEED_CONFIG=` bundles a starting `config.xml` for personal builds. Never in releases: `release.sh` unsets it.
- `scripts/release.local` (git-ignored) holds personal settings such as `NOTARY_PROFILE`.
- Ad-hoc builds change signature on every rebuild, so macOS may ask again for Local Network access or
  Launch at Login approval.

## Layout

- `Sources/AirConnectMacMenuBar/AirCastProcessController.swift`: launches the bridge (`-x <config> -Z -k`) and
  discovery scans (`-i scan.xml -Z -k`, stopped after 20 s), parses `adding renderer (...)` log lines,
  auto-restarts after unexpected exits (gives up after 3 crashes in 2 minutes).
- `ConfigXMLStore.swift`: edits `config.xml` with `XMLDocument`, changing only the touched element.
  Rescans merge new devices in by `<udn>` and never overwrite existing names. Writes `config.xml.bak` first.
- `LoginItemController.swift`: `SMAppService.mainApp`. Failures show an alert; `.requiresApproval` opens
  System Settings → Login Items. Status is re-read whenever the menu opens.
- Icons: `Resources/AppIcon.icns` (`CFBundleIconFile`) and `Resources/MenuBar/MenuBar{Default,Active,Inactive}`
  PNGs (1x/2x/3x), copied flat into `Contents/Resources` by `build.sh` (no asset catalog, since there's no `actool`
  step). Loaded with `Bundle.main.image(forResource:)` as template images: Active = running, Inactive = stopped,
  Default = scanning; errors use the `exclamationmark.triangle` SF Symbol.
- Views: `MenuContentView`, `DevicesView` (rename / enable), `LogViewerView` (diagnostics + log).
- Runtime data: `~/Library/Application Support/AirConnectMac/` (`config.xml`, `.bak`, `scan.xml`).
  1.0.x (named AirCast) used `AirCastMenuBar/`; the app moves that folder over on first launch.
  Logs are kept in memory only (last 2000 lines), shown in the Logs & Diagnostics window.

## Licensing

App code is MIT. The aircast binary declares GPL-3.0-or-later (`aircast -t`), so it ships with
`LICENSES/GPL-3.0.txt` and `THIRD_PARTY_NOTICES.md` pointing at the upstream source tag. Keep it a separate
process; don't link AirConnect code into the app. When bumping AirConnect, update the version, both hashes,
and the tag in the notices.

## Known aircast / macOS behavior

- Use the `-static` builds. The dynamic `aircast-macos-*` builds abort on start ("loading libcrypto in an
  unsafe way", SIGABRT) unless Homebrew OpenSSL is installed.
- aircast reads `config.xml` only at launch, so renames need a bridge restart. Never pass `-I`: it rewrites
  the config on every scan and would wipe custom names.
- aircast has crashed after ~2 days of uptime with a malloc abort (SIGABRT) inside its own main thread.
  That is a bug in the binary; the app works around it with auto-restart.
- Endpoint-security network filters can drop aircast's mDNS packets. Don't try to bypass them; the app only
  shows troubleshooting text when a scan finds nothing.
- Rebuilding `build/AirConnectMac.app` while that copy is running breaks its login item registration
  (BTM: "URL for audit token not found", "Register ... rejected by BTM"). Quit and relaunch after a rebuild.
- In zsh, `log` is a shell builtin; use `/usr/bin/log show ...` for the unified log.
