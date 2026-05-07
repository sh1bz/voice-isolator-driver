#!/usr/bin/env bash
# Builds VoiceIsolatorMic.pkg from the signed+notarized .driver bundle.
# Requires:
#   $SIGN_ID_INSTALLER = "Developer ID Installer: <name> (<TEAM_ID>)"
#   build/VoiceIsolatorMic.driver already built, signed, notarized, stapled
#   (run ./build.sh and notarize first).
set -euo pipefail

cd "$(dirname "$0")/.."

: "${SIGN_ID_INSTALLER:?SIGN_ID_INSTALLER env var required}"

DRIVER="build/VoiceIsolatorMic.driver"
[ -d "$DRIVER" ] || { echo "ERROR: $DRIVER not found — run ./build.sh first"; exit 1; }

# Stage the driver under the destination path the pkg will install to.
STAGING="build/pkg-root"
rm -rf "$STAGING"
mkdir -p "$STAGING/Library/Audio/Plug-Ins/HAL"
cp -R "$DRIVER" "$STAGING/Library/Audio/Plug-Ins/HAL/"

chmod 755 Installer/scripts/preinstall Installer/scripts/postinstall

# Component pkg
COMPONENT="build/VoiceIsolatorMicComponent.pkg"
pkgbuild \
  --root "$STAGING" \
  --identifier "com.sh1bz.voiceisolator.driver" \
  --version "0.1.0" \
  --scripts "Installer/scripts" \
  --install-location "/" \
  "$COMPONENT"

# Distribution pkg (signed)
DIST="build/VoiceIsolatorMic.pkg"
productbuild \
  --distribution "Installer/distribution.xml" \
  --package-path "build" \
  --sign "$SIGN_ID_INSTALLER" \
  --timestamp \
  "$DIST"

# Verify
pkgutil --check-signature "$DIST"
spctl -a -vv --type install "$DIST" 2>&1 || true

echo "✅ Built: $DIST"
exit 0
