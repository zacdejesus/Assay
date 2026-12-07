# PickTwo

A small feature built the way many Foundation Models features are: give the model a numbered
list, get back two items that go together, each with three suggestions. Two domains:

- **Gym:** from the user's muscle groups, two for today's session, with 3 exercises each.
- **Meals:** from the ingredients at home, two of one cuisine, with 3 dishes each.

The example shows how to test it with Assay, and what testing it found.

## What you need

| To | You need |
|---|---|
| Replay everything (`swift test`) | macOS 27 and Xcode 27. No model, no network. Works in CI |
| Record the on-device tapes, run the experiment | A Mac with Apple Intelligence on |
| Record the Private Cloud Compute tapes | An account with the [Private Cloud Compute entitlement](https://developer.apple.com/private-cloud-compute) (if your app uses PCC, you have it) |

## Run it

```sh
swift test                                               # replays the tapes, about 0.1 s
ASSAY_CASSETTE=record swift test                         # records the on-device tapes again
PICKTWO_EXPERIMENT=1 swift test --filter "Experiment/gym"     # live experiment, a few minutes
PICKTWO_EXPERIMENT=1 swift test --filter "Experiment/meals"
PICKTWO_EXPERIMENT=1 swift test --filter "Experiment/gymDetails"
swift run --package-path ../.. assay drift Tests/PickTwoTests/__Cassettes__
swift run --package-path ../.. assay drift Tests/PickTwoTests/__Cassettes__/random-sampling
```

## What is in it

| | |
|---|---|
| `Sources/PickTwo/Domain.swift` | The two domains: categories, instructions, prompt |
| `Sources/PickTwo/Suggester.swift` | The feature: two schemas, two strategies, and the code around the model |
| `Sources/PickTwo/Cases.swift` | Twelve lists a user could have, shared by every test |
| `Sources/PickTwo/Criterion.swift` | What the feature promises, read back from a tape: the pass criterion of tests and drift |
| `Tests/PickTwoTests/TapeTests.swift` | The recommended setup from tapes: on-device, PCC, and random sampling |
| `Tests/PickTwoTests/EvaluationTests.swift` | The same as an Apple `Evaluation`, with code metrics |
| `Tests/PickTwoTests/CriterionTests.swift` | The criterion, and every older generation compared with the current tape |
| `Tests/PickTwoTests/Experiment.swift` | The live experiment below |
| `RecorderHost/` | A small signed app, for Mac and iOS, that records the PCC tapes and runs drift where `swift test` can't |
| `drift-reports/` | Drift reports from real runs, one folder per date |

The recommended setup: **code chooses the category, and the schema copies each item's name
before its suggestions.**

## What testing found

From one run on macOS 27.2.1 (on-device model assets `16.1000.0.13.103404`), 5 samples per case,
the app's random sampling (temperature 0.7). Your numbers will differ: sampling is random and
the model changes with OS updates. The procedure is what reproduces.

"Due category" is the one code picks from the history: the category of the least recently used
item that has a partner in the list.

| Gym (30 samples each) | Two picks | Coherent | Due category | Categories chosen |
|---|---|---|---|---|
| Label first, model chooses | 25 | 17/25 | 6 | push 15, legs 1, pull 1 |
| The same, table reversed in the instructions | 8 | 8/8 | 7 | legs 8 |
| Name first, model chooses | 25 | 16/25 | 5 | push 15, legs 1 |
| **Name first, code chooses** | **30** | **30/30** | **30** | pull 15, legs 10, push 5 |

| Meals (30 samples each) | Two picks | Coherent | Due category | Categories chosen |
|---|---|---|---|---|
| Label first, model chooses | 30 | 25/30 | 15 | italian 15, japanese 5, mexican 5 |
| The same, table reversed in the instructions | 30 | 30/30 | 15 | japanese 30 |
| Name first, model chooses | 30 | 25/30 | 15 | italian 15, mexican 5, japanese 5 |
| **Name first, code chooses** | **30** | **30/30** | **30** | japanese 15, mexican 10, italian 5 |

**1. The model takes the first category of the instructions, not the best one.** The
instructions list the categories as a table ("push: chest, shoulders, triceps; pull: …").
Whenever the first one had items, the model took it: push in gym, Italian in meals, whatever the
history said. Reversed, the table's new first category won instead (legs, Japanese). In gym it
then picked Legs twice, which leaves one pick. With no item of the first category, it took
another one and paired across categories (Back + Abs, Pasta + Miso).

**2. Deciding the category in code fixes it.** Code knows the categories and the history;
handed only the due category's items, the model did what it does well: two items and their
suggestions. 60/60 coherent and due, in both domains.

**3. Copying the name before the suggestions helps the suggestions, not the choice.** With code
choosing, gym exercises under the group they train went from 23/30 to 28/30
(`Experiment/gymDetails`, a keyword check). The typical miss was "Back Squats" under Back (7
samples, 2 with the name copied). It made no difference to which items were picked.

**4. A drift report on randomly sampled tapes is noise.** With the same model, minutes apart,
the 24 greedy requests came back unchanged and the 12 randomly sampled ones all changed. That's
why the tests record with greedy sampling, and why `random-sampling/` exists: to show the
difference. The report now lists those 12 apart, as "changed, randomly sampled", and
`--fail-on-change` ignores them.

## Recording Private Cloud Compute

PCC needs the `com.apple.developer.private-cloud-compute` entitlement, which `swift test` can't
have (Assay says so: `CassetteError.missingEntitlement`). `RecorderHost` is a Mac app with only
that entitlement. It records one tape per case into `Tests/PickTwoTests/__Cassettes__`, and
`swift test` replays them like the others. Details:
[recording-private-cloud-compute.md](../../docs/guides/recording-private-cloud-compute.md).

1. Create `RecorderHost/Local.xcconfig` (git-ignored) with your team and a bundle ID of yours:
   ```
   DEVELOPMENT_TEAM = ABCDE12345
   RECORDER_BUNDLE_ID = com.yourname.picktwo.recorder
   ```
2. Open `RecorderHost/RecorderHost.xcodeproj` once in Xcode: target RecorderHost, Signing &
   Capabilities, + Capability, **Private Cloud Compute**. This enables it on your App ID;
   `xcodebuild` can't.
3. Build and run:
   ```sh
   cd RecorderHost
   xcodebuild -scheme RecorderHost -destination 'platform=macOS' -derivedDataPath build \
     -allowProvisioningUpdates -allowProvisioningDeviceRegistration build
   build/Build/Products/Debug/RecorderHost.app/Contents/MacOS/RecorderHost
   ```
   The first build registers your Mac as a device in your account.

The PCC tapes record PCC's own model version (`instruct_server_v2` asset IDs, the server's
build): it can change on Apple's servers with no update on your Mac. In this run PCC answered
every case with a coherent pair of the due category; that's the recommended setup, so it says
little about PCC on its own.

## Drift on an iPhone

`swift test` can't run on a physical iPhone: a SwiftPM test target needs a host app there. So
`RecorderHost` also builds for iOS, carries the tapes in its bundle, and has a drift mode:

```
RecorderHost drift ondevice   # the on-device tapes, against this device's model
RecorderHost drift cloud      # the cloud- tapes, against Private Cloud Compute
RecorderHost drift … --update # the same, and keep the new answers (Mac only)
RecorderHost record ondevice  # record this device's own on-device tapes (iOS)
```

On a Mac, pass the same arguments to the binary above; it writes `drift-ondevice.md` or
`drift-cloud.md` to the current directory. On an iPhone or iPad (`<device>` is a name or
UDID from `xcrun devicectl list devices`, `<bundle id>` is your `RECORDER_BUNDLE_ID`):

```sh
cd RecorderHost
xcodebuild -scheme RecorderHost -destination 'platform=iOS,id=<device>' -derivedDataPath build \
  -allowProvisioningUpdates -allowProvisioningDeviceRegistration build
xcrun devicectl device install app --device <device> build/Build/Products/Debug-iphoneos/RecorderHost.app
xcrun devicectl device process launch --device <device> --console --terminate-existing <bundle id> drift ondevice
xcrun devicectl device copy from --device <device> --domain-type appDataContainer \
  --domain-identifier <bundle id> --source Documents/drift-ondevice.md --destination drift-ondevice.md
```

Launched with arguments, the app runs that job, prints it to the console and exits. Opened by
hand, it shows a button per job and the report on screen. The phone has to be unlocked. Without
arguments on iOS, recording writes the tapes to `Documents/__Cassettes__`; copy them off the
same way.

**First run, iPhone 15 Pro on iOS 27.2.1 (24B156), 2026-12-03:** the iPhone's on-device model is
not the Mac's. Its assets are `instruct_3b … 14.1000.0.13.103387` (no `generic_sparse` variant);
the Mac's tapes have `16.1000.0.13.103404`. All 24 on-device cases changed, and in all 24 the
model picked the same two items (4 only in lower case). What changed is the wording: longer
labels ("Push day: chest and shoulders" for "Push Training"), other suggestions, and 47% more
output tokens (2428 → 3568). A tape recorded on a Mac is a baseline for the Mac's model, not
for every device's: to see what an iOS update changes on an iPhone, record that iPhone's own
tapes first:

```sh
xcrun devicectl device process launch --device <device> --console --terminate-existing <bundle id> record ondevice
xcrun devicectl device copy from --device <device> --domain-type appDataContainer \
  --domain-identifier <bundle id> --source Documents/__Cassettes__/devices \
  --destination ../Tests/PickTwoTests/__Cassettes__/devices
```

They go to `__Cassettes__/devices/<model identifier>` (`iPhone16,1` for an iPhone 15 Pro), which
the app bundle carries after the next build. `drift ondevice` on that device then compares with
its own tapes, and says so; without them, it compares with the Mac's. `swift test` doesn't replay
them: they are a baseline for drift only. While a job runs, the app keeps the phone from
auto-locking (iOS would stop it halfway); unlock it to start.

**The iPhone 15 Pro's own tapes, 2026-12-07** (iOS 27.2.1, 24B156, `instruct_3b … 14.1000.0.13.103387`):
in `__Cassettes__/devices/iPhone16,1`, all passing the criterion. `drift ondevice` on the phone
right after: 12 unchanged ([ondevice-iphone.md](drift-reports/2026-12-07/ondevice-iphone.md)).
The next iOS update has a baseline of its own to compare with. Report: [drift-reports/2026-12-03/ondevice-iphone.md](drift-reports/2026-12-03/ondevice-iphone.md).

## Private Cloud Compute changed, with no OS update

On 2026-12-03, `RecorderHost drift cloud` found that the model behind Private Cloud Compute had
changed on Apple's servers since the `cloud-` tapes were recorded (2026-11-23):

| | Tapes (2026-11-23) | 2026-12-03 |
|---|---|---|
| Server build | `6B85` | `6C319.1` |
| `instruct_server_v2.base_zap` | `generic_11.3.0` | `generic_11.13.0` |
| `instruct_server_v2.fm_api` | `generic_11.170003.18` | `generic_11.230020.19` |

The OS didn't cause it. The same check from the Mac (macOS 27.2.1, 26B131, not updated since the
tapes) and from an iPhone 15 Pro (iOS 27.2.1, 24B156) got the same server build and the same 12
answers, word for word; the reports differ only in timing.

What changed, over the 12 cases:

- **The picks held in 11.** `gym-all-fresh` went from Chest + Triceps to Chest + Shoulders: both
  push, and that case has no history, so both are right.
- **The labels changed in all 12.** Title case ("Push day" → "Push Day"), the items named
  ("Legs day" → "Legs & Abs", "Japanese staples" → "Japanese Rice and Miso"), and "pair" dropped
  ("Mexican pair" → "Mexican").
- **Output tokens: 1214 → 1278 (+5%).**

For a feature that shows the label to users, that is a visible change nobody shipped. Nothing
in the app or the OS changed, and no test failed: the tapes still replay as recorded. Only
asking the model again shows it, and only a tape says what it answered before.

Reports: [cloud-iphone.md](drift-reports/2026-12-03/cloud-iphone.md),
[cloud-mac.md](drift-reports/2026-12-03/cloud-mac.md).

**With a pass criterion (2026-12-07).** Those reports had none, so all 12 cases were just
"changed". Drift now judges with `Criterion.passes`, the rule the tape tests use: two picks of the
offered list, of one category when code can place both, three suggestions each. Label and reason
aren't checked; that's what "changed" is for. Asked again on 2026-12-07, PCC was still on
`6C319.1` and gave the same answers word for word: **12 changed, all still passing, 0 flipped to
fail** ([cloud-mac.md](drift-reports/2026-12-07/cloud-mac.md)). The Mac's on-device model:
24 unchanged ([ondevice-mac.md](drift-reports/2026-12-07/ondevice-mac.md)).

Then the tapes were updated, keeping the old ones:

```sh
build/Build/Products/Debug/RecorderHost.app/Contents/MacOS/RecorderHost drift cloud --update
```

The `cloud-` tapes now hold `6C319.1`'s answers, and `6B85`'s are in
`__Cassettes__/generations/<tape>/6B85-bf042d88.json`. `CriterionTests` compares every generation
with the current tape, with no model, and fails if a case flipped to fail.
