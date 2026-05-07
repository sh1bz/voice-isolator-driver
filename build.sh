#!/usr/bin/env bash
# Builds VoiceIsolatorMic.driver as a 2-channel HAL plug-in,
# universal arm64 + x86_64.
#
# When SIGN_ID is set, the bundle is also signed with hardened runtime
# and a secure timestamp (Task 8). Otherwise it builds unsigned (local dev).
set -euo pipefail

PROJECT="BlackHole.xcodeproj"
SCHEME="BlackHole"
CONFIG="Release"
BUILD_DIR="$(pwd)/build"
DERIVED="$BUILD_DIR/DerivedData"
DRIVER_OUT="$BUILD_DIR/VoiceIsolatorMic.driver"

rm -rf "$BUILD_DIR"
mkdir -p "$DERIVED"

# Always build unsigned. We sign the bundle post-hoc with codesign(1)
# below if SIGN_ID is set. This sidesteps Xcode's automatic-provisioning
# conflict that fires when CODE_SIGN_IDENTITY is overridden on the command line.
xcodebuild \
  -project "$PROJECT" \
  -scheme "$SCHEME" \
  -configuration "$CONFIG" \
  -derivedDataPath "$DERIVED" \
  ARCHS="arm64 x86_64" \
  ONLY_ACTIVE_ARCH=NO \
  MACOSX_DEPLOYMENT_TARGET=13.0 \
  GCC_PREPROCESSOR_DEFINITIONS='$GCC_PREPROCESSOR_DEFINITIONS kNumber_Of_Channels=2' \
  CODE_SIGN_IDENTITY="" \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGNING_ALLOWED=NO \
  clean build

# Xcode emits the bundle as BlackHole.driver (because TARGET_NAME is BlackHole).
# We rename it to VoiceIsolatorMic.driver here. The Info.plist inside already
# has CFBundleIdentifier=com.sh1bz.voiceisolator.driver and CFBundleName=VoiceIsolatorMic.
BUILT="$(find "$DERIVED/Build/Products/$CONFIG" -name 'BlackHole.driver' -type d | head -1)"
if [ -z "$BUILT" ]; then
  echo "ERROR: BlackHole.driver not found under $DERIVED/Build/Products" >&2
  exit 1
fi
cp -R "$BUILT" "$DRIVER_OUT"

if [ -n "${SIGN_ID:-}" ]; then
  echo ">>> Signing $DRIVER_OUT"
  codesign --force --sign "$SIGN_ID" \
    --options runtime \
    --timestamp \
    "$DRIVER_OUT"
  codesign --verify --verbose=2 "$DRIVER_OUT"
  spctl -a -vv --type install "$DRIVER_OUT" 2>&1 || true
fi

echo "✅ Built: $DRIVER_OUT"
