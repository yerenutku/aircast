# AirConnectMac: AirPlay to Chromecast for Mac

**A free macOS menu bar app that turns every Chromecast, Google Home, Nest speaker and Google Cast TV on your
network into an AirPlay speaker.** Pick it from the AirPlay menu on your iPhone, iPad or Mac and play music
from Apple Music, Spotify, YouTube, podcasts or any app that supports AirPlay.

> **Powered by [AirConnect](https://github.com/philippe44/AirConnect) by [philippe44](https://github.com/philippe44).**
> AirConnect does all the hard work: AirPlay to Google Cast bridging, audio streaming and device discovery.
> AirConnectMac is only a small Mac wrapper around AirConnect's `aircast`, adding a menu bar icon and a settings
> window. If AirConnectMac is useful to you, please star and support [AirConnect](https://github.com/philippe44/AirConnect).

## Install

1. Download the latest `AirConnectMac-x.y.z.dmg` from [Releases](https://github.com/yerenutku/AirConnectMac/releases/latest).
2. Drag **AirConnectMac** to **Applications** and open it.
3. Click **Allow** when macOS asks for Local Network access.
4. Your Cast devices now show up in the AirPlay menu on your iPhone, iPad and Mac.

Works on macOS 13 Ventura or later, on Apple silicon and Intel Macs. Your Mac and speakers need to be on the
same Wi-Fi network, and the Mac has to stay awake while you stream.

## Features

- **Every Cast device becomes an AirPlay speaker:** Chromecast, Chromecast Audio, Google Home, Nest speakers
  and Google Cast TVs.
- **Speaker groups too:** your Google Home speaker groups show up as one AirPlay speaker, so a whole-house
  group plays in sync.
- **Rename devices:** choose the name your iPhone shows in the AirPlay menu.
- **Turn devices on or off:** hide the ones you never use.
- **Rescan:** finds new speakers and keeps the names you've set.
- **Runs in the menu bar:** start, stop and restart the bridge, with no Terminal needed.
- **Restarts the bridge on its own** if it stops.
- **Launch at login.**
- **Logs & Diagnostics window** for when something doesn't show up.
- **Universal app:** Apple silicon and Intel, signed and notarized by Apple.

<p>
  <img src="docs/menu.png" alt="AirConnectMac menu bar menu: bridge status, Stop Bridge, Rescan Devices, Devices, Logs and Diagnostics, Launch at Login" width="320">
  <img src="docs/devices.png" alt="AirConnectMac Devices window listing Chromecast and Google Home speakers and a speaker group, each with a name and on/off checkbox" width="480">
</p>

Have Sonos or other UPnP/DLNA speakers? AirConnect's `airupnp` covers those; AirConnectMac only handles Google Cast
devices.

## Build from source

```bash
./build.sh
open build/AirConnectMac.app
```

Needs Xcode. Signed releases are made with `./scripts/release.sh`.

## Credits and license

All the AirPlay and Chromecast work is done by [AirConnect](https://github.com/philippe44/AirConnect) by
philippe44, bundled unmodified. Thank you for years of great work on it.

AirConnectMac's own code is [MIT](LICENSE). The bundled AirConnect binary is distributed under GPL-3.0; see
[THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) for its license and source.

AirConnectMac is an unofficial companion app, not affiliated with the AirConnect project, Apple or Google.
AirPlay is a trademark of Apple Inc.; Chromecast, Google Home, Google Cast and Nest are trademarks of Google LLC.
