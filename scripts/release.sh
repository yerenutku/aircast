#!/usr/bin/env bash
# Builds a signed, notarized and stapled build/release/AirConnectMac-X.Y.Z.dmg for a GitHub release.
#
#   ./scripts/release.sh            full release: Developer ID signing, notarization, stapling
#   ./scripts/release.sh --check    only report whether this Mac is ready to release
#   ./scripts/release.sh --unsigned ad-hoc signed DMG, to test the packaging without the certificate
#
# Needs, once:
#   1. A "Developer ID Application" certificate in the login keychain
#      (Xcode → Settings → Accounts → the team → Manage Certificates → + → Developer ID Application).
#   2. Notarization credentials in a keychain profile (any profile for the same team works):
#      xcrun notarytool store-credentials aircast --apple-id <Apple ID> --team-id <TEAM_ID>
#
# Settings: TEAM_ID (default: the team of the first Developer ID Application certificate) and
# NOTARY_PROFILE (default: aircast). Put personal overrides in scripts/release.local (not committed).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
[ -f "$ROOT/scripts/release.local" ] && source "$ROOT/scripts/release.local"

NOTARY_PROFILE="${NOTARY_PROFILE:-aircast}"
APP="$ROOT/build/AirConnectMac.app"
VERSION="$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' "$ROOT/Resources/Info.plist")"
OUT="$ROOT/build/release"
DMG="$OUT/AirConnectMac-$VERSION.dmg"
MODE="${1:-release}"

identity_line() {
  security find-identity -v -p codesigning 2>/dev/null | grep "Developer ID Application" |
    { if [ -n "${TEAM_ID:-}" ]; then grep "($TEAM_ID)"; else cat; fi; } | head -1
}
identity() { identity_line | sed -E 's/^ *[0-9]+\) ([0-9A-F]+) .*/\1/'; }
team() { identity_line | sed -E 's/.*\(([A-Z0-9]+)\)"$/\1/'; }
has_profile() { xcrun notarytool history --keychain-profile "$NOTARY_PROFILE" >/dev/null 2>&1; }

check() {
  local ok=0
  if [ -n "$(identity)" ]; then echo "✔ Developer ID Application certificate (team $(team))"
  else echo "✘ No Developer ID Application certificate${TEAM_ID:+ for team $TEAM_ID} in the keychain"; ok=1; fi
  if has_profile; then echo "✔ Notarization profile \"$NOTARY_PROFILE\""
  else echo "✘ No notarization profile \"$NOTARY_PROFILE\" (xcrun notarytool store-credentials $NOTARY_PROFILE --apple-id <Apple ID> --team-id <TEAM_ID>)"; ok=1; fi
  if git -C "$ROOT" rev-parse --git-dir >/dev/null 2>&1; then
    if [ -n "$(git -C "$ROOT" status --porcelain)" ]; then echo "! Uncommitted changes: the release won't match a tag"; fi
    if ! git -C "$ROOT" rev-parse -q --verify "refs/tags/v$VERSION" >/dev/null; then echo "! No tag v$VERSION yet"; fi
  fi
  return $ok
}

make_dmg() {
  echo "▸ Making the disk image"
  local stage="$OUT/dmg"
  rm -rf "$stage" "$DMG"
  mkdir -p "$stage"
  ditto "$APP" "$stage/AirConnectMac.app"
  ln -s /Applications "$stage/Applications"
  hdiutil create -quiet -volname "AirConnectMac $VERSION" -srcfolder "$stage" -fs HFS+ -format UDZO -ov "$DMG"
  rm -rf "$stage"
}

notarize() {
  echo "▸ Notarizing $(basename "$1") (usually minutes; the first ones for a new certificate can take longer)"
  local log id status=""
  log="$(xcrun notarytool submit "$1" --keychain-profile "$NOTARY_PROFILE" --no-wait 2>&1)" || { echo "$log"; exit 1; }
  id="$(echo "$log" | grep -m1 -E '^ *id:' | awk '{print $2}')"
  [ -n "$id" ] || { echo "$log"; exit 1; }
  echo "  submission $id"
  # Poll once a minute instead of holding one long connection, so a Mac that sleeps or drops
  # off the network just carries on when it is back.
  for _ in $(seq 1 240); do
    status="$(xcrun notarytool info "$id" --keychain-profile "$NOTARY_PROFILE" 2>/dev/null | awk '/status:/{print $2}')"
    case "$status" in
      Accepted) echo "  accepted"; return 0 ;;
      Invalid | Rejected) break ;;
    esac
    sleep 60
  done
  xcrun notarytool log "$id" --keychain-profile "$NOTARY_PROFILE" || true
  echo "✘ Notarization not accepted (status: ${status:-unknown}). Check later: xcrun notarytool info $id --keychain-profile $NOTARY_PROFILE"
  exit 1
}

# A release must never carry someone's personal device list.
unset SEED_CONFIG

case "$MODE" in
  --check)
    check
    exit $?
    ;;
  --unsigned)
    "$ROOT/build.sh"
    mkdir -p "$OUT"
    make_dmg
    echo "✔ $DMG (ad-hoc signed: for testing only, Gatekeeper will block it on other Macs)"
    exit 0
    ;;
  release) ;;
  *)
    echo "Usage: $0 [--check | --unsigned]"
    exit 2
    ;;
esac

if ! check; then
  echo
  echo "Not ready to release: finish the one-time steps at the top of this script."
  exit 1
fi
ID="$(identity)"

"$ROOT/build.sh"
mkdir -p "$OUT"

echo "▸ Signing with Developer ID (hardened runtime)"
# Inside-out: the aircast helper, then the app. No entitlements: the app isn't sandboxed and
# aircast is statically linked, so the hardened runtime needs no exceptions.
codesign --force --options runtime --timestamp --sign "$ID" "$APP/Contents/MacOS/aircast"
codesign --force --options runtime --timestamp --sign "$ID" "$APP"
codesign --verify --strict --deep --verbose=2 "$APP"

# Notarize the app itself first and staple it, so a copy dragged out of the DMG also opens offline.
ZIP="$OUT/AirConnectMac-$VERSION.zip"
ditto -c -k --keepParent "$APP" "$ZIP"
notarize "$ZIP"
xcrun stapler staple -q "$APP"
rm -f "$ZIP"

make_dmg
codesign --force --timestamp --sign "$ID" "$DMG"
notarize "$DMG"
xcrun stapler staple -q "$DMG"

echo "▸ Checking with Gatekeeper"
spctl --assess --type execute --verbose "$APP"
spctl --assess --type open --context context:primary-signature --verbose "$DMG"
(cd "$OUT" && shasum -a 256 "$(basename "$DMG")" | tee "$(basename "$DMG").sha256")
echo "✔ $DMG"
echo
echo "Publish it with:"
echo "  git tag v$VERSION && git push origin v$VERSION"
echo "  gh release create v$VERSION \"$DMG\" \"$DMG.sha256\" --title \"AirConnectMac $VERSION\" --notes-file RELEASE_NOTES.md"
