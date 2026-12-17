#!/bin/bash
set -euo pipefail
version=$(plutil -extract CFBundleShortVersionString raw Info.plist)
app=build/release/QuickSpaces.app
archive=build/QuickSpaces-$version.zip
disk=build/QuickSpaces-$version.dmg
: "${SIGN_IDENTITY:?Set SIGN_IDENTITY to a signing identity or - for a local test}"
make -B APP="$app" ARCHS="-arch arm64 -arch x86_64" SIGN_IDENTITY="$SIGN_IDENTITY"
for arch in arm64 x86_64; do
    lipo -archs "$app/Contents/MacOS/QuickSpaces" | grep -w "$arch"
done
codesign --verify --strict "$app"
ditto -c -k --keepParent "$app" "$archive"

if [[ "$SIGN_IDENTITY" != "-" ]]; then
    codesign -dv "$app" 2>&1 | grep '^Authority=Developer ID Application:'
    xcrun notarytool submit "$archive" --keychain-profile QuickSpaces --wait
    xcrun stapler staple "$app"
    spctl --assess --type execute "$app"
    rm "$archive"
    ditto -c -k --keepParent "$app" "$archive"
fi

stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
ditto "$app" "$stage/QuickSpaces.app"
ln -s /Applications "$stage/Applications"
hdiutil create -ov -format UDZO -volname QuickSpaces -srcfolder "$stage" "$disk"
if [[ "$SIGN_IDENTITY" != "-" ]]; then
    codesign --timestamp --sign "$SIGN_IDENTITY" "$disk"
    xcrun notarytool submit "$disk" --keychain-profile QuickSpaces --wait
    xcrun stapler staple "$disk"
fi
hdiutil verify "$disk"
