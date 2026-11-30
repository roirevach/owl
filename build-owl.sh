#!/bin/bash
# Builds Owl.app (ad-hoc signed, no auto-updater) and a release zip in dist/.
# usage: ./build-owl.sh
set -euo pipefail
cd "$(dirname "$0")"

DERIVED=build/owl
rm -rf "$DERIVED" dist/Owl.app
mkdir -p dist

xcodebuild -workspace KeepingYouAwake.xcworkspace -scheme KeepingYouAwake -configuration Release \
  -derivedDataPath "$DERIVED" CODE_SIGN_IDENTITY=- CODE_SIGN_STYLE=Manual DEVELOPMENT_TEAM= \
  build | grep -E "error:|BUILD (SUCCEEDED|FAILED)"

# The Xcode target keeps KeepingYouAwake's name so upstream changes merge cleanly; ship it as Owl.app.
ditto "$DERIVED/Build/Products/Release/KeepingYouAwake.app" dist/Owl.app
/usr/libexec/PlistBuddy -c "Set :CFBundleName Owl" dist/Owl.app/Contents/Info.plist
codesign --force --sign - --preserve-metadata=entitlements,flags dist/Owl.app
codesign --verify --strict dist/Owl.app
VERSION=$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" dist/Owl.app/Contents/Info.plist)
(cd dist && rm -f "Owl-$VERSION.zip" && ditto -c -k --keepParent Owl.app "Owl-$VERSION.zip")
shasum -a 256 "dist/Owl-$VERSION.zip"
