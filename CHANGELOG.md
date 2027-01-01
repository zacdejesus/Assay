# Changelog

All notable changes to Assay are documented here. The format is loosely based on
[Keep a Changelog](https://keepachangelog.com), and the project aims to follow
[Semantic Versioning](https://semver.org).

## [Unreleased]

### Added
- Tapes store `inputTokens` and `cachedInputTokens` when the model reports them (needed to
  estimate cost). Both are optional, so the format stays v1 and older tapes still load.
- `modelName:` in `Cassette` and `Drift.check`: which model answered, stored in the tape and shown
  in reports (by default, the Swift type's name). It decides `modelChanged` only for models that
  report no `assetIDs`, and the report then says that a change behind a name can't be seen.
- `Comparison`: lines up several models' answers to the same requests, from their tapes, and
  reports passes, median and slowest time, and tokens, with a column per model (decision 0007).
  `Examples/PickTwo` compares the on-device model with Private Cloud Compute.

## [0.4.1] - 2027-01-01

### Changed
- The reasoning level is part of a request. Tapes recorded without one still match; a tape recorded
  with one has to be recorded again.
- `CassetteError` has a new case, `redactionNeeded`.

### Fixed
- `Drift.check` ignored the tape's `redact` hook: it compared redacted answers with raw ones, and with
  `update` it wrote the raw ones to the tape. It now takes `redact:`, and refuses a tape recorded with
  the hook if it isn't given. Tapes recorded before this don't say that they were redacted.
- A request with a reasoning level could be recorded but not replayed (the session said that the model
  doesn't support reasoning), and drift asked it again without the level.
- Drift asks with the normalized request, while the recorded answer was to the original. The report
  now says so (`askedDifferently`) instead of presenting the difference as the model's.
- Replacing a tape whose model reports no `assetIDs` lost the old answers. The old tape is now
  kept under `generations/`, named after a digest of its requests and answers.

## [0.4.0] - 2026-12-07

### Added
- `Examples/PickTwo`: a pass criterion for drift (`Criterion.passes`), the same rule as the tape
  tests (two picks of the offered list, of one category, three suggestions each). Wording is not
  checked, so a reworded answer is "changed", and a broken one "flipped to fail".
- `RecorderHost drift … --update` (Mac): keeps the new answers, and the old tapes under
  `generations/` when the model changed. `RecorderHost record ondevice` (iOS) records a device's
  own on-device tapes into `__Cassettes__/devices/<model identifier>`, which `drift ondevice` on
  that device then uses instead of the Mac's.
- The iPhone 15 Pro's own on-device tapes (`devices/iPhone16,1`, iOS 27.2.1): a baseline for the
  next iOS update. RecorderHost keeps the phone from auto-locking while a job runs.
- PickTwo's PCC tapes now hold `6C319.1`'s answers; `6B85`'s are kept under `generations/`, and a
  test compares every older generation with the current tape (12 changed, 0 flipped to fail).

### Fixed
- A generation from Private Cloud Compute, whose provenance has only a server build ("6B85"),
  was archived as `unknown-<digest>.json`; it is now `6B85-<digest>.json`.

_M4 (drift) is complete: it caught a real model change in Private Cloud Compute and judges it
with a pass criterion. The core (M0–M4) is done._

## [0.3.0] - 2026-12-04

### Added
- Project foundation: README, MIT license, `.gitignore`, and the AI working
  agreement (`CLAUDE.md`).
- Roadmap v2, the positioning decision (0001) and a prior-art snapshot.
- `Package.swift` (OS 27+, decision 0002) and the M0 spike: Experiments A and B as
  characterization tests, with findings in `docs/notes/`.
- Experiment C: greedy and fixed-seed sampling are repeatable on the on-device model;
  `assetIDs` and `jsonString` need normalising before comparison.
- Model canary test, baseline recording and comparison (`Baselines/`), and `scripts/test.sh`.
- `FakeModel`: a scripted `LanguageModel` for unit tests, with text, chunked, JSON and failing
  responses, simulated latency, a per-request closure and a call log (decision 0003).
- CI: unit tests on GitHub Actions, on a runner without Apple Intelligence.
- `AvailabilityScript`: a scripted sequence of `SystemLanguageModel.Availability` values for
  testing fallback screens and transitions, without importing Assay in app code (decision 0004).
- Example app `Examples/TokenSpeed`: tokens per second of the on-device model, with a fallback
  screen tested through `AvailabilityScript` and measuring tested through `FakeModel`.
- `Cassette`: records a model's answers to `__Cassettes__/<name>.json` and replays them
  without the model. Matches by request, fails loudly on a mismatch, never records in CI,
  stores provenance (decision 0005). Tape format v1: text and structured output.
- A tape recorded from the on-device model, replayed in CI (`RecordedTapeTests`).
- Apple's `Evaluations` from tapes: an evaluation with a model judge runs under `swift test`
  with no live model, and a tampered tape makes it fail. Guide in `docs/guides/`.
- Drift report: `Drift.check` asks the current model a tape's requests again and classifies
  each case; `Drift.compare` compares two tapes; the `assay` command prints a Markdown report.
  Tapes replaced by a different model's answers are kept under `generations/` (decision 0006).
- `CassetteError.missingEntitlement`: recording from Private Cloud Compute in a process without
  its entitlement (`swift test`, command-line tools) now says so and what to do, instead of an
  unnamed `LanguageModelError`. Guide in `docs/guides/recording-private-cloud-compute.md`.
- `Examples/PickTwo`: a pick-two-items feature in two domains (gym, meals), tested from tapes
  (on-device and Private Cloud Compute), as an Apple `Evaluation`, with drift and a live
  experiment; `RecorderHost`, a signed Mac app that records the PCC tapes.
- Drift: a different answer to a request recorded with random sampling and no seed is
  "changed, randomly sampled" instead of "changed", is listed last, and doesn't make
  `--fail-on-change` fail. With a pass criterion, flips stay flips. The report says how many
  cases were randomly sampled.

### Changed
- README rewritten to match roadmap v2.
- Experiment A: an empty response throws `LanguageModelError.unsupportedTranscriptContent`
  since macOS 27.2 (was `GeneratedContent.ParsingError`).

_M1, M2 (cassettes) and M3 (Evaluations) are complete. M4 (drift) works and waits for a real
model change._
