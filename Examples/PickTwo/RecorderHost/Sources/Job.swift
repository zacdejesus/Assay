// What RecorderHost does, the same on every platform.

import Foundation
import PickTwo

enum Job: Equatable {
    case record
    case drift(Recording.Target)

    static let usage = "usage: RecorderHost [drift ondevice | drift cloud]"

    init?(arguments: [String]) {
        if arguments.isEmpty {
            self = .record
        } else if arguments.count == 2, arguments[0] == "drift", let target = Recording.Target(rawValue: arguments[1]) {
            self = .drift(target)
        } else {
            return nil
        }
    }

    var title: String {
        switch self {
        case .record: "Record PCC tapes"
        case .drift(.onDevice): "Drift: on-device"
        case .drift(.cloud): "Drift: Private Cloud Compute"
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
        case .drift(let target):
            do {
                let report = try await Recording.drift(target, tapes: Self.tapes)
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
