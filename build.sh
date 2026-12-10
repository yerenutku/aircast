#!/bin/bash
# Builds build/AirConnectMac.app: a universal (arm64 + x86_64) menu bar app with a universal aircast binary
# inside, ad-hoc signed with the hardened runtime for local use. scripts/release.sh re-signs it for release.
#
#   ./build.sh
#   AIRCONNECT_DIR=/path/to/AirConnect-1.12.4 ./build.sh   use an unpacked AirConnect release instead of downloading
#   SEED_CONFIG=/path/to/config.xml ./build.sh             bundle a starting config.xml (personal builds only)
set -euo pipefail
cd "$(dirname "$0")"

AIRCONNECT_VERSION="1.12.4"
AIRCONNECT_URL="https://github.com/philippe44/AirConnect/releases/download/$AIRCONNECT_VERSION/AirConnect-$AIRCONNECT_VERSION.zip"
# SHA-256 of the aircast binaries in that release. Update both when bumping AIRCONNECT_VERSION.
SHA256_arm64="19b29cc8119c8fb9e26c0a25bb56871c98d800d5a452749a6e3957ec81511333"
SHA256_x86_64="8ffed04dcfa680a7e01a7232f309d91166c752c6b6c00522e11b3f788d37fff7"

APP="build/AirConnectMac.app"
CACHE="build/airconnect-$AIRCONNECT_VERSION"
# Use the static builds: the dynamic aircast-macos-* builds abort on start unless Homebrew OpenSSL is installed.
ARCHS=(arm64 x86_64)

expected_sha() { eval "echo \$SHA256_$1"; }

fetch_aircast() {
    mkdir -p "$CACHE"
    local arch name missing=()
    for arch in "${ARCHS[@]}"; do
        name="aircast-macos-$arch-static"
        [ -f "$CACHE/$name" ] && continue
        if [ -n "${AIRCONNECT_DIR:-}" ]; then
            cp "$AIRCONNECT_DIR/$name" "$CACHE/$name"
        else
            missing+=("*$name")
        fi
    done
    if [ ${#missing[@]} -gt 0 ]; then
        echo "▸ Downloading AirConnect $AIRCONNECT_VERSION"
        curl -fL --retry 3 -o "$CACHE/AirConnect.zip" "$AIRCONNECT_URL"
        unzip -j -o -q "$CACHE/AirConnect.zip" "${missing[@]}" -d "$CACHE"
        rm -f "$CACHE/AirConnect.zip"
    fi
    for arch in "${ARCHS[@]}"; do
        name="aircast-macos-$arch-static"
        local actual
        actual="$(shasum -a 256 "$CACHE/$name" | awk '{print $1}')"
        if [ "$actual" != "$(expected_sha "$arch")" ]; then
            rm -f "$CACHE/$name"
            echo "error: $name doesn't match the AirConnect $AIRCONNECT_VERSION release (sha256 $actual)" >&2
            exit 1
        fi
    done
}

# Prefer Xcode's toolchain (the Command Line Tools lack the SwiftUI macro plugin); fall back to the CLT
# when Xcode can't run, e.g. its license hasn't been accepted.
if [ -z "${DEVELOPER_DIR:-}" ] && ! xcrun swiftc --version >/dev/null 2>&1 \
    && [ -d /Library/Developer/CommandLineTools ]; then
    export DEVELOPER_DIR=/Library/Developer/CommandLineTools
fi
SDK="$(xcrun --sdk macosx --show-sdk-path)"

fetch_aircast

rm -rf "$APP" build/obj
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" build/obj

echo "▸ Compiling"
for arch in "${ARCHS[@]}"; do
    xcrun swiftc -O -parse-as-library -swift-version 5 \
        -target "$arch-apple-macos13.0" -sdk "$SDK" \
        Sources/AirConnectMacMenuBar/*.swift \
        -o "build/obj/AirConnectMacMenuBar-$arch"
done
lipo -create build/obj/AirConnectMacMenuBar-* -output "$APP/Contents/MacOS/AirConnectMacMenuBar"
# Helper executables belong in Contents/MacOS, where codesign and notarization treat them as code.
lipo -create "$CACHE"/aircast-macos-*-static -output "$APP/Contents/MacOS/aircast"
chmod +x "$APP/Contents/MacOS/aircast"
rm -rf build/obj

cp Resources/Info.plist "$APP/Contents/Info.plist"
cp LICENSE THIRD_PARTY_NOTICES.md LICENSES/GPL-3.0.txt "$APP/Contents/Resources/"
cp Resources/AppIcon.icns Resources/MenuBar/*.png "$APP/Contents/Resources/"
if [ -n "${SEED_CONFIG:-}" ]; then
    cp "$SEED_CONFIG" "$APP/Contents/Resources/seed-config.xml"
    echo "! Bundled $SEED_CONFIG as the starting config: don't distribute this build"
fi

# cp keeps extended attributes, so strip any download quarantine flag.
xattr -cr "$APP"

# Sign inside-out: the helper first, then the app. Hardened runtime even for ad-hoc builds, so local
# testing runs under the same rules as the notarized release.
codesign --force --options runtime --sign - "$APP/Contents/MacOS/aircast"
codesign --force --options runtime --sign - "$APP"

echo "✔ Built $APP ($(lipo -archs "$APP/Contents/MacOS/AirConnectMacMenuBar"))"
