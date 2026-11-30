#!/usr/bin/env bash
set -euo pipefail
brew install xcodegen ldid
xcodegen generate
xcodebuild \
  -project GDriveManager.xcodeproj \
  -scheme GDriveManager \
  -configuration Release \
  -sdk iphoneos \
  -arch arm64 \
  -derivedDataPath build \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGN_IDENTITY="" \
  build
APP="build/Build/Products/Release-iphoneos/GDriveManager.app"
ldid -SGDriveManager/entitlements.plist "$APP/GDriveManager"
mkdir -p Payload
cp -r "$APP" Payload/
zip -qry GDriveManager-TrollStore-iOS16.ipa Payload
