// The pass criterion of PickTwo's drift reports: no model needed.

import Assay
import Foundation
@testable import PickTwo
import Testing

@Suite("Drift pass criterion")
struct CriterionTests {

    /// A request as a tape stores it, built the way a tape is read: from JSON.
    func request(_ prompt: String) throws -> Cassette.Request {
        let json = try JSONSerialization.data(withJSONObject: ["prompt": prompt, "history": [], "options": [:]])
        return try JSONDecoder().decode(Cassette.Request.self, from: json)
    }

    func answer(_ picks: [(Int, String?)], label: String = "Pull day") -> String {
        let picks = picks.map { index, name in
            var pick: [String: Any] = ["index": index, "details": ["a", "b", "c"]]
            if let name { pick["name"] = name }
            return pick
        }
        let data = try! JSONSerialization.data(withJSONObject: ["label": label, "picks": picks, "reason": "Because."])
        return String(decoding: data, as: UTF8.self)
    }

    let gymPrompt = Domain.gym.prompt(["Back", "Biceps", "Legs", "Abs"])

    @Test("The prompt gives back the domain and the offered names")
    func readsPrompt() {
        #expect(Criterion.domain(of: gymPrompt) == .gym)
        #expect(Criterion.domain(of: Domain.meals.prompt(["Rice"])) == .meals)
        #expect(Criterion.domain(of: "Is this answer relevant?") == nil)
        #expect(Criterion.offered(in: gymPrompt, for: .gym) == ["Back", "Biceps", "Legs", "Abs"])
        #expect(Criterion.offered(in: "Available muscle groups: 1=Back\n\nWhich?", for: .gym) == nil)
    }

    @Test("Two picks of one category pass, whatever the label says")
    func passes() throws {
        let request = try request(gymPrompt)
        #expect(Criterion.passes(request, answer([(0, "Back"), (1, "Biceps")])))
        #expect(Criterion.passes(request, answer([(0, "Back"), (1, "Biceps")], label: "Something else entirely")))
        #expect(Criterion.passes(request, answer([(2, nil), (3, nil)])), "the label-first schema has no names")
    }

    @Test("Mixed categories, one pick, a wrong name or a broken answer fail")
    func fails() throws {
        let request = try request(gymPrompt)
        #expect(!Criterion.passes(request, answer([(0, "Back"), (2, "Legs")])), "pull + legs")
        #expect(!Criterion.passes(request, answer([(0, "Back"), (0, "Back")])), "a repeat leaves one pick")
        #expect(!Criterion.passes(request, answer([(0, "Back"), (9, "Biceps")])), "out of range")
        #expect(!Criterion.passes(request, answer([(0, "Back"), (1, "Abs")])), "name disagrees with index")
        #expect(!Criterion.passes(request, "not JSON"))
    }

    @Test("A request that isn't PickTwo's passes: only unchanged or changed")
    func otherRequests() throws {
        #expect(Criterion.passes(try request("Rate this answer from 1 to 5."), "{\"score\": 2}"))
    }

    /// Every committed answer passes, so a drift report against them starts from "passing".
    @Test("Every committed tape passes")
    func committedTapes() throws {
        // The Mac's, and each device's own (`devices/<model identifier>`).
        let devices = cassettes.appendingPathComponent("devices")
        let deviceDirectories = ((try? FileManager.default.contentsOfDirectory(atPath: devices.path)) ?? [])
            .map { devices.appendingPathComponent($0) }
        for tape in try ([cassettes] + deviceDirectories).flatMap(Drift.tapes(in:)) {
            let report = try Drift.compare(baseline: tape, candidate: tape, passes: Criterion.passes)
            #expect(report.count(.unchanged) == report.cases.count, "\(tape.lastPathComponent): \(report.summary)")
        }
    }

    /// The on-device model and Private Cloud Compute on the same 12 requests, from the tapes.
    /// `ASSAY_COMPARISON=<file>` also writes the report there.
    @Test("On-device and Private Cloud Compute answer the same cases, and both pass")
    func onDeviceAgainstCloud() throws {
        let report = try Comparison.compare([
            .init("On-device (Mac)", tapes: Case.all.map { cassettes.appendingPathComponent("\(TapeName.onDevice($0)).json") }),
            .init("Private Cloud Compute", tapes: Case.all.map { cassettes.appendingPathComponent("\(TapeName.cloud($0)).json") }),
        ], passes: Criterion.passes)

        #expect(report.sharedCases.count == Case.all.count)
        #expect(report.models.map(\.passed) == [Case.all.count, Case.all.count], "\(report.markdown())")
        if let path = ProcessInfo.processInfo.environment["ASSAY_COMPARISON"] {
            try report.markdown().write(toFile: path, atomically: true, encoding: .utf8)
        }
    }

    /// Every older generation kept under `generations/` against the current tape: what changed
    /// when the model changed, with no model needed. The first real one: Private Cloud Compute
    /// went from `6B85` to `6C319.1` (2026-11-23 → 2026-12-03); every label was reworded, and
    /// every case still passes.
    @Test("Older generations: changes, but nothing flipped to fail")
    func generations() throws {
        let root = cassettes.appendingPathComponent("generations")
        guard let names = try? FileManager.default.contentsOfDirectory(atPath: root.path) else { return }
        for name in names.sorted() {
            let current = cassettes.appendingPathComponent("\(name).json")
            for old in try Drift.tapes(in: root.appendingPathComponent(name)) {
                let report = try Drift.compare(baseline: old, candidate: current, passes: Criterion.passes)
                #expect(report.count(.flippedToFail) == 0, "\(name) since \(old.lastPathComponent): \(report.summary)")
                #expect(report.count(.stillFailing) == 0, "\(name) since \(old.lastPathComponent): \(report.summary)")
            }
        }
    }

    /// The gate from decision 0006: a tape whose answer stopped doing the job reads as flipped
    /// to fail, not just "changed".
    @Test("A broken answer reads as flipped to fail")
    func flipsToFail() throws {
        let original = cassettes.appendingPathComponent("cloud-gym-pull-least-recent.json")
        guard FileManager.default.fileExists(atPath: original.path) else { return }

        // The second pick repeats the first: the app would show one pick.
        var tape = try JSONSerialization.jsonObject(with: Data(contentsOf: original)) as! [String: Any]
        var interactions = tape["interactions"] as! [[String: Any]]
        var response = interactions[0]["response"] as! [String: Any]
        var json = response["json"] as! [String: Any]
        var picks = json["picks"] as! [[String: Any]]
        picks[1] = picks[0]
        json["picks"] = picks
        response["json"] = json
        interactions[0]["response"] = response
        tape["interactions"] = interactions

        let broken = FileManager.default.temporaryDirectory.appendingPathComponent("picktwo-broken-\(UUID()).json")
        defer { try? FileManager.default.removeItem(at: broken) }
        try JSONSerialization.data(withJSONObject: tape).write(to: broken)

        let report = try Drift.compare(baseline: original, candidate: broken, passes: Criterion.passes)
        #expect(report.count(.flippedToFail) == 1, "\(report.summary)")
    }
}
