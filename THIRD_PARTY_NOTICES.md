# Third-party notices

AirConnectMac's own code (everything in this repository) is under the MIT license in [LICENSE](LICENSE).

## aircast (AirConnect)

The app bundles `aircast`, an unmodified binary from [AirConnect](https://github.com/philippe44/AirConnect)
1.12.4 by philippe44. It's a universal binary made with `lipo` from that release's `aircast-macos-arm64-static`
and `aircast-macos-x86_64-static`. The binary's SHA-256 hashes are pinned in [build.sh](build.sh).
AirConnectMac runs it as a separate program and talks to it only through command-line arguments, its `config.xml`
and its output.

**License of the binary.** AirConnect's source repository says:

> (c) Philippe, philippe_44@outlook.com
>
> This is under MIT license (https://mit-license.org)
>
> This program uses 3rd party software that is licensed by their author under their own conditions.

The compiled binary statically links third-party libraries, including OpenSSL 3.5, libFLAC, and an AAC codec
that carries GPL notices. Its license terms (`aircast -t`) are the **GNU General Public License,
version 3 or later**. The full text is in [LICENSES/GPL-3.0.txt](LICENSES/GPL-3.0.txt) and inside the app at
`AirConnectMac.app/Contents/Resources/GPL-3.0.txt`. The binary comes with NO WARRANTY.

**Source code.** The corresponding source for the bundled binary is AirConnect's tag `1.12.4`, with its
submodules:

- https://github.com/philippe44/AirConnect/tree/1.12.4
- `git clone --recursive --branch 1.12.4 https://github.com/philippe44/AirConnect`

The submodules include libraop, libmdns, libpupnp, libcodecs, libopenssl, libjansson, dmap-parser and nanopb,
each under its own license. If that source ever stops being available there, open an issue in this repository
and a copy will be provided.
