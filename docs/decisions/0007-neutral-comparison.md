# 0007: Neutral comparison

- **Status:** Proposed (2026-12-23). Drafted by Claude from reading the code and one probe;
  only the lost-tape fix (question 2) is implemented. Question 1 was answered on 2026-12-24; the
  others are for Alejandro to decide.
- **Context docs:** [roadmap M5](../roadmap.md), [0005: Cassette](0005-cassette.md),
  [0006: Drift](0006-drift.md)

## Context

M5 asks: is my feature better with the on-device model, PCC, Claude or Gemini, and what does
each cost? Drift compares one model over time. This compares several models at one time.

## What already works

- `Cassette(_:recording:)` and `Drift.check(tape:on:)` accept any `LanguageModel`.
- `Drift.compare(baseline:candidate:passes:)` pairs requests by key. The key covers the request
  and not the model, so two providers' tapes of the same case already line up.
- `Criterion.passes` in PickTwo judges a request and an answer as text, whoever answered.

## What is missing

| Gap | Evidence | Consequence |
|---|---|---|
| A tape didn't say which provider answered (`modelName` added 2026-12-24) | `Tape.Provenance` had only `systemVersion` and `assetIDs` | A report can't label its columns |
| **Without `assetIDs`, a replaced tape was lost** (fixed 2026-12-23, decision 0006) | Probe, 2026-12-23: recorded from one `FakeModel`, then `Drift.check(update: true)` on another. `modelChanged` was false, no file under `generations/`, first answer gone | Breaks decision 0006's "old answers are kept" for any model that reports no assets |
| Input tokens weren't stored (added 2026-12-24) | `Tape.Response` had only `outputTokens` | No cost estimate, and existing tapes can't be completed: they have to be recorded again |
| `redact` covers answers only | `Recorder.perform` applies it to the response; requests go through `normalize`, which also changes the matching key | User data in a prompt reaches the file unless `normalize` removes it |

## What the provider packages report (source read 2026-12-24, nothing run)

| | [ClaudeForFoundationModels](https://github.com/anthropics/ClaudeForFoundationModels) | [Gemini, in firebase-ios-sdk](https://github.com/firebase/firebase-ios-sdk/tree/main/GeminiLanguageModel) |
|---|---|---|
| `assetIDs`, `systemVersion` | No | No |
| The model that answered | Yes, inside the response metadata `claude.content` (private format) | No: the API returns `modelVersion`, the package doesn't pass it on |
| Input and cached tokens | Yes, through `updateUsage` | Yes, through `updateUsage` |
| Greedy sampling | Sent as temperature 0 only to models that take sampling parameters and aren't thinking. Of the built-in constants, that is `haiku4_5` | Not sent: the package never reads the sampling mode |

- The public executor channel has no action that sets `assetIDs`, so any third-party model has
  this gap, not only these two.
- **A tape can say "greedy" when the provider ignored it.** `Provenance.sampling` holds what was
  asked for. The same model can then answer differently, and drift would call it "changed"
  instead of "changed, randomly sampled".

## Questions to decide

1. **What identifies a provider's model?** A name given by the caller, or something read from
   the model? `LanguageModel` requires only `capabilities` and `executorConfiguration`.
   **Decided (2026-12-24):** an optional `modelName:` given by the caller, stored in the
   provenance. `assetIDs` win when there are any; the name decides only without them. Without a
   name, the model's Swift type name. The type alone
   can't tell two models of one package apart (`ClaudeLanguageModel` is all of Claude), so
   comparing those needs labels. A name isn't proof: two models recorded
   under one name can't be told apart, so the old tape is always kept and the report says so.
2. **What happens when nothing identifies the model?** Suggestion: treat "unknown" as possibly
   different and keep the old tape. An extra file is cheaper than a lost answer.
3. **Format v1 or v2?** New optional fields still decode from v1 tapes, and 0.4.0 ignores fields
   it doesn't know. Suggestion: stay on v1.
4. **Is a comparison a `DriftReport`?** Its words (before, after, flipped) assume time and two
   sides. **Decided (2026-12-24):** a separate report, `Comparison`, one row per case and one
   column per model, sharing the criterion and the tapes. Totals count only the cases every
   model answered, and a token total with an unknown part is unknown.
5. **Which latency figures?** The roadmap says p50/p95. With PickTwo's 12 cases, p95 is just the
   slowest one, and the first request of a process is much slower. **Decided (2026-12-24):**
   median and maximum, with the number of cases.
6. **What to do when a provider ignores greedy?** It happens with both packages (table above).
   Suggestion: only trust greedy for Apple's models, and let the caller declare it for others;
   treat the rest as randomly sampled. One answer per case is then weak evidence for a paid
   provider, which reopens "one sample or k?" from decision 0006.

## Suggested order

1. Done (2026-12-23): fix the lost tape (question 2), a bug in 0.4.0.
2. Done (2026-12-24, `Comparison`): compare the two models that exist already: PickTwo's `ondevice-` and `cloud-` tapes. No model,
   key or money needed. Their request keys match in 12 of 12 cases (checked 2026-12-23).
3. Done (2026-12-24): add input tokens and the model's name to the tape.
4. One paid provider, with a spending limit. Then the cost table.
