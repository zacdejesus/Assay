// The pass criterion for a drift report: what the feature promises, read back from a tape.
//
// A drift check only has the request and the answer as text, not a `Case` or a `Suggestion`.
// So this rebuilds what the app would have shown from them: the domain from the prompt, the
// offered names from the numbered list, the picks from the answer's JSON, resolved by the
// same code the app runs (`Suggester.resolve`). Then it asks what the tape tests ask.

import Assay
import Foundation

public enum Criterion {

    /// Whether an answer from a tape still does what the feature promises: two picks from the
    /// offered list, in the same category when code can place both, three suggestions each.
    ///
    /// The label and the reason aren't checked: wording is what drift shows as "changed",
    /// and that is information, not a failure. A request that isn't PickTwo's (the judge's,
    /// in `evaluation-ondevice.json`) has no criterion here and passes, so it can only be
    /// unchanged or changed.
    public static let passes: Drift.Check = { request, answer in
        guard let domain = domain(of: request.prompt) else { return true }
        guard let suggestion = suggestion(from: answer, prompt: request.prompt, in: domain) else { return false }
        return problems(suggestion, in: domain).isEmpty
    }

    /// What is wrong with a suggestion, in words; empty when it passes. The tape tests use it
    /// too, so a test and a drift report judge an answer the same way.
    public static func problems(_ s: Suggestion, in domain: Domain) -> [String] {
        var problems: [String] = []
        if s.picks.count != 2 { problems.append("\(s.picks.count) picks") }
        if Score.coherent(s, in: domain) == false { problems.append("\(s.picks.map(\.name)) don't go together") }
        if !Set(s.picks.map(\.name)).isSubset(of: s.offered) { problems.append("a pick that wasn't offered") }
        for pick in s.picks where pick.details.count != 3 {
            problems.append("\(pick.name) has \(pick.details.count) details")
        }
        return problems
    }

    // MARK: Reading a request back

    /// The domain whose prompt this is, from the item kind it names ("Available muscle groups: …").
    static func domain(of prompt: String) -> Domain? {
        [Domain.gym, .meals].first { prompt.hasPrefix("Available \($0.itemKind): ") }
    }

    /// The names of the numbered list, in order: "0=Chest, 1=Shoulders" gives ["Chest", "Shoulders"].
    /// Nil when the list isn't numbered 0, 1, 2… as `Domain.prompt` writes it.
    static func offered(in prompt: String, for domain: Domain) -> [String]? {
        let head = "Available \(domain.itemKind): "
        guard prompt.hasPrefix(head),
              let line = prompt.dropFirst(head.count).split(separator: "\n", omittingEmptySubsequences: false).first
        else { return nil }
        var names: [String] = []
        for (position, entry) in line.components(separatedBy: ", ").enumerated() {
            guard let equals = entry.firstIndex(of: "="), Int(entry[..<equals]) == position else { return nil }
            names.append(String(entry[entry.index(after: equals)...]))
        }
        return names
    }

    /// The suggestion the app would have built from this answer, or nil when the answer isn't
    /// one of the two schemas, or no pick survives resolving (the app throws `noValidPick`).
    static func suggestion(from answer: String, prompt: String, in domain: Domain) -> Suggestion? {
        struct Answer: Decodable {
            struct Pick: Decodable {
                var index: Int
                var name: String?
                var details: [String]
            }
            var label: String
            var picks: [Pick]
            var reason: String
        }
        guard let offered = offered(in: prompt, for: domain),
              let decoded = try? JSONDecoder().decode(Answer.self, from: Data(answer.utf8)) else { return nil }
        let picks = Suggester.resolve(decoded.picks.map { ($0.index, $0.name, $0.details) }, offered: offered)
        guard !picks.isEmpty else { return nil }
        return Suggestion(label: decoded.label, picks: picks, reason: decoded.reason, offered: offered)
    }
}
