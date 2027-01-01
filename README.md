# Assay 🧪

[![Tests](https://github.com/zacdejesus/Assay/actions/workflows/tests.yml/badge.svg)](https://github.com/zacdejesus/Assay/actions/workflows/tests.yml)

**The memory and regression detector for Apple's language models.**

Apple updates its on-device model without asking you, and only one version lives on a device
at a time. If your AI feature gets worse after an update, the old behaviour is gone, unless
someone recorded it.

Assay records what the model answered, replays it offline, and tells you what changed.

**On 2026-12-03 it caught Apple changing the model behind Private Cloud Compute, with no OS
update.** The tapes of [Examples/PickTwo](Examples/PickTwo) were recorded on 2026-11-23; asked
again ten days later, from a Mac that hadn't been updated and from an iPhone, the same 12
requests got answers from a new server build:

| | Recorded 2026-11-23 | Asked again 2026-12-03 |
|---|---|---|
| PCC server build | `6B85` | `6C319.1` |
| `instruct_server_v2.fm_api` asset | `generic_11.170003.18` | `generic_11.230020.19` |
| Same two items picked | | 11 of 12 (the 12th: another right answer) |
| Label shown to the user changed | | 12 of 12 ("Pull day" → "Pull Day", "Legs day" → "Legs & Abs") |

No test failed and nothing in the app or the OS changed: the tapes still replay as recorded. Only
asking the model again shows the change, and only a tape says what it answered before. The
reports and what they mean: [Examples/PickTwo](Examples/PickTwo#private-cloud-compute-changed-with-no-os-update).

## Install

Swift Package Manager, OS 27 and Xcode 27:

```swift
.package(url: "https://github.com/zacdejesus/Assay.git", from: "0.4.1")
```

Add `Assay` to your test target only: the app itself never imports it.

## Does it fit your app?

Only if the app calls its model through Apple's `FoundationModels`, on OS 27 or later. An app
that calls a provider's HTTP API needs an HTTP recorder instead.

For a chat, it covers part of the job:

| | |
|---|---|
| Logic, errors and "model unavailable" screens | Yes: `FakeModel`, `AvailabilityScript` |
| Conversations of several turns | Recorded and replayed: the earlier turns are part of each request. Drift asks each turn again with the earlier turns **as recorded**, so it doesn't show where a whole conversation would go |
| Streaming | The answer arrives in one piece, recording or replaying, so a tape doesn't test a UI that grows with the text |
| Tools and attachments | Not with a `Cassette`: the request throws `CassetteError.unsupported`. `FakeModel` can't script tool calls |
| How good an answer is | Use Apple's `Evaluations`, which [runs from tapes](#apples-evaluations-in-ci). Drift takes only a pass/fail closure |

## The problem

You ship a feature built on Apple's `FoundationModels`. Then:

- **The model changes under you.** Apple ships new on-device model assets with its OS updates,
  with version numbers of their own, separate from the OS build. Private Cloud Compute's model
  changes on Apple's servers, with no update at all. Nothing tells you that your prompts now
  behave differently.
- **Each device has its own model.** An iPhone 15 Pro on iOS 27.2.1 runs different on-device
  assets than an M4 Mac on macOS 27.2.1, and answers the same requests differently. What you
  check on your Mac isn't what your users' phones run.
- **Tests that call the real model are slow and non-deterministic**, and they only run on a
  machine with Apple Intelligence.
- **Apple's `Evaluations` framework needs a live model**, so the same limits apply to your evals.

## The design

- **Cassettes.** Record the real model's answers once, with provenance (OS build, model asset
  IDs, generation options). Commit the tape. Replay it deterministically anywhere, CI included.
- **Drift report.** When the model may have changed, ask it the tapes' requests again and
  compare: "37 unchanged, 3 flipped to fail, 1 flipped to pass", with the before and after.
- **On top of Apple's frameworks, not instead of them.** Assay builds on the `LanguageModel`
  protocol (OS 27) and feeds Apple's `Evaluations`. It doesn't bring its own provider
  abstraction, matchers or judge.

The reasoning is in [docs/decisions/0001-positioning.md](docs/decisions/0001-positioning.md).

## FakeModel

A scripted model that backs a real `LanguageModelSession`, for unit tests that run in
milliseconds without Apple Intelligence.

```swift
import Assay

let model = FakeModel("Boil water.", "Add pasta.")
let session = LanguageModelSession(model: model)

let first = try await session.respond(to: "Step one?")   // "Boil water."

#expect(model.calls.count == 1)
#expect(model.calls[0].prompt == "Step one?")
```

Responses are used once each, in order; a call after the last one fails with a message that
says so. It also scripts JSON for `@Generable` types, errors and latency. Design notes:
[docs/decisions/0003-fakemodel-api.md](docs/decisions/0003-fakemodel-api.md).

## AvailabilityScript

Tests the screens an app shows when the model can't be used. The app reads availability through
a closure of its own, written with Apple's type, so Assay never ships in the app:

```swift
// App
var availability: () -> SystemLanguageModel.Availability = {
    SystemLanguageModel.default.availability
}

// Test
let script = AvailabilityScript(.unavailable(.modelNotReady), .available)
viewModel.availability = script.next
// First read: still downloading. Every read after that: available.
```

Design notes:
[docs/decisions/0004-availability-simulation.md](docs/decisions/0004-availability-simulation.md).

## Cassette

Records what the real model answers into a file next to the test, and replays it from there:
no model, no Apple Intelligence, the same answer every time, in CI too.

```swift
@Test func capital() async throws {
    let cassette = try Cassette("capital")
    let session = LanguageModelSession(model: cassette.model)

    let response = try await session.respond(to: "What is the capital of France?")
    #expect(response.content.contains("Paris"))
}
```

- **First run:** calls the model and writes `__Cassettes__/capital.json`. Commit it.
- **Every run after:** reads the file. A request that isn't on the tape fails and shows the
  closest recording; replay never falls back to the model.
- **Record again:** `ASSAY_CASSETTE=record swift test`. In CI nothing is ever recorded.
- **Sampling:** records with greedy sampling unless the test chooses a mode. That makes an answer
  repeatable, but it isn't always the one a user with default sampling sees.
- **Provenance:** each answer is stored with the model assets and system version that
  produced it. A tape is a snapshot of one model, and says which.

In `Package.swift`, add `exclude: ["__Cassettes__"]` to the test target, and create the folder
(`mkdir Tests/MyTests/__Cassettes__`): until it exists, SwiftPM warns "Invalid Exclude". Design
notes: [docs/decisions/0005-cassette.md](docs/decisions/0005-cassette.md).

### What a tape stores, and private data

A tape is a plain JSON file meant to be committed. It holds the instructions, the earlier turns,
the prompt and the answer **as they are**, plus the Mac's hardware model. Two hooks change that:

```swift
let cassette = try Cassette(
    "support-chat",
    normalize: { $0.prompt = $0.prompt.replacing(/\S+@\S+/, with: "<email>") },  // the request
    redact: { $0.replacing(/\S+@\S+/, with: "<email>") }                          // the answer
)
```

- `redact` only sees the answer. Private data in a prompt needs `normalize`, which can also change
  `instructions` and `history`.
- While recording, the model still receives the original request.
- Pass the same `redact:` to `Drift.check`. A tape recorded with it fails without it, so the `assay`
  command can't check that tape. **Tapes from 0.4.0 or older don't say they were redacted**, and
  0.4.0 itself ignores the hook in drift: don't use `--update` there on a redacted tape.
- Drift asks with the stored, normalized request. The report marks the cases where the recorded
  answer was to the original one.

### From an Xcode project

The examples here use `swift test`. With `xcodebuild`, environment variables reach the tests only
with the `TEST_RUNNER_` prefix (recording this way was checked on 2027-01-01, in the simulator):

```sh
TEST_RUNNER_ASSAY_CASSETTE=record xcodebuild test -scheme MyApp -destination '…'
TEST_RUNNER_CI=1 xcodebuild test -scheme MyApp -destination '…'   # in CI: nothing is recorded
```

Tapes are read and written next to the test's source file, a path on the Mac. A test on a physical
iPhone can't reach it: pass `directory:` with a place the test can use. To record Private Cloud
Compute from your app's tests, see
[docs/guides/recording-private-cloud-compute.md](docs/guides/recording-private-cloud-compute.md).

## Apple's Evaluations, in CI

Apple's `Evaluations` framework needs a live model, for the answers and for a model judge.
Both accept a cassette's model, so an evaluation recorded on a Mac runs in CI from tapes, in
about a hundredth of a second:

```swift
let subject = try Cassette("evaluation-capitals")
let judge = try Cassette("evaluation-capitals-judge")
let result = try await CapitalsEvaluation(model: subject.model, judge: judge.model).run()
```

Guide: [docs/guides/evaluations-in-ci.md](docs/guides/evaluations-in-ci.md).

## Drift report

After an OS update, or whenever the model may have changed, ask it everything the tapes hold
and see what changed:

```sh
swift run assay drift Tests/MyTests/__Cassettes__ --report drift.md
```

```
**41 cases: 37 unchanged, 1 changed, 3 flipped to fail.**
```

With a pass criterion, from a test:

```swift
let report = try await Drift.check(tape: cassette.url) { request, answer in
    answer.contains("Paris")
}
#expect(report.count(.flippedToFail) == 0, "\(report.markdown())")
```

The report shows the before and after of every case that isn't unchanged, and says whether
the model assets actually differ. Requests recorded with random sampling and no seed are listed
apart ("changed, randomly sampled") and don't count as changes: the same model answers them
differently every time. `--update` keeps the new answers and moves the old tape to
`generations/`. Design notes: [docs/decisions/0006-drift.md](docs/decisions/0006-drift.md).

**Private Cloud Compute and other devices.** The `assay` command asks the on-device model of
the Mac it runs on. Private Cloud Compute needs a signed app with its entitlement, and an iPhone
can't run `swift test`, so [Examples/PickTwo](Examples/PickTwo) has `RecorderHost`: a small
signed app for Mac and iOS that records PCC tapes and runs `drift ondevice` or `drift cloud`
where it is installed. That's how the PCC change above was found.

So far: macOS 27.2 → 27.2.1 kept the Mac's on-device model (9 of 9 unchanged); PCC changed
between 2026-11-23 and 2026-12-03; the iPhone's on-device model isn't the Mac's, so a tape
recorded on a Mac is a baseline for the Mac only.

## What it builds on

Before anything else, a spike (M0) checked that the plan works with public API. Three answers,
all with tests or SDK evidence in [docs/notes/foundationmodels.md](docs/notes/foundationmodels.md).

1. **A fake model can back a real session.** A custom `LanguageModel` drives a real
   `LanguageModelSession` in a plain unit test, in about a millisecond. That is the replay
   engine.
2. **You can wrap the real model, but you can't read it there.** A custom executor can
   forward to `SystemLanguageModel`'s executor, but the events it streams are opaque. So
   recording happens at the session level, from `session.transcript`, and replay happens at
   the executor level.
3. **The model has its own version, separate from the OS.** `Transcript.Response.assetIDs`
   names the model assets that produced an answer, and they carry their own version numbers.
   Provenance has to store those, not only the OS build.

The experiments stay in the repo as characterization tests: if a new OS changes the behaviour
Assay depends on, the failing test names the assumption that broke.

## Examples

[Examples/TokenSpeed](Examples/TokenSpeed): an iOS and macOS app that shows how many tokens
per second the on-device model generates, with a fallback screen when the model can't be used.
The app doesn't import Assay; its tests do, and they run in a tenth of a second without
Apple Intelligence.

[Examples/PickTwo](Examples/PickTwo): a feature that asks the model to pick two items that go
together, in two domains (gym, meals), tested with tapes, an Apple `Evaluation`, drift and a live
experiment, on-device and on Private Cloud Compute. The experiment found that the model takes
the first category its instructions list, whatever the user's history, and what fixed it. Its
drift reports, from a Mac and an iPhone, are where the PCC change was found.

## Roadmap

| Milestone | What | Status |
|---|---|---|
| M0 | Spike: can I plug into Apple's protocol at all? | ✅ done |
| M1 | `FakeModel` and availability simulation (v0.1) | ✅ done |
| M2 | Cassette: record once, replay with provenance (v0.2) | ✅ done: text and structured output, on-device and Private Cloud Compute |
| M3 | Bridge to Apple's `Evaluations`, offline (v0.3) | ✅ done: an evaluation with a judge runs from tapes in CI |
| M4 | Drift report (v0.4) | done: caught a real model change (Private Cloud Compute, 2026-12-03), judged with a pass criterion |
| M5 | Neutral comparison: on-device, Private Cloud Compute, cloud models (v0.5) | in progress, not released |

Details, risks and "done when" for each: [docs/roadmap.md](docs/roadmap.md).
Who else works in this space: [docs/prior-art.md](docs/prior-art.md).

## Run the experiments

Needs macOS 27 and Xcode 27.

```sh
scripts/test.sh          # unit tests: fake model, no live model used
scripts/test.sh live     # everything, including the tests that call the real model
scripts/test.sh greedy   # Experiment C: is greedy sampling repeatable?
```

The live modes need Apple Intelligence. All modes, and what to do before and after an OS
update, are in [docs/notes/environment.md](docs/notes/environment.md).

## What Assay is not

- Not a provider abstraction. That is Apple's `LanguageModel` protocol.
- Not matchers, an LLM judge or an eval runner. That is Apple's `Evaluations`.
- Not a hosted dashboard or a prompt manager.

## How this is built

I make the design decisions and review every line. AI assistance is used for spikes,
implementation and documentation; the decisions and their reasons are written down in
[docs/decisions](docs/decisions).

## License

[MIT](LICENSE).
