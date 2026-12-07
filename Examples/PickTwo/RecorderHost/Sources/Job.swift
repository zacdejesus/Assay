// What RecorderHost does, the same on every platform.

import Foundation
import PickTwo

enum Job: Equatable {
    /// Records the PCC tapes.
    case record
    /// Records this device's own on-device tapes (iOS: a Mac records them with
    /// `ASSAY_CASSETTE=record swift test`).
    case recordOnDevice
    /// With `update`, the tapes are replaced by the new answers and the old ones kept under
    /// `generations/` when the model changed.
    case drift(Recording.Target, update: Bool = false)

    static let usage = "usage: RecorderHost [record ondevice | drift ondevice | drift cloud] [--update]"

    init?(arguments: [String]) {
        if arguments.isEmpty {
            self = .record
        } else if arguments == ["record", "ondevice"] {
            self = .recordOnDevice
        } else if (2...3).contains(arguments.count), arguments[0] == "drift",
                  let target = Recording.Target(rawValue: arguments[1]),
                  arguments.count == 2 || arguments[2] == "--update" {
            self = .drift(target, update: arguments.count == 3)
        } else {
            return nil
        }
    }

    var title: String {
        switch self {
        case .record: "Record PCC tapes"
        case .recordOnDevice: "Record this device's on-device tapes"
        case .drift(.onDevice, false): "Drift: on-device"
        case .drift(.cloud, false): "Drift: Private Cloud Compute"
        case .drift(.onDevice, true): "Drift and update: on-device"
        case .drift(.cloud, true): "Drift and update: Private Cloud Compute"
        }
    }

    /// Where the tapes are read from. On a Mac, the test target's directory in the source tree
    /// (this app is built from it); on iOS the source tree doesn't exist, so the copy in the
    /// app bundle.
    static var tapes: URL {
        #if os(iOS)
        Bundle.main.url(forResource: "__Cassettes__", withExtension: nil)!
        #else
        Recording.cassettes
        #endif
    }

    /// The tapes a drift check compares with. For the on-device model, this device's own tapes
    /// when there are any (`devices/<model identifier>`): another device's model isn't this
    /// one's, so its tapes only show that the two differ.
    static func tapes(for target: Recording.Target) -> URL {
        let own = Recording.deviceTapes(in: tapes)
        if target == .onDevice, (try? FileManager.default.contentsOfDirectory(atPath: own.path))?.isEmpty == false {
            print("Using this device's own tapes: devices/\(Recording.deviceModel)")
            return own
        }
        if target == .onDevice {
            print("No tapes of this device (devices/\(Recording.deviceModel)): comparing with the Mac's.")
        }
        return tapes
    }

    /// Where output goes. On a Mac, the current directory; on iOS, the app's Documents, which
    /// `xcrun devicectl device copy from --domain-type appDataContainer` copies off.
    static var output: URL {
        #if os(iOS)
        URL.documentsDirectory
        #else
        URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
        #endif
    }

    /// Runs the job, printing as it goes. Returns the path of the drift report it wrote, if any.
    @discardableResult
    func run() async -> URL? {
        print("== \(title) on \(ProcessInfo.processInfo.operatingSystemVersionString)")
        switch self {
        case .record:
            #if os(iOS)
            // The bundle is read-only: record into Documents and copy the tapes off.
            let directory = Self.output.appendingPathComponent("__Cassettes__")
            try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            await Recording.recordPrivateCloudCompute(into: directory)
            print("Tapes written to \(directory.path)")
            #else
            await Recording.recordPrivateCloudCompute()
            #endif
            return nil
        case .recordOnDevice:
            #if os(iOS)
            let directory = Recording.deviceTapes(in: Self.output.appendingPathComponent("__Cassettes__"))
            try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            await Recording.recordOnDevice(into: directory)
            print("Tapes written to \(directory.path); copy them to Tests/PickTwoTests/__Cassettes__/devices/\(Recording.deviceModel)/")
            #else
            print("On a Mac, record the on-device tapes with: ASSAY_CASSETTE=record swift test")
            #endif
            return nil
        case .drift(let target, let update):
            #if os(iOS)
            // The tapes in the bundle are read-only, and they aren't the source tree's.
            if update {
                print("--update works on a Mac only: the tapes on iOS are a read-only copy in the app bundle.")
                return nil
            }
            #endif
            do {
                let report = try await Recording.drift(target, tapes: Self.tapes(for: target), update: update)
                let markdown = report.markdown()
                let file = Self.output.appendingPathComponent("drift-\(target.rawValue).md")
                try markdown.write(to: file, atomically: true, encoding: .utf8)
                print("")
                print(markdown)
                print("Report written to \(file.path)")
                return file
            } catch {
                print("FAILED \(error)")
                return nil
            }
        }
    }
}
