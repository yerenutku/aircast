AirPlay to Chromecast, Google Home and Nest speakers from your Mac's menu bar.

**Powered by [AirConnect](https://github.com/philippe44/AirConnect) 1.12.4 by philippe44**, which does all the
AirPlay to Google Cast bridging. AirConnectMac is a small, unofficial menu bar wrapper around it.

### Changed

- **AirCast is now AirConnectMac.** The app, the repository and the bundle ID (`com.yeulabs.airconnectmac`)
  have new names.
- **Your speakers and names carry over.** On first launch, settings move from the old AirCast folder
  automatically.

### Upgrading from AirCast 1.0.x

1. Quit AirCast and delete it from Applications.
2. Install AirConnectMac and open it.
3. Allow Local Network access again; macOS treats the renamed app as a new app.
4. If you used Launch at Login, turn it on again in the menu. Remove the old AirCast entry from System Settings →
   General → Login Items.

### Install

Download `AirConnectMac-1.1.0.dmg`, drag AirConnectMac to Applications, open it and allow Local Network access.
Universal (Apple silicon and Intel), macOS 13 or later, signed and notarized by Apple.

The bundled AirConnect binary is GPL-3.0; its source is at https://github.com/philippe44/AirConnect/tree/1.12.4.
See THIRD_PARTY_NOTICES.md.
