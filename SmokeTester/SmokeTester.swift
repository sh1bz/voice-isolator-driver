import AVFoundation
import CoreAudio
import Foundation

// Smoke test: enumerate Core Audio devices and assert the
// "Voice Isolator Mic" device is present and reports the
// expected channel/manufacturer metadata.

let targetDeviceName = "Voice Isolator Mic 2ch"
let expectedManufacturer = "sh1bz"

func deviceIDs() -> [AudioDeviceID] {
    var size: UInt32 = 0
    var addr = AudioObjectPropertyAddress(
        mSelector: kAudioHardwarePropertyDevices,
        mScope: kAudioObjectPropertyScopeGlobal,
        mElement: kAudioObjectPropertyElementMain)
    AudioObjectGetPropertyDataSize(AudioObjectID(kAudioObjectSystemObject), &addr, 0, nil, &size)
    let count = Int(size) / MemoryLayout<AudioDeviceID>.size
    var ids = [AudioDeviceID](repeating: 0, count: count)
    AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &addr, 0, nil, &size, &ids)
    return ids
}

func stringProperty(_ deviceID: AudioDeviceID, _ selector: AudioObjectPropertySelector) -> String? {
    var addr = AudioObjectPropertyAddress(
        mSelector: selector,
        mScope: kAudioObjectPropertyScopeGlobal,
        mElement: kAudioObjectPropertyElementMain)
    var size = UInt32(MemoryLayout<CFString?>.size)
    var value: CFString = "" as CFString
    let status = AudioObjectGetPropertyData(deviceID, &addr, 0, nil, &size, &value)
    return status == noErr ? (value as String) : nil
}

func inputChannelCount(_ deviceID: AudioDeviceID) -> Int {
    var addr = AudioObjectPropertyAddress(
        mSelector: kAudioDevicePropertyStreamConfiguration,
        mScope: kAudioDevicePropertyScopeInput,
        mElement: kAudioObjectPropertyElementMain)
    var size: UInt32 = 0
    AudioObjectGetPropertyDataSize(deviceID, &addr, 0, nil, &size)
    let bufferList = UnsafeMutablePointer<AudioBufferList>.allocate(capacity: Int(size))
    defer { bufferList.deallocate() }
    let status = AudioObjectGetPropertyData(deviceID, &addr, 0, nil, &size, bufferList)
    guard status == noErr else { return 0 }
    let abl = UnsafeMutableAudioBufferListPointer(bufferList)
    return abl.reduce(0) { $0 + Int($1.mNumberChannels) }
}

var found = false
for id in deviceIDs() {
    guard let name = stringProperty(id, kAudioObjectPropertyName) else { continue }
    if name == targetDeviceName {
        found = true
        let mfr = stringProperty(id, kAudioObjectPropertyManufacturer) ?? "<none>"
        let inCh = inputChannelCount(id)
        print("OK: found device '\(name)' id=\(id)")
        print("    manufacturer=\(mfr)")
        print("    inputChannels=\(inCh)")

        guard mfr == expectedManufacturer else {
            print("FAIL: manufacturer mismatch — expected '\(expectedManufacturer)', got '\(mfr)'")
            exit(1)
        }
        guard inCh == 2 else {
            print("FAIL: expected 2 input channels, got \(inCh)")
            exit(1)
        }
        print("PASS: device discoverable + metadata correct")
        exit(0)
    }
}

print("FAIL: device '\(targetDeviceName)' not found in Core Audio device list")
print("Available devices:")
for id in deviceIDs() {
    if let name = stringProperty(id, kAudioObjectPropertyName) {
        print("  - \(name)")
    }
}
exit(1)
