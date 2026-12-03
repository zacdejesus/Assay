// Recording Private Cloud Compute. It needs the com.apple.developer.private-cloud-compute
// entitlement, which `swift test` can't have, so RecorderHost (a small signed Mac app) calls
// this. The tapes go to the test target's __Cassettes__ and replay under `swift test`.

import Assay
import Foundation
import FoundationModels

public enum Recording {
    /// The tapes directory of the test target, found from this file's location.
    public static var cassettes: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Tests/PickTwoTests/__Cassettes__")
    }

    /// Records one tape per case from Private Cloud Compute, with the recommended setup.
    /// Prints one line per case.
    public static func recordPrivateCloudCompute(into directory: URL = cassettes) async {
        let model = PrivateCloudComputeLanguageModel()
        print("Private Cloud Compute: \(model.availability), quota \(model.quotaUsage.status)")
        for c in Case.all {
            do {
                let cassette = try Cassette(TapeName.cloud(c), mode: .record, recording: model, directory: directory)
                let suggestion = try await Suggester.suggest(c.items, in: c.domain, model: cassette.model)
                print("\(c): \(suggestion.picks.map(\.name).joined(separator: " + "))")
            } catch {
                print("\(c): FAILED \(error)")
            }
        }
    }
}

extension Recording {
    /// Which tapes a drift check asks again, and which model it asks.
    public enum Target: String, Sendable, CaseIterable {
        /// The on-device tapes, against this device's on-device model.
        case onDevice = "ondevice"
        /// The `cloud-` tapes, against Private Cloud Compute. Needs the entitlement.
        case cloud
    }

    /// Asks `target`'s model the requests of the matching tapes in `directory` again and
    /// reports what changed. Never updates the tapes. Prints one line per tape.
    public static func drift(_ target: Target, tapes directory: URL = cassettes) async throws -> DriftReport {
        let tapes = try Drift.tapes(in: directory).filter { url in
            let isCloud = url.lastPathComponent.hasPrefix("cloud-")
            return target == .cloud ? isCloud : !isCloud
        }
        var reports: [DriftReport] = []
        for tape in tapes {
            let report = switch target {
            case .onDevice: try await Drift.check(tape: tape)
            case .cloud: try await Drift.check(tape: tape, on: PrivateCloudComputeLanguageModel())
            }
            print("\(tape.deletingPathExtension().lastPathComponent): \(report.summary)")
            reports.append(report)
        }
        return DriftReport.merged(reports)
    }
}

public enum TapeName {
    public static func onDevice(_ c: Case) -> String { "ondevice-\(c)" }
    public static func cloud(_ c: Case) -> String { "cloud-\(c)" }
}
