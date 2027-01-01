// Drift's unit tests. "The model changed" is simulated by recording the same requests
// from two FakeModels that answer differently, so everything runs offline.

import Foundation
import FoundationModels
import Testing
@testable import Assay

@Suite("Drift")
struct DriftTests {

    final class Scratch {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("assay-drift-tests-\(UUID().uuidString)")

        deinit {
            try? FileManager.default.removeItem(at: directory)
        }

        /// Records `answers` for `prompts`, in order, into a tape of its own directory.
        func record(_ generation: String, prompts: [String], answers: [String], options: GenerationOptions = GenerationOptions()) async throws -> URL {
            let cassette = try Cassette(
                "tape", mode: .record, recording: FakeModel(answers.map { .text($0) }),
                directory: directory.appendingPathComponent(generation),
                normalize: nil, redact: nil, filePath: #filePath, environment: [:]
            )
            for prompt in prompts {
                _ = try await LanguageModelSession(model: cassette.model).respond(to: prompt, options: options)
            }
            return cassette.url
        }
    }

    static let prompts = ["Capital of France?", "Capital of Italy?", "Capital of Spain?", "Capital of Peru?"]

    /// Passes when the answer names the right capital.
    static let namesTheCapital: Drift.Check = { request, answer in
        let capitals = ["France": "Paris", "Italy": "Rome", "Spain": "Madrid", "Peru": "Lima"]
        return capitals.contains { request.prompt.contains($0.key) && answer.contains($0.value) }
    }

    @Test("Each case is classified against the pass criterion")
    func classification() async throws {
        let scratch = Scratch()
        let old = try await scratch.record("old", prompts: Self.prompts, answers: ["Paris.", "Rome.", "Madrid.", "Bogotá."])
        let new = try await scratch.record("new", prompts: Self.prompts, answers: ["Paris.", "It's Rome.", "Barcelona.", "Lima."])

        let report = try Drift.compare(baseline: old, candidate: new, passes: Self.namesTheCapital)

        #expect(report.cases.map(\.kind) == [.unchanged, .changed, .flippedToFail, .flippedToPass])
        #expect(report.summary == "1 unchanged, 1 changed, 1 flipped to fail, 1 flipped to pass")
        #expect(report.count(.flippedToFail) == 1)
        #expect(report.cases[2].before == "Madrid.")
        #expect(report.cases[2].after == "Barcelona.")
    }

    static let randomly = GenerationOptions(samplingMode: .random(probabilityThreshold: 0.9), temperature: 0.7)

    @Test("A changed answer to a randomly sampled request is sampled, not changed")
    func randomlySampled() async throws {
        let scratch = Scratch()
        let old = try await scratch.record("old", prompts: ["Capital of France?", "Capital of Peru?"], answers: ["Paris.", "Lima."], options: Self.randomly)
        let new = try await scratch.record("new", prompts: ["Capital of France?", "Capital of Peru?"], answers: ["Paris.", "It's Lima."], options: Self.randomly)

        let report = try Drift.compare(baseline: old, candidate: new)
        #expect(report.cases.map(\.kind) == [.unchanged, .sampled])
        #expect(report.changeCount == 0)
        #expect(report.randomlySampledCount == 2)
        #expect(report.markdown().contains("2 of 2 cases were recorded with random sampling"))
        #expect(report.markdown().contains("## Changed, randomly sampled (1)"))
    }

    @Test("With a pass criterion, a randomly sampled flip is still a flip")
    func randomlySampledFlip() async throws {
        let scratch = Scratch()
        let old = try await scratch.record("old", prompts: ["Capital of Spain?", "Capital of Italy?"], answers: ["Madrid.", "Rome."], options: Self.randomly)
        let new = try await scratch.record("new", prompts: ["Capital of Spain?", "Capital of Italy?"], answers: ["Barcelona.", "It's Rome."], options: Self.randomly)
        let report = try Drift.compare(baseline: old, candidate: new, passes: Self.namesTheCapital)
        #expect(report.cases.map(\.kind) == [.flippedToFail, .sampled])
        #expect(report.changeCount == 1)
    }

    @Test("A seed or greedy sampling makes a request comparable")
    func seededOrGreedy() async throws {
        let scratch = Scratch()
        let seeded = GenerationOptions(samplingMode: .random(probabilityThreshold: 0.9, seed: 7))
        let oldSeeded = try await scratch.record("old-seeded", prompts: ["a"], answers: ["1"], options: seeded)
        let newSeeded = try await scratch.record("new-seeded", prompts: ["a"], answers: ["2"], options: seeded)
        #expect(try Drift.compare(baseline: oldSeeded, candidate: newSeeded).cases.map(\.kind) == [.changed])

        let oldGreedy = try await scratch.record("old-greedy", prompts: ["a"], answers: ["1"], options: GenerationOptions(samplingMode: .greedy))
        let newGreedy = try await scratch.record("new-greedy", prompts: ["a"], answers: ["2"], options: GenerationOptions(samplingMode: .greedy))
        let report = try Drift.compare(baseline: oldGreedy, candidate: newGreedy)
        #expect(report.cases.map(\.kind) == [.changed])
        #expect(report.changeCount == 1)
        #expect(!report.markdown().contains("Random sampling"))
    }

    @Test("An answer that failed before and still fails is its own kind")
    func stillFailing() async throws {
        let scratch = Scratch()
        let old = try await scratch.record("old", prompts: ["Capital of Peru?"], answers: ["Bogotá."])
        let new = try await scratch.record("new", prompts: ["Capital of Peru?"], answers: ["Quito."])
        let report = try Drift.compare(baseline: old, candidate: new, passes: Self.namesTheCapital)
        #expect(report.cases.map(\.kind) == [.stillFailing])
    }

    @Test("Without a pass criterion, cases are only unchanged or changed")
    func withoutChecks() async throws {
        let scratch = Scratch()
        let old = try await scratch.record("old", prompts: Self.prompts, answers: ["Paris.", "Rome.", "Madrid.", "Bogotá."])
        let new = try await scratch.record("new", prompts: Self.prompts, answers: ["Paris.", "It's Rome.", "Barcelona.", "Lima."])
        let report = try Drift.compare(baseline: old, candidate: new)
        #expect(report.cases.map(\.kind) == [.unchanged, .changed, .changed, .changed])
        #expect(!report.hasChecks)
    }

    @Test("Requests on only one side are added or removed")
    func addedAndRemoved() async throws {
        let scratch = Scratch()
        let old = try await scratch.record("old", prompts: ["a", "b"], answers: ["1", "2"])
        let new = try await scratch.record("new", prompts: ["b", "c"], answers: ["2", "3"])
        let report = try Drift.compare(baseline: old, candidate: new)
        #expect(report.cases.map(\.kind) == [.removed, .unchanged, .added])
        #expect(report.cases.map(\.request.prompt) == ["a", "b", "c"])
    }

    @Test("The same request recorded twice is compared recording by recording")
    func repeatedRequests() async throws {
        let scratch = Scratch()
        let old = try await scratch.record("old", prompts: ["flip", "flip"], answers: ["heads", "tails"])
        let new = try await scratch.record("new", prompts: ["flip", "flip"], answers: ["heads", "edge"])
        let report = try Drift.compare(baseline: old, candidate: new)
        #expect(report.cases.map(\.kind) == [.unchanged, .changed])
    }

    // MARK: Asking a model again

    @Test("check sends the tape's requests to a model again, with their instructions and history")
    func checkAsksAgain() async throws {
        let scratch = Scratch()
        let directory = scratch.directory.appendingPathComponent("conversation")
        do {
            let cassette = try Cassette(
                "tape", mode: .record, recording: FakeModel("Paris.", "Rome."), directory: directory,
                normalize: nil, redact: nil, filePath: #filePath, environment: [:]
            )
            let session = LanguageModelSession(model: cassette.model, instructions: "Be brief.")
            _ = try await session.respond(to: "Capital of France?", options: GenerationOptions(maximumResponseTokens: 30))
            _ = try await session.respond(to: "And of Italy?", options: GenerationOptions(maximumResponseTokens: 30))
        }
        let tape = directory.appendingPathComponent("tape.json")
        let before = try Data(contentsOf: tape)

        let newer = FakeModel("Paris.", "Roma!")
        let report = try await Drift.check(tape: tape, on: newer)

        #expect(report.cases.map(\.kind) == [.unchanged, .changed])
        // The model was asked the same things: instructions, the earlier turn as recorded, options.
        #expect(newer.calls.map(\.prompt) == ["Capital of France?", "And of Italy?"])
        #expect(newer.calls[1].transcript.count == 4)
        #expect(newer.calls[1].options.maximumResponseTokens == 30)
        #expect(newer.calls[1].options.samplingMode == .greedy)
        // Without `update`, the tape is left alone.
        #expect(try Data(contentsOf: tape) == before)
    }

    @Test("check with update replaces the tape with the new answers")
    func checkUpdates() async throws {
        let scratch = Scratch()
        let tape = try await scratch.record("old", prompts: ["Capital of Italy?"], answers: ["Rome."])
        _ = try await Drift.check(tape: tape, on: FakeModel("Roma!"), update: true)
        #expect(try Tape.read(from: tape).interactions.map(\.response.text) == ["Roma!"])
    }

    @Test("A structured request is asked again with its schema")
    func structuredRequest() async throws {
        let scratch = Scratch()
        let directory = scratch.directory.appendingPathComponent("structured")
        let json = #"{"name": "Paris", "population": 2100000}"#
        do {
            let cassette = try Cassette(
                "tape", mode: .record, recording: FakeModel(.json(json)), directory: directory,
                normalize: nil, redact: nil, filePath: #filePath, environment: [:]
            )
            _ = try await LanguageModelSession(model: cassette.model).respond(to: "Describe Paris.", generating: CassetteTests.City.self)
        }
        let newer = FakeModel(.json(#"{"population": 2100000, "name": "Paris"}"#))
        let report = try await Drift.check(tape: directory.appendingPathComponent("tape.json"), on: newer)
        // Same content, keys in another order: not a change.
        #expect(report.cases.map(\.kind) == [.unchanged])
        #expect(newer.calls[0].expectsStructuredOutput)
    }

    // MARK: Hooks

    static let hideKey: @Sendable (String) -> String = { $0.replacing(/sk-\d+/, with: "<key>") }

    func recordRedacted(in directory: URL) async throws -> URL {
        let cassette = try Cassette(
            "tape", mode: .record, recording: FakeModel("Your key is sk-111."), directory: directory,
            normalize: nil, redact: Self.hideKey, filePath: #filePath, environment: [:]
        )
        _ = try await LanguageModelSession(model: cassette.model).respond(to: "My key?")
        return cassette.url
    }

    @Test("A redacted tape isn't checked without redact: the model isn't asked, the file isn't touched")
    func redactionNeeded() async throws {
        let scratch = Scratch()
        let tape = try await recordRedacted(in: scratch.directory)
        let before = try Data(contentsOf: tape)
        let model = FakeModel("Your key is sk-222.")

        let error = await #expect(throws: CassetteError.self) {
            try await Drift.check(tape: tape, on: model, update: true)
        }
        guard case .redactionNeeded = try #require(error) else {
            Issue.record("Expected .redactionNeeded, got \(String(describing: error))")
            return
        }
        #expect(model.calls.isEmpty)
        #expect(try Data(contentsOf: tape) == before)
    }

    @Test("With redact, new answers are redacted before they are compared and stored")
    func redactedCheck() async throws {
        let scratch = Scratch()
        let tape = try await recordRedacted(in: scratch.directory)

        let report = try await Drift.check(tape: tape, on: FakeModel("Your key is sk-222."), redact: Self.hideKey, update: true)
        #expect(report.cases.map(\.kind) == [.unchanged])
        #expect(try !String(contentsOf: tape, encoding: .utf8).contains("sk-"))

        // The updated tape still says it is redacted.
        await #expect(throws: CassetteError.self) {
            try await Drift.check(tape: tape, on: FakeModel("Your key is sk-333."))
        }
    }

    @Test("The report says when the tape's answer was to the original request, until the tape is updated")
    func normalizedRequest() async throws {
        let scratch = Scratch()
        let cassette = try Cassette(
            "tape", mode: .record, recording: FakeModel("Monday.", "Hi."), directory: scratch.directory,
            normalize: { $0.prompt = $0.prompt.replacing(/\d{4}-\d{2}-\d{2}/, with: "<date>") },
            redact: nil, filePath: #filePath, environment: [:]
        )
        _ = try await LanguageModelSession(model: cassette.model).respond(to: "Today is 2026-11-16. What day is it?")
        _ = try await LanguageModelSession(model: cassette.model).respond(to: "Hello")

        let first = try await Drift.check(tape: cassette.url, on: FakeModel("Which date?", "Hi."), update: true)
        // Only the request the hook changed.
        #expect(first.cases.map(\.askedDifferently) == [true, false])
        #expect(first.cases.map(\.kind) == [.changed, .unchanged])
        #expect(first.markdown().contains("**Normalized requests:** in 1 of 2 cases"))

        // Now both sides answer the stored text.
        let second = try await Drift.check(tape: cassette.url, on: FakeModel("Which date?", "Hi."))
        #expect(second.askedDifferentlyCount == 0)
        #expect(!second.markdown().contains("Normalized requests"))
    }

    // MARK: Generations

    static func tape(system: String, assets: [String], answer: String) -> Tape {
        let request = try! JSONDecoder().decode(
            Cassette.Request.self, from: Data(#"{"history": [], "prompt": "hi", "options": {}}"#.utf8)
        )
        return Tape(interactions: [Tape.Interaction(
            key: try! Canonical.key(for: request),
            request: request,
            response: Tape.Response(text: answer, outputTokens: 3),
            provenance: Tape.Provenance(
                recordedAt: Date(timeIntervalSince1970: 1_800_000_000),
                systemVersion: system, assetIDs: assets, sampling: .greedy, seconds: 0.5
            )
        )])
    }

    @Test("A tape from another model is kept as an older generation")
    func archiveOnModelChange() throws {
        let scratch = Scratch()
        let url = scratch.directory.appendingPathComponent("tape.json")
        let old = Self.tape(system: "Version 27.2 (Build 26B123)", assets: ["model-1"], answer: "old")

        // The same model: nothing to keep.
        #expect(try old.archive(besides: url, ifModelDiffersFrom: ["model-1"]) == nil)

        // Another model: the old tape goes under generations/<name>/.
        let archived = try #require(try old.archive(besides: url, ifModelDiffersFrom: ["model-2"]))
        #expect(archived.path.hasSuffix("/generations/tape/\(old.generationLabel).json"))
        #expect(old.generationLabel.hasPrefix("27.2-26B123-"))
        #expect(try Tape.read(from: archived).interactions[0].response.text == "old")
    }

    /// With no asset IDs on either side, nothing says the model is the same, so no answer may
    /// be lost. Two updates, because tapes without asset IDs could also share a file name.
    @Test("Updating keeps every old answer when the models report no assets")
    func updateKeepsAnswersWithoutAssetIDs() async throws {
        let scratch = Scratch()
        let tape = try await scratch.record("old", prompts: ["Capital of Italy?"], answers: ["Rome."])
        let generations = tape.deletingLastPathComponent().appendingPathComponent("generations/tape")
        func keptAnswers() throws -> Set<String> {
            guard FileManager.default.fileExists(atPath: generations.path) else { return [] }
            return Set(try Drift.tapes(in: generations).flatMap { try Tape.read(from: $0).interactions.compactMap(\.response.text) })
        }

        _ = try await Drift.check(tape: tape, on: FakeModel("Roma!"), update: true)
        #expect(try keptAnswers() == ["Rome."])

        _ = try await Drift.check(tape: tape, on: FakeModel("Roma, Italia."), update: true)
        #expect(try keptAnswers() == ["Rome.", "Roma!"])
        #expect(try Tape.read(from: tape).interactions.map(\.response.text) == ["Roma, Italia."])
    }

    @Test("The model's name is recorded, and tells apart models that report no assets")
    func modelNames() async throws {
        let scratch = Scratch()
        func record(_ directory: String, modelName: String?) async throws -> URL {
            let cassette = try Cassette(
                "tape", mode: .record, recording: FakeModel("Rome."), modelName: modelName,
                directory: scratch.directory.appendingPathComponent(directory),
                normalize: nil, redact: nil, filePath: #filePath, environment: [:]
            )
            _ = try await LanguageModelSession(model: cassette.model).respond(to: "Capital of Italy?")
            return cassette.url
        }
        let small = try await record("small", modelName: "claude/small"), large = try await record("large", modelName: "claude/large")
        let unnamed = try await record("unnamed", modelName: nil)

        // Without a name, the Swift type's.
        #expect(try Tape.read(from: unnamed).interactions[0].provenance.modelName == "FakeModel")
        #expect(try Tape.read(from: small).generationLabel.hasPrefix("claude-small-"))

        let different = try Drift.compare(baseline: small, candidate: large)
        #expect(different.modelChanged)
        #expect(different.markdown().contains("- **Baseline:** claude/small; "))
        #expect(different.cases.map(\.kind) == [.unchanged])

        // The same name is not proof of the same model, and the report says so.
        let same = try await Drift.check(tape: small, on: FakeModel("Roma!"), modelName: "claude/small", update: true)
        #expect(!same.modelChanged)
        #expect(same.markdown().contains("the same name on both sides"))
        #expect(try Drift.tapes(in: small.deletingLastPathComponent().appendingPathComponent("generations/tape")).count == 1)
    }

    /// Tapes recorded before the name existed have none; their asset IDs still decide.
    @Test("With asset IDs, the name doesn't decide whether the model changed")
    func assetIDsWinOverNames() throws {
        let scratch = Scratch()
        let old = scratch.directory.appendingPathComponent("old.json"), new = scratch.directory.appendingPathComponent("new.json")
        try Self.tape(system: "6C321", assets: ["model-1"], answer: "x").write(to: old)
        var named = Self.tape(system: "6C321", assets: ["model-1"], answer: "x")
        named.interactions[0].provenance.modelName = "PrivateCloudComputeLanguageModel"
        try named.write(to: new)

        let report = try Drift.compare(baseline: old, candidate: new)
        #expect(!report.modelChanged)
        #expect(report.markdown().contains("- **Model assets:** the same on both sides"))
    }

    /// Private Cloud Compute reports its server build alone, not "Version … (Build …)".
    @Test("A generation from Private Cloud Compute is named after its server build")
    func generationLabelForServerBuild() {
        #expect(Self.tape(system: "6B85", assets: ["m"], answer: "a").generationLabel.hasPrefix("6B85-"))
        #expect(Self.tape(system: "6C319.1", assets: ["m"], answer: "a").generationLabel.hasPrefix("6C319.1-"))
        #expect(Self.tape(system: "a/b c", assets: ["m"], answer: "a").generationLabel.hasPrefix("a-b-c-"))
        #expect(Self.tape(system: "//", assets: ["m"], answer: "a").generationLabel.hasPrefix("unknown-"))
    }

    @Test("The report says whether the model assets differ")
    func modelChangedFlag() throws {
        let scratch = Scratch()
        try FileManager.default.createDirectory(at: scratch.directory, withIntermediateDirectories: true)
        let a = scratch.directory.appendingPathComponent("a.json"), b = scratch.directory.appendingPathComponent("b.json"), c = scratch.directory.appendingPathComponent("c.json")
        try Self.tape(system: "Version 27.2 (Build 26B123)", assets: ["model-1"], answer: "x").write(to: a)
        try Self.tape(system: "Version 27.3 (Build 26C200)", assets: ["model-2"], answer: "y").write(to: b)
        try Self.tape(system: "Version 27.3 (Build 26C200)", assets: ["model-1"], answer: "x").write(to: c)

        let changed = try Drift.compare(baseline: a, candidate: b)
        #expect(changed.modelChanged)
        #expect(changed.cases[0].secondsBefore == 0.5)

        // A new OS build with the same model assets is not a new model.
        #expect(!(try Drift.compare(baseline: a, candidate: c)).modelChanged)

        // Tapes directly in the directory are listed; generations/ is not descended into.
        try Self.tape(system: "Version 27.0 (Build 26A1)", assets: ["model-0"], answer: "w")
            .archive(besides: a, ifModelDiffersFrom: ["model-1"])
        #expect(try Drift.tapes(in: scratch.directory).map(\.lastPathComponent) == ["a.json", "b.json", "c.json"])
    }

    // MARK: The report

    @Test("The Markdown report has the counts and the before and after of what changed")
    func markdown() async throws {
        let scratch = Scratch()
        let old = try await scratch.record("old", prompts: Self.prompts, answers: ["Paris.", "Rome.", "Madrid.", "Bogotá."])
        let new = try await scratch.record("new", prompts: Self.prompts, answers: ["Paris.", "It's Rome.", "Barcelona.", "Lima."])
        let report = try Drift.compare(baseline: old, candidate: new, passes: Self.namesTheCapital)
        let markdown = report.markdown()

        #expect(markdown.contains("**4 cases: 1 unchanged, 1 changed, 1 flipped to fail, 1 flipped to pass.**"))
        #expect(markdown.contains("| Flipped to fail | 1 |"))
        #expect(markdown.contains("## Flipped to fail (1)"))
        #expect(markdown.contains("### `tape`: Capital of Spain?"))
        #expect(markdown.contains("> Madrid."))
        #expect(markdown.contains("> Barcelona."))
        // Unchanged cases aren't listed one by one.
        #expect(!markdown.contains("Capital of France?"))
        // Failures come before changes that still pass.
        let fail = try #require(markdown.range(of: "## Flipped to fail"))
        let change = try #require(markdown.range(of: "## Changed"))
        #expect(fail.lowerBound < change.lowerBound)
    }

    @Test("Reports of several tapes merge into one")
    func merged() async throws {
        let scratch = Scratch()
        let a = try await scratch.record("a", prompts: ["x"], answers: ["1"])
        let b = try await scratch.record("b", prompts: ["x"], answers: ["2"])
        let merged = DriftReport.merged([
            try Drift.compare(baseline: a, candidate: a),
            try Drift.compare(baseline: a, candidate: b),
        ])
        #expect(merged.summary == "1 unchanged, 1 changed")
    }
}
