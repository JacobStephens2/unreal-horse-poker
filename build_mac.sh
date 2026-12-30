#!/usr/bin/env bash
# Builds the Mac version, signs it and packs it as a disk image in Archive/.
#
#   ./build_mac.sh
#
# UE             Unreal Engine folder (default: the Epic Games Launcher's 5.9)
# SIGN_IDENTITY  signing certificate (default: your Developer ID Application one; "-" for this Mac only)
#
# To let other people open it without a warning, notarize the disk image afterwards:
#   xcrun notarytool submit Archive/HORSE-Poker-Unreal-v$VERSION-mac.dmg --keychain-profile <profile> --wait
#   xcrun stapler staple Archive/HORSE-Poker-Unreal-v$VERSION-mac.dmg
set -euo pipefail
cd "$(dirname "$0")"
UE="${UE:-/Users/Shared/Epic Games/UE_5.9}"
SIGN_IDENTITY="${SIGN_IDENTITY:-Developer ID Application}"
VERSION=2.1

# Start clean: Unreal leaves files from earlier builds inside the app.
rm -rf Archive/Mac Archive/dmg Binaries/Mac/*.app
"$UE/Engine/Build/BatchFiles/RunUAT.command" BuildCookRun -project="$PWD/CardGame.uproject" \
  -platform=Mac -clientconfig=Shipping -build -cook -stage -package -pak -compressed \
  -archive -archivedirectory="$PWD/Archive" -nodebuginfo -unattended -utf8output

APP="Archive/dmg/HORSE Poker.app"
mkdir -p Archive/dmg
mv Archive/Mac/CardGame-Mac-Shipping.app "$APP"
PLIST="$APP/Contents/Info.plist"
plutil -replace CFBundleName -string "HORSE Poker" "$PLIST"
plutil -replace CFBundleDisplayName -string "HORSE Poker" "$PLIST"
plutil -replace CFBundleShortVersionString -string "$VERSION" "$PLIST"
plutil -replace CFBundleVersion -string "$VERSION" "$PLIST"
plutil -replace NSHighResolutionCapable -bool true "$PLIST"  # sharp text on Retina screens

# Apple's timestamp service is sometimes briefly unavailable, so try each file a few times.
sign() {
  local try
  for try in 1 2 3 4 5; do
    if [ "$SIGN_IDENTITY" = "-" ]; then codesign --force --sign - "$@" && return 0
    else codesign --force --timestamp --sign "$SIGN_IDENTITY" "$@" && return 0; fi
    sleep $((try * 5))
  done
  echo "Could not sign: $*" >&2
  return 1
}
find "$APP/Contents" -name "*.dylib" -type f -print0 | while IFS= read -r -d '' lib; do sign --options runtime "$lib"; done
sign --options runtime --entitlements Build/Mac/Resources/Game.entitlements "$APP"
codesign --verify --deep --strict "$APP"

ln -s /Applications Archive/dmg/Applications
DMG="Archive/HORSE-Poker-Unreal-v$VERSION-mac.dmg"
hdiutil create -volname "HORSE Poker" -srcfolder Archive/dmg -format ULFO -ov "$DMG"
sign "$DMG"
echo "Built $DMG"
