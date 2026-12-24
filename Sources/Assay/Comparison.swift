// Comparison: the same requests, answered by several models.
// Design: docs/decisions/0007-neutral-comparison.md

import Foundation

/// Compares what several models answered to the same requests, from their tapes. It calls no
/// model.
///
/// ```swift
/// let report = try Comparison.compare([
///     .init("On-device", tapes: onDeviceTapes),
///     .init("Claude Haiku", tapes: claudeTapes),
/// ]) { request, answer in
///     answer.contains("Paris")
/// }
/// print(report.markdown())
/// ```
///
/// ``Drift`` compares one model with its past, so it has a before and an after. Here no side
/// is the reference: the report has a column per model.
public enum Comparison {

    /// One model's side of the comparison: a column of the report.
    public struct Entry: Sendable {
        public var name: String
        public var tapes: [URL]

        public init(_ name: String, tapes: [URL]) {
            self.name = name
            self.tapes = tapes
        }
    }

    /// Reads the tapes and lines up their answers by request.
    ///
    /// - Parameters:
    ///   - entries: The models, in the order of the report's columns.
    ///   - passes: The pass criterion, the same for every model. Without it, the report has
    ///     times and tokens but can't say who answered well.
    public static func compare(_ entries: [Entry], passes: Drift.Check? = nil) throws -> ComparisonReport {
        let tapes = try entries.map { entry in
            (name: entry.name, tapes: try entry.tapes.map { url in
                (name: url.deletingPathExtension().lastPathComponent, tape: try Tape.read(from: url))
            })
        }
        return ComparisonReport(entries: tapes, passes: passes)
    }
}

/// The result of a ``Comparison``: a row per request, a column per model.
public struct ComparisonReport: Sendable {

    public struct Answer: Sendable {
        /// The tape it comes from.
        public var tape: String
        public var text: String
        /// Whether it meets the pass criterion; `nil` if there was none.
        public var passes: Bool?
        public var seconds: Double?
        /// `nil` when the tape doesn't know.
        public var inputTokens: Int?
        public var cachedInputTokens: Int?
        public var outputTokens: Int
    }

    public struct Case: Sendable {
        public var request: Cassette.Request
        /// One per model, in the order of ``ComparisonReport/models``; `nil` where a model has
        /// no recording of this request.
        public var answers: [Answer?]

        /// Whether every model answered it. Only these cases count in the totals.
        public var isShared: Bool {
            answers.allSatisfy { $0 != nil }
        }

        /// Whether some models pass and others don't: the cases that decide between them.
        public var isSplit: Bool {
            Set(answers.compactMap { $0?.passes }).count > 1
        }
    }

    /// A model's totals over the shared cases, so that every column counts the same requests.
    public struct Model: Sendable {
        public var name: String
        /// The models behind the answers, as the tapes identify them. Normally one.
        public var generations: [DriftReport.Generation]
        /// `nil` without a pass criterion.
        public var passed: Int?
        public var medianSeconds: Double?
        public var maxSeconds: Double?
        /// `nil` if any case doesn't know: a partial sum would look like a cheaper model.
        public var inputTokens: Int?
        /// The part of `inputTokens` that came from the provider's cache.
        public var cachedInputTokens: Int?
        public var outputTokens: Int
    }

    public var models: [Model]
    /// In recorded order: the first model's requests, then those only later models have.
    public var cases: [Case]
    public var hasChecks: Bool

    public var sharedCases: [Case] { cases.filter(\.isShared) }
    public var splitCases: [Case] { cases.filter(\.isSplit) }

    init(entries: [(name: String, tapes: [(name: String, tape: Tape)])], passes: Drift.Check?) {
        // The same request can be recorded more than once: the nth recording of one model lines
        // up with the nth of the others, as in a drift report.
        struct Slot: Hashable {
            var key: String
            var occurrence: Int
        }
        var rows: [Slot: Case] = [:]
        var order: [Slot] = []

        for (column, entry) in entries.enumerated() {
            var seen: [String: Int] = [:]
            for (tape, interaction) in entry.tapes.flatMap({ tape in tape.tape.interactions.map { (tape.name, $0) } }) {
                let slot = Slot(key: interaction.key, occurrence: seen[interaction.key, default: 0])
                seen[interaction.key] = slot.occurrence + 1
                if rows[slot] == nil {
                    order.append(slot)
                    rows[slot] = Case(request: interaction.request, answers: Array(repeating: nil, count: entries.count))
                }
                let text = (try? interaction.response.emitted) ?? ""
                rows[slot]?.answers[column] = Answer(
                    tape: tape,
                    text: text,
                    passes: passes.map { $0(interaction.request, text) },
                    seconds: interaction.provenance.seconds,
                    inputTokens: interaction.response.inputTokens,
                    cachedInputTokens: interaction.response.cachedInputTokens,
                    outputTokens: interaction.response.outputTokens
                )
            }
        }

        let cases = order.compactMap { rows[$0] }
        let shared = cases.filter(\.isShared)
        self.cases = cases
        hasChecks = passes != nil
        models = entries.enumerated().map { column, entry in
            let answers = shared.compactMap { $0.answers[column] }
            let seconds = answers.compactMap(\.seconds)
            var generations: [DriftReport.Generation] = []
            for generation in entry.tapes.flatMap({ DriftReport.generations(of: $0.tape) }) where !generations.contains(generation) {
                generations.append(generation)
            }
            return Model(
                name: entry.name,
                generations: generations,
                passed: passes == nil ? nil : answers.count { $0.passes == true },
                medianSeconds: Self.median(seconds),
                maxSeconds: seconds.max(),
                inputTokens: Self.sum(answers.map(\.inputTokens)),
                cachedInputTokens: Self.sum(answers.map(\.cachedInputTokens)),
                outputTokens: answers.reduce(0) { $0 + $1.outputTokens }
            )
        }
    }

    static func median(_ values: [Double]) -> Double? {
        guard !values.isEmpty else { return nil }
        let sorted = values.sorted()
        let middle = sorted.count / 2
        return sorted.count.isMultiple(of: 2) ? (sorted[middle - 1] + sorted[middle]) / 2 : sorted[middle]
    }

    /// The total, or `nil` if there is nothing to add or any value is unknown.
    private static func sum(_ values: [Int?]) -> Int? {
        let known = values.compactMap(\.self)
        return known.isEmpty || known.count < values.count ? nil : known.reduce(0, +)
    }
}

// MARK: - Markdown

extension ComparisonReport {

    /// The report as Markdown: the totals, a row per case, and the answers of the cases where
    /// some models pass and others don't.
    public func markdown() -> String {
        let shared = sharedCases.count
        var lines = ["# Model comparison", ""]
        for model in models {
            lines.append("- **\(model.name):** \(DriftReport.describe(model.generations))")
        }
        lines += ["", "**\(shared) of \(cases.count) cases answered by every model.** The totals count only those.", ""]

        func table(_ first: String, _ cells: [String]) -> String {
            "| " + ([first] + cells).map { $0.replacingOccurrences(of: "|", with: "\\|") }.joined(separator: " | ") + " |"
        }
        func seconds(_ value: Double?) -> String { value.map { "\(DriftReport.format($0)) s" } ?? "unknown" }
        func tokens(_ value: Int?) -> String { value.map(String.init) ?? "unknown" }

        lines += [table("", models.map(\.name)), "|---|" + String(repeating: "---|", count: models.count)]
        if hasChecks {
            lines.append(table("Passed", models.map { "\($0.passed ?? 0) of \(shared)" }))
        }
        lines += [
            table("Median time", models.map { seconds($0.medianSeconds) }),
            table("Slowest", models.map { seconds($0.maxSeconds) }),
            table("Input tokens", models.map { tokens($0.inputTokens) }),
            table("of them cached", models.map { tokens($0.cachedInputTokens) }),
            table("Output tokens", models.map { String($0.outputTokens) }),
            "",
        ]
        if !hasChecks {
            lines += ["No pass criterion was given, so this doesn't say which answers are good.", ""]
        }
        lines += [
            "One answer per case, so a small difference proves little. Times depend on the machine and the "
                + "network, and the first request of a run is much slower.",
            "", "## Cases", "",
            table("Case", models.map(\.name)), "|---|" + String(repeating: "---|", count: models.count),
        ]
        for item in cases {
            lines.append(table(Self.title(item), item.answers.map { answer in
                guard let answer else { return "not recorded" }
                let result = answer.passes.map { $0 ? "pass" : "**fail**" }
                return [result, answer.seconds.map { seconds($0) }, "\(answer.outputTokens) tokens"]
                    .compactMap(\.self).joined(separator: ", ")
            }))
        }

        if !splitCases.isEmpty {
            lines += ["", "## Some pass, some fail (\(splitCases.count))"]
            for item in splitCases {
                lines += ["", "### \(Self.title(item))", ""]
                for (model, answer) in zip(models, item.answers) {
                    guard let answer else { continue }
                    lines += ["\(model.name), \(answer.passes == true ? "pass" : "fail"):", "", DriftReport.quote(answer.text), ""]
                }
            }
        }
        return lines.joined(separator: "\n") + "\n"
    }

    private static func title(_ item: Case) -> String {
        let tape = item.answers.compactMap { $0?.tape }.first ?? ""
        return "`\(tape)`: \(DriftReport.oneLine(item.request.prompt))"
    }
}
