# voice-isolator-driver

A 2-channel macOS Core Audio HAL virtual audio device, branded as **Voice Isolator Mic**.

## What this is

Downstream fork of [BlackHole](https://github.com/ExistentialAudio/BlackHole) by Existential Audio, rebranded as the virtual microphone backing the [Voice Isolator](https://github.com/sh1bz/ai-bg-noise-remover) Mac app.

## What changed from upstream BlackHole

- `kDriver_Name`, `kPlugIn_BundleID`, `kManufacturer_Name`, `kPlugIn_Icon` → renamed.
- Inline `CFSTR("BlackHole Box")`, `CFSTR("BlackHole")`, `CFSTR("Existential Audio Inc.")` literals → renamed.
- `BlackHole.plist` `CFBundleName` hardcoded to `VoiceIsolatorMic`.
- `project.pbxproj` `PRODUCT_BUNDLE_IDENTIFIER` → `com.sh1bz.voiceisolator.driver` (3 configs).
- Icon → renamed (placeholder; replace with a designed asset later).
- Channel count → fixed at 2 via build-time preprocessor define.
- `MACOSX_DEPLOYMENT_TARGET` bumped from `10.10` to `13.0` (upstream's was below current Xcode minimum).
- `Installer/create_installer.sh` simplified — single-channel, single-pkg, signs + notarizes.
- `Installer/scripts/postinstall` updated for new bundle name + restarts `coreaudiod`.

**No functional source changes.** The DSP and HAL plug-in logic is identical to upstream BlackHole 2ch.

## License

GPL-3.0 (preserved from upstream). See `LICENSE`.

## Build

Requires:
- macOS 14+ with Xcode 15+ (full Xcode, not just Command Line Tools).
- Apple Developer Program membership.
- **Developer ID Application** + **Developer ID Installer** certs in Keychain.
- A `notarytool` keychain profile named `voice-isolator-notary`.

```bash
export SIGN_ID="Developer ID Application: Your Name (TEAM_ID)"
export SIGN_ID_INSTALLER="Developer ID Installer: Your Name (TEAM_ID)"

./build.sh                        # produces build/VoiceIsolatorMic.driver (signed, hardened runtime)

# Notarize the driver
ditto -c -k --keepParent build/VoiceIsolatorMic.driver build/VoiceIsolatorMic.driver.zip
xcrun notarytool submit build/VoiceIsolatorMic.driver.zip --keychain-profile voice-isolator-notary --wait
xcrun stapler staple build/VoiceIsolatorMic.driver

# Build the pkg
./Installer/create_installer.sh   # produces build/VoiceIsolatorMic.pkg (signed)

# Notarize the pkg
xcrun notarytool submit build/VoiceIsolatorMic.pkg --keychain-profile voice-isolator-notary --wait
xcrun stapler staple build/VoiceIsolatorMic.pkg
```

## Install (end-user)

Download `VoiceIsolatorMic.pkg` from [Releases](https://github.com/sh1bz/voice-isolator-driver/releases), double-click, follow prompts. The `Voice Isolator Mic` device appears immediately in any audio app's input list. No reboot required.

## Smoke test

```bash
swiftc SmokeTester/SmokeTester.swift -o SmokeTester/smoke
./SmokeTester/smoke
```

Expected:
```
OK: found device 'Voice Isolator Mic 2ch' id=<n>
    manufacturer=sh1bz
    inputChannels=2
PASS: device discoverable + metadata correct
```

## Acknowledgments

- [BlackHole](https://github.com/ExistentialAudio/BlackHole) by Existential Audio Inc. — the virtual audio device this repo forks.
