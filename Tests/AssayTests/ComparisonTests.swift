// Comparison's unit tests: several models' tapes, built in memory or recorded from FakeModel.

import Foundation
import Testing
@testable import Assay

@Suite("Comparison")
struct ComparisonTests {

    /// A tape with one interaction per (prompt, answer).
    static func tape(
        _ answers: [(prompt: String, answer: String)], seconds: [Double] = [], input: Int? = nil, modelName: String? = nil
    ) throws -> Tape {
        Tape(interactions: try answers.enumerated().map { index, item in
            let json = try JSONSerialization.data(withJSONObject: ["prompt": item.prompt, "history": [], "options": [:]])
            let request = try JSONDecoder().decode(Cassette.Request.self, from: json)
            return Tape.Interaction(
                key: try Canonical.key(for: request),
                request: request,
                response: Tape.Response(text: item.answer, outputTokens: 10, inputTokens: input, cachedInputTokens: input.map { _ in 0 }),
                provenance: Tape.Provenance(
                    recordedAt: Date(timeIntervalSince1970: 1_800_000_000), assetIDs: [], modelName: modelName,
                    sampling: .greedy, seconds: index < seconds.count ? seconds[index] : nil
                )
            )
        })
    }

    static func report(_ tapes: [(String, Tape)], passes: Drift.Check? = DriftTests.namesTheCapital) -> ComparisonReport {
        ComparisonReport(entries: tapes.map { (name: $0.0, tapes: [(name: "tape", tape: $0.1)]) }, passes: passes)
    }

    static let france = "Capital of France?", italy = "Capital of Italy?", spain = "Capital of Spain?"

    @Test("Answers line up by request, whatever the order of each tape")
    func alignment() throws {
        let report = Self.report([
            ("A", try Self.tape([(Self.france, "Paris."), (Self.italy, "Rome.")])),
            ("B", try Self.tape([(Self.italy, "Milan."), (Self.france, "It's Paris.")])),
        ])
        #expect(report.cases.map(\.request.prompt) == [Self.france, Self.italy])
        #expect(report.cases.map { $0.answers.map { $0?.text } } == [["Paris.", "It's Paris."], ["Rome.", "Milan."]])
        #expect(report.models.map(\.passed) == [2, 1])
        #expect(report.splitCases.map(\.request.prompt) == [Self.italy])
    }

    @Test("Totals count only the cases every model answered")
    func sharedCasesOnly() throws {
        let report = Self.report([
            ("A", try Self.tape([(Self.france, "Paris."), (Self.italy, "Rome."), (Self.spain, "Madrid.")], seconds: [1, 2, 60])),
            ("B", try Self.tape([(Self.france, "Paris."), (Self.italy, "Rome.")], seconds: [3, 4])),
        ])
        #expect(report.cases.count == 3)
        #expect(report.sharedCases.count == 2)
        #expect(report.models.map(\.passed) == [2, 2])
        #expect(report.models.map(\.outputTokens) == [20, 20])
        #expect(report.models.map(\.maxSeconds) == [2, 4])
        #expect(report.markdown().contains("**2 of 3 cases answered by every model.**"))
        #expect(report.markdown().contains("not recorded"))
    }

    @Test("The same request recorded twice lines up recording by recording")
    func repeatedRequests() throws {
        let report = Self.report([
            ("A", try Self.tape([(Self.italy, "Rome."), (Self.italy, "Roma")])),
            ("B", try Self.tape([(Self.italy, "Rome!")])),
        ])
        #expect(report.cases.map { $0.answers.map { $0?.text } } == [["Rome.", "Rome!"], ["Roma", nil]])
    }

    @Test("The median of an odd and an even number of times", arguments: [([3.0, 1, 2], 2.0), ([4.0, 1, 3, 2], 2.5)])
    func median(values: [Double], expected: Double) {
        #expect(ComparisonReport.median(values) == expected)
        #expect(ComparisonReport.median([]) == nil)
    }

    @Test("Input tokens are unknown if any case doesn't know them")
    func unknownInputTokens() throws {
        var partial = try Self.tape([(Self.france, "Paris."), (Self.italy, "Rome.")], input: 50)
        partial.interactions[1].response.inputTokens = nil
        let report = Self.report([
            ("A", try Self.tape([(Self.france, "Paris."), (Self.italy, "Rome.")], input: 50)), ("B", partial),
        ])
        #expect(report.models.map(\.inputTokens) == [100, nil])
        #expect(report.markdown().contains("| Input tokens | 100 | unknown |"))
    }

    @Test("The Markdown report has the totals and the answers of the split cases")
    func markdown() throws {
        let tapes = [
            ("A", try Self.tape([(Self.france, "Paris."), (Self.italy, "Rome.")], seconds: [1, 2], modelName: "claude-haiku-4-5")),
            ("B|2", try Self.tape([(Self.france, "Paris!"), (Self.italy, "Milan.")], seconds: [3, 5])),
        ]
        let markdown = Self.report(tapes).markdown()
        #expect(markdown.contains("- **A:** claude-haiku-4-5; "))
        #expect(markdown.contains("|  | A | B\\|2 |"), "a pipe in a name can't break the table")
        #expect(markdown.contains("| Passed | 2 of 2 | 1 of 2 |"))
        #expect(markdown.contains("| Median time | 1.5 s | 4.0 s |"))
        #expect(markdown.contains("| Slowest | 2.0 s | 5.0 s |"))
        #expect(markdown.contains("## Some pass, some fail (1)"))
        #expect(markdown.contains("> Milan."))
        #expect(!markdown.contains("> Paris!"), "cases that agree aren't quoted")

        let unchecked = Self.report(tapes, passes: nil)
        #expect(unchecked.models.map(\.passed) == [nil, nil])
        #expect(unchecked.splitCases.isEmpty)
        #expect(!unchecked.markdown().contains("| Passed |"))
        #expect(unchecked.markdown().contains("No pass criterion was given"))
    }
}
