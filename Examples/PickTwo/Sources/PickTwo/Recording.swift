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
    /// This device's model identifier, "iPhone16,1" on an iPhone 15 Pro. Each iPhone model can
    /// have its own on-device model (the iPhone 15 Pro's isn't the Mac's), so its on-device
    /// tapes live apart, in ``deviceTapes(in:)``.
    public static var deviceModel: String {
        var system = utsname()
        uname(&system)
        return withUnsafeBytes(of: &system.machine) { String(decoding: $0.prefix { $0 != 0 }, as: UTF8.self) }
    }

    /// Where a device's own on-device tapes live: `__Cassettes__/devices/<model identifier>`.
    /// Only drift reads them; `swift test` replays the Mac's, at the top of `__Cassettes__`.
    public static func deviceTapes(in cassettes: URL, for device: String = deviceModel) -> URL {
        cassettes.appendingPathComponent("devices").appendingPathComponent(device)
    }

    /// Records one tape per case from this device's on-device model, with the recommended
    /// setup, into `directory`. On a Mac, `ASSAY_CASSETTE=record swift test` does the same.
    public static func recordOnDevice(into directory: URL) async {
        print("On-device model: \(SystemLanguageModel.default.availability)")
        for c in Case.all {
            do {
                let cassette = try Cassette(TapeName.onDevice(c), mode: .record, directory: directory)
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
    /// reports what changed, judged by ``Criterion/passes``. Prints one line per tape.
    ///
    /// With `update`, each tape is replaced by the new answers; when the model changed, the old
    /// tape is kept under `generations/` (decision 0006).
    public static func drift(_ target: Target, tapes directory: URL = cassettes, update: Bool = false) async throws -> DriftReport {
        let tapes = try Drift.tapes(in: directory).filter { url in
            let isCloud = url.lastPathComponent.hasPrefix("cloud-")
            return target == .cloud ? isCloud : !isCloud
        }
        var reports: [DriftReport] = []
        for tape in tapes {
            let report = switch target {
            case .onDevice: try await Drift.check(tape: tape, passes: Criterion.passes, update: update)
            case .cloud: try await Drift.check(tape: tape, on: PrivateCloudComputeLanguageModel(), passes: Criterion.passes, update: update)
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
