// Records the screen of an iPhone or iPad connected to this Mac by USB cable, the way
// QuickTime's "New Movie Recording" does (CoreMediaIO screen-capture devices).
//
//   swift scripts/record_ios_screen.swift <out.mov> <name-substring> [stop-file]
//
// Recording stops when <stop-file> exists (default: <out.mov>.stop) or after 15 minutes.
// The host app (Terminal, VS Code) needs Camera permission the first time.
import AVFoundation
import CoreMediaIO
import Foundation

let args = CommandLine.arguments
guard args.count >= 3 else { print("usage: record_ios_screen.swift <out.mov> <device-name-substring> [stop-file]"); exit(64) }
let out = URL(fileURLWithPath: args[1])
let wanted = args[2].lowercased()
let stopFile = args.count > 3 ? args[3] : args[1] + ".stop"
try? FileManager.default.removeItem(at: out)
try? FileManager.default.removeItem(atPath: stopFile)

// Let AVFoundation see iOS devices' screens.
var prop = CMIOObjectPropertyAddress(mSelector: CMIOObjectPropertySelector(kCMIOHardwarePropertyAllowScreenCaptureDevices),
                                     mScope: CMIOObjectPropertyScope(kCMIOObjectPropertyScopeGlobal),
                                     mElement: CMIOObjectPropertyElement(kCMIOObjectPropertyElementMain))
var allow: UInt32 = 1
CMIOObjectSetPropertyData(CMIOObjectID(kCMIOObjectSystemObject), &prop, 0, nil, UInt32(MemoryLayout<UInt32>.size), &allow)

func findDevice() -> AVCaptureDevice? {
    let found = AVCaptureDevice.DiscoverySession(deviceTypes: [.external], mediaType: .muxed, position: .unspecified).devices
        + AVCaptureDevice.DiscoverySession(deviceTypes: [.external], mediaType: .video, position: .unspecified).devices
    return found.first { $0.localizedName.lowercased().contains(wanted) || $0.modelID.lowercased().contains(wanted) }
}

var device: AVCaptureDevice?
for _ in 0..<40 {
    device = findDevice()
    if device != nil { break }
    RunLoop.current.run(until: Date().addingTimeInterval(0.5))
}
guard let device else {
    let all = AVCaptureDevice.DiscoverySession(deviceTypes: [.external], mediaType: nil, position: .unspecified).devices
    print("No capture device matching '\(wanted)'. Seen: \(all.map { "\($0.localizedName) [\($0.modelID)]" })")
    exit(2)
}
print("Recording \(device.localizedName) [\(device.modelID)] to \(out.path)")

final class Delegate: NSObject, AVCaptureFileOutputRecordingDelegate {
    var done = false
    func fileOutput(_ output: AVCaptureFileOutput, didFinishRecordingTo url: URL, from connections: [AVCaptureConnection], error: Error?) {
        if let error { print("Finished with: \(error.localizedDescription)") }
        done = true
    }
}

let session = AVCaptureSession()
do {
    let input = try AVCaptureDeviceInput(device: device)
    guard session.canAddInput(input) else { print("Cannot add input"); exit(3) }
    session.addInput(input)
} catch { print("Input failed: \(error)"); exit(3) }
let output = AVCaptureMovieFileOutput()
guard session.canAddOutput(output) else { print("Cannot add output"); exit(3) }
session.addOutput(output)
session.startRunning()
let delegate = Delegate()
output.startRecording(to: out, recordingDelegate: delegate)
print("RECORDING")
fflush(stdout)

let deadline = Date().addingTimeInterval(15 * 60)
while !FileManager.default.fileExists(atPath: stopFile) && Date() < deadline {
    RunLoop.current.run(until: Date().addingTimeInterval(0.25))
}
output.stopRecording()
while !delegate.done { RunLoop.current.run(until: Date().addingTimeInterval(0.1)) }
session.stopRunning()
try? FileManager.default.removeItem(atPath: stopFile)
print("SAVED \(out.path)")
