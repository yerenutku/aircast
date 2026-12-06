# AirCast: AirPlay to Chromecast for Mac

**A free macOS menu bar app that turns every Chromecast, Google Home, Nest speaker and Google Cast TV on your
network into an AirPlay speaker.** Pick it from the AirPlay menu on your iPhone, iPad or Mac and play music
from Apple Music, Spotify, YouTube, podcasts or any app that supports AirPlay.

> **Powered by [AirConnect](https://github.com/philippe44/AirConnect) by [philippe44](https://github.com/philippe44).**
> AirConnect does all the hard work: AirPlay to Google Cast bridging, audio streaming and device discovery.
> AirCast is only a small Mac wrapper around AirConnect's `aircast`, adding a menu bar icon and a settings
> window. If AirCast is useful to you, please star and support [AirConnect](https://github.com/philippe44/AirConnect).

## Install

1. Download the latest `AirCast-x.y.z.dmg` from [Releases](https://github.com/yerenutku/aircast/releases/latest).
2. Drag **AirCast** to **Applications** and open it.
3. Click **Allow** when macOS asks for Local Network access.
4. Your Cast devices now show up in the AirPlay menu on your iPhone, iPad and Mac.

Works on macOS 13 Ventura or later, on Apple silicon and Intel Macs. Your Mac and speakers need to be on the
same Wi-Fi network, and the Mac has to stay awake while you stream.

## What it does

- Runs AirConnect in the background, with no Terminal needed.
- Rename your speakers or hide the ones you don't use.
- Restarts the bridge on its own if it stops.
- Starts at login.

Have Sonos or other UPnP/DLNA speakers? AirConnect's `airupnp` covers those; AirCast only handles Google Cast
devices.

## Build from source

```bash
./build.sh
open build/AirCast.app
```

Needs Xcode. Signed releases are made with `./scripts/release.sh`.

## Credits and license

All the AirPlay and Chromecast work is done by [AirConnect](https://github.com/philippe44/AirConnect) by
philippe44, bundled unmodified. Thank you for years of great work on it.

AirCast's own code is [MIT](LICENSE). The bundled AirConnect binary is distributed under GPL-3.0; see
[THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) for its license and source.

Not affiliated with Apple or Google. AirPlay is a trademark of Apple Inc.; Chromecast, Google Home, Google Cast
and Nest are trademarks of Google LLC.
