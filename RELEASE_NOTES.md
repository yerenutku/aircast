AirPlay to Chromecast, Google Home and Nest speakers from your Mac's menu bar.

**Powered by [AirConnect](https://github.com/philippe44/AirConnect) 1.12.4 by philippe44**, which does all the
AirPlay to Google Cast bridging. AirCast is a small menu bar wrapper around it.

### Fixed

- **Launch at Login** no longer fails silently. If macOS rejects it, AirCast now explains why. If macOS needs
  your approval, AirCast opens System Settings → Login Items, and the menu shows a shortcut until you approve.
  The checkmark is re-checked each time you open the menu.

### Install

Download `AirCast-1.0.1.dmg`, drag AirCast to Applications, open it and allow Local Network access. For Launch at
Login, run AirCast from the Applications folder. Universal (Apple silicon and Intel), macOS 13 or later, signed
and notarized by Apple.

The bundled AirConnect binary is GPL-3.0; its source is at https://github.com/philippe44/AirConnect/tree/1.12.4.
See THIRD_PARTY_NOTICES.md.
