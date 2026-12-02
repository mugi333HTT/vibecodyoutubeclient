#!/usr/bin/env bash
#
# Builds YouTubeLite for iOS and packages an *unsigned* .ipa.
#
# Requirements: macOS with Xcode + XcodeGen (`brew install xcodegen`).
# The iOS SDK is only available on macOS, so this cannot run on Windows/Linux.
#
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

PROJECT_NAME="YouTubeLite"
SCHEME="YouTubeLite"
BUILD_DIR="$ROOT/build"
DIST_DIR="$ROOT/dist"
APP_NAME="YouTubeLite"

if ! command -v xcodegen >/dev/null 2>&1; then
  echo "error: xcodegen not found. Install it with: brew install xcodegen" >&2
  exit 1
fi

if ! command -v xcodebuild >/dev/null 2>&1; then
  echo "error: xcodebuild not found. This script must run on macOS with Xcode installed." >&2
  exit 1
fi

echo "==> Xcode: $(xcodebuild -version | tr '\n' ' ')"
echo "==> Generating Xcode project"
xcodegen generate --spec project.yml

echo "==> Building $SCHEME (Release, unsigned)"
xcodebuild \
  -project "$ROOT/$PROJECT_NAME.xcodeproj" \
  -scheme "$SCHEME" \
  -configuration Release \
  -sdk iphoneos \
  -destination "generic/platform=iOS" \
  -derivedDataPath "$BUILD_DIR" \
  -quiet \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGN_IDENTITY="" \
  build

APP_PATH="$BUILD_DIR/Build/Products/Release-iphoneos/$APP_NAME.app"
if [ ! -d "$APP_PATH" ]; then
  echo "error: built app not found at $APP_PATH" >&2
  exit 1
fi

# Ad-hoc signature (valid on-device for TrollStore; Sideloadly/AltStore replace
# it with a real one anyway). An unsigned Mach-O would not launch at all.
echo "==> Ad-hoc signing"
if command -v codesign >/dev/null 2>&1; then
  codesign --force --sign - "$APP_PATH" || echo "warning: ad-hoc signing failed; Sideloadly will re-sign the app"
fi

echo "==> Packaging IPA"
rm -rf "$DIST_DIR"
mkdir -p "$DIST_DIR/Payload"
cp -R "$APP_PATH" "$DIST_DIR/Payload/"
xattr -cr "$DIST_DIR/Payload" 2>/dev/null || true

(
  cd "$DIST_DIR"
  zip -qry "$APP_NAME.ipa" Payload
)
rm -rf "$DIST_DIR/Payload"

IPA_PATH="$DIST_DIR/$APP_NAME.ipa"
echo "==> Done: $IPA_PATH"
ls -lh "$IPA_PATH"
echo
echo "Install it with Sideloadly / AltStore (Windows or macOS) or with TrollStore on a jailbroken device."
