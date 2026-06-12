# Slumber Cult — Phase 2 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add the four remaining spec features to Slumber Cult: threshold-triggered sleep-talk/snore recording ("Night Whispers"), the 14-day sleep-debt gauge ("Debt to the Void"), the rhythm-consistency timeline with stability rating ("The Rhythm of the Deep"), and the bundled-markdown article library ("The Codex").

**Architecture:** Extends the Phase 1 layered app. New game math (sleep debt, circadian stability, disturbance penalty, clip-trigger state machine, storage policy) is pure Dart in `lib/domain/` with exhaustive unit tests. Mic capture is isolated behind a `MicMonitor` interface so the orchestration (`NightWhispersService`) is fully testable with a fake. The database migrates to schema v2 (recordings + article state). Articles are runtime-enumerated markdown assets — adding one requires no code change.

**Tech Stack:** Everything from Phase 1, plus `record` (PCM mic streaming), `flutter_markdown` (article rendering), `path_provider` (clip storage directory).

**Spec:** `docs/superpowers/specs/2026-06-11-slumber-cult-design.md` §§2.1 (disturbance penalty), 4, 5, 6, 7.

---

## Prerequisite

**The Phase 1 plan (`docs/superpowers/plans/2026-06-11-slumber-cult-phase-1.md`) must be fully executed first.** This plan modifies files Phase 1 creates (`sleep_score_engine.dart`, `session_service.dart`, `database.dart`, `stats_data.dart`, `stats_screen.dart`, `morning_summary_screen.dart`, `pre_sleep_sheet.dart`, `sleeping_screen.dart`, `wake_screen.dart`, `settings_screen.dart`, `library_screen.dart`, `providers.dart`, and their tests) and relies on its exact type signatures. Verify before starting:

```powershell
flutter test
```
Expected: `All tests passed!` on the completed Phase 1 codebase.

## Conventions

Same as Phase 1: project root `C:\Users\Darre\Downloads\sleepmaxxing`, package `slumber_cult`, "Expected: FAIL" before implementation usually means a compilation error, commit per task, never `git add -A` (the stray file `a` belongs to the user).

## Decisions this plan makes where the spec was silent

1. **Disturbance penalty: 2 points per detected event, capped at −10** (5+ events hit the cap). The penalty also applies on cold-start nights — it measures sleep quality, not rhythm, so the "duration-only" cold-start rule doesn't exempt it. (`ScoreBreakdown.total` already subtracts the penalty and floors at 0.)
2. **One event = one recorded clip**, whether the user later keeps or deletes it — the penalty counts what happened during the night.
3. **Clip capture is stream-based:** the mic PCM stream is monitored in memory (nothing touches disk while quiet — honoring "no continuous recording"); amplitude ≥ −18 dBFS triggers a clip; a clip ends after 5 s of continuous quiet or at 30 s, whichever comes first; max 20 clips per night.
4. **Storage cap (default 200 MB) applies to the total size of all clips; only unkept clips are auto-deleted, oldest first.** Kept clips are never auto-deleted, even if kept clips alone exceed the cap.
5. **Debt window:** nights whose experienced wake date falls within the last 14 days; only scored nights contribute; missing nights add nothing (cozy, not cruel); each night uses its own stored `goalMinutes` (historically accurate if the goal changes).
6. **Stability rating:** mean circular deviation of the last ≤14 scored bedtimes from their circular mean — ≤45 min Steady, ≤90 min Drifting, otherwise Chaotic. Fewer than 5 scored nights → no rating yet ("The Deep is still listening").
7. **Waveform previews** are the per-second dBFS samples captured during the clip, stored as a JSON array on the recording row and drawn as bars.
8. **Articles are enumerated at runtime** from the Flutter `AssetManifest` — adding an article = dropping a `.md` file in `assets/articles/`. Frontmatter keys: `title`, `category`, `readingTime` (minutes), `order`. Four starter articles ship with the app as replaceable placeholders for the user's own writing.
9. **"Studied" is marked when an article is opened** (simplest honest signal).
10. **Schema v2 migration** adds `recordings` and `article_states`; `recordings.sessionId` references sessions by convention (FK not enforced — avoids SQLite pragma coupling).
11. **Clips are 16 kHz mono WAV** (≈0.9 MB per 30 s clip; the 200 MB default cap holds ≈220 clips).

## File structure (new and modified)

```
lib/
  domain/
    sleep_debt_calculator.dart       NEW   rolling 14-day debt (spec §4.2)
    circadian_stability.dart         NEW   Steady/Drifting/Chaotic rating (spec §4.3)
    audio_levels.dart                NEW   PCM16 -> dBFS (pure)
    clip_trigger.dart                NEW   threshold/30s/quiet-stop state machine (spec §4.1)
    storage_policy.dart              NEW   cap enforcement: which clips to delete
    sleep_score_engine.dart          MOD   + disturbanceEvents parameter (spec §2.1)
    entities/
      recording.dart                 NEW   Recording entity
      article.dart                   NEW   Article entity
  data/
    database.dart                    MOD   schema v2: Recordings, ArticleStates + migration
    article_loader.dart              NEW   frontmatter parser + asset enumeration
    repositories/
      recording_repository.dart      NEW   recordings CRUD
      article_repository.dart        NEW   studied-state persistence
      settings_repository.dart       MOD   + recordingEnabled, storageCapMb
  application/
    mic_monitor.dart                 NEW   MicMonitor interface + record-pkg impl + ClipResult
    wav_writer.dart                  NEW   PCM16 -> WAV file
    night_whispers_service.dart      NEW   orchestrates monitor + trigger + repo + cap
    session_service.dart             MOD   clip count -> penalty; recordings in MorningResult
    stats_data.dart                  MOD   + debtMinutes, stability
    providers.dart                   MOD   + new repos/services/article providers
  ui/
    sleep/night_whispers_section.dart NEW  morning-summary clip list (play/keep/delete)
    sleep/pre_sleep_sheet.dart       MOD   Night Whispers toggle + start monitoring
    sleep/sleeping_screen.dart       MOD   stop monitoring on wake
    sleep/morning_summary_screen.dart MOD  + penalty row + clips section
    alarm/wake_screen.dart           MOD   stop monitoring on dismiss
    stats/debt_gauge.dart            NEW   "Debt to the Void" gauge
    stats/circadian_timeline.dart    NEW   bed->wake rows + stability chip
    stats/stats_screen.dart          MOD   + two new cards + chip
    library/library_screen.dart      MOD   placeholder -> the Codex
    library/article_screen.dart      NEW   markdown reader, marks studied
    settings/settings_screen.dart    MOD   + Night Whispers section
    router.dart                      MOD   + /article route
assets/articles/*.md                 NEW   4 starter articles
android/.../AndroidManifest.xml      MOD   RECORD_AUDIO permission
ios/Runner/Info.plist                MOD   NSMicrophoneUsageDescription
docs/manual-testing/night-whispers-checklist.md  NEW
test/                                mirrors the above
```

---

### Task 1: Dependencies and platform permissions

**Files:**
- Modify: `pubspec.yaml` (via `flutter pub add`)
- Modify: `android/app/src/main/AndroidManifest.xml`
- Modify: `ios/Runner/Info.plist`

- [ ] **Step 1: Verify the Phase 1 baseline is green**

Run: `flutter test`
Expected: `All tests passed!` — do not proceed otherwise.

- [ ] **Step 2: Add dependencies**

Run:
```powershell
flutter pub add record flutter_markdown path_provider
```
Expected: `Changed N dependencies!`

- [ ] **Step 3: Add the mic permission on both platforms**

In `android/app/src/main/AndroidManifest.xml`, with the other `<uses-permission>` entries:

```xml
    <uses-permission android:name="android.permission.RECORD_AUDIO" />
```

In `ios/Runner/Info.plist`, inside the top-level `<dict>`:

```xml
    <key>NSMicrophoneUsageDescription</key>
    <string>Slumber Cult listens for snoring and sleep talking during night sessions, only while Night Whispers is enabled. Audio never leaves your device.</string>
```

- [ ] **Step 4: Verify the project still analyzes**

Run: `flutter analyze`
Expected: `No issues found!`

- [ ] **Step 5: Commit**

```powershell
git add pubspec.yaml pubspec.lock android/app/src/main/AndroidManifest.xml ios/Runner/Info.plist
git commit -m "chore: add Phase 2 dependencies and mic permissions"
```

---

### Task 2: Disturbance penalty in SleepScoreEngine

**Files:**
- Modify: `lib/domain/sleep_score_engine.dart`
- Test: `test/domain/sleep_score_engine_test.dart` (extend)

Spec §2.1: up to −10, applied per detected event, score floors at 0. Decision #1: 2 points per event; applies on cold-start nights too.

- [ ] **Step 1: Write the failing tests**

Append inside `main()` in `test/domain/sleep_score_engine_test.dart`:

```dart
  group('disturbance penalty', () {
    test('2 points per event', () {
      final b = engine.score(
          actualMinutes: 480,
          goalMinutes: 480,
          bedtimeMinuteOfDay: 1380,
          previousBedtimes: steady,
          disturbanceEvents: 1);
      expect(b.disturbancePenalty, 2);
      expect(b.total, 98);
    });

    test('caps at 10 points', () {
      final b = engine.score(
          actualMinutes: 480,
          goalMinutes: 480,
          bedtimeMinuteOfDay: 1380,
          previousBedtimes: steady,
          disturbanceEvents: 8);
      expect(b.disturbancePenalty, 10);
      expect(b.total, 90);
    });

    test('score floors at 0', () {
      final b = engine.score(
          actualMinutes: 30,
          goalMinutes: 480,
          bedtimeMinuteOfDay: 720, // 3h+ off the rolling average
          previousBedtimes: steady,
          disturbanceEvents: 5);
      expect(b.total, 0);
    });

    test('applies on cold-start nights too', () {
      final b = engine.score(
          actualMinutes: 480,
          goalMinutes: 480,
          bedtimeMinuteOfDay: 1380,
          previousBedtimes: [],
          disturbanceEvents: 3);
      expect(b.coldStart, isTrue);
      expect(b.disturbancePenalty, 6);
      expect(b.total, 94);
    });

    test('defaults to zero events (Phase 1 behavior unchanged)', () {
      final b = engine.score(
          actualMinutes: 480,
          goalMinutes: 480,
          bedtimeMinuteOfDay: 1380,
          previousBedtimes: steady);
      expect(b.disturbancePenalty, 0);
    });
  });
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `flutter test test/domain/sleep_score_engine_test.dart`
Expected: FAIL — no named parameter `disturbanceEvents`.

- [ ] **Step 3: Implement**

In `lib/domain/sleep_score_engine.dart`, add `import 'dart:math';` at the top, add two constants to the class:

```dart
  static const penaltyPerEvent = 2;
  static const maxDisturbancePenalty = 10;
```

and replace the `score` method with:

```dart
  /// [previousBedtimes] are minute-of-day bedtimes of previously *scored*
  /// nights, most recent first. Only the first [rollingWindow] are used.
  /// [disturbanceEvents] is the number of Night Whispers clips recorded
  /// during the night (Phase 2); 0 keeps Phase 1 behavior.
  ScoreBreakdown score({
    required int actualMinutes,
    required int goalMinutes,
    required int bedtimeMinuteOfDay,
    required List<int> previousBedtimes,
    int disturbanceEvents = 0,
  }) {
    final durationRatio = (actualMinutes / goalMinutes).clamp(0.0, 1.0);
    final penalty =
        min(disturbanceEvents * penaltyPerEvent, maxDisturbancePenalty);

    if (previousBedtimes.length < coldStartNights) {
      return ScoreBreakdown(
        durationPoints: (durationRatio * 100).round(),
        consistencyPoints: 0,
        disturbancePenalty: penalty,
        coldStart: true,
      );
    }

    final durationPoints = (durationRatio * 60).round();
    final avg = circularMeanMinuteOfDay(
        previousBedtimes.take(rollingWindow).toList());
    final dev = circularDistanceMinutes(bedtimeMinuteOfDay, avg);

    final int consistencyPoints;
    if (dev <= consistencyFullWindowMin) {
      consistencyPoints = 40;
    } else if (dev >= consistencyZeroAtMin) {
      consistencyPoints = 0;
    } else {
      consistencyPoints = (40 *
              (consistencyZeroAtMin - dev) /
              (consistencyZeroAtMin - consistencyFullWindowMin))
          .round();
    }

    return ScoreBreakdown(
      durationPoints: durationPoints,
      consistencyPoints: consistencyPoints,
      disturbancePenalty: penalty,
    );
  }
```

- [ ] **Step 4: Run tests to verify they pass**

Run: `flutter test test/domain/sleep_score_engine_test.dart`
Expected: `All tests passed!`

- [ ] **Step 5: Commit**

```powershell
git add lib/domain/sleep_score_engine.dart test/domain/sleep_score_engine_test.dart
git commit -m "feat: add disturbance penalty to SleepScoreEngine"
```

---

### Task 3: SleepDebtCalculator

**Files:**
- Create: `lib/domain/sleep_debt_calculator.dart`
- Test: `test/domain/sleep_debt_calculator_test.dart`

Spec §4.2: rolling 14-day sum of nightly `max(goal − actual, 0)`. Decision #5 applies.

- [ ] **Step 1: Write the failing tests**

```dart
// test/domain/sleep_debt_calculator_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:slumber_cult/domain/entities/score_breakdown.dart';
import 'package:slumber_cult/domain/entities/sleep_session.dart';
import 'package:slumber_cult/domain/sleep_debt_calculator.dart';

SleepSession night(DateTime startUtc,
        {int hours = 8, int goal = 480, int? score = 80}) =>
    SleepSession(
      startUtc: startUtc,
      endUtc: startUtc.add(Duration(hours: hours)),
      localOffsetMin: 0,
      type: SessionType.night,
      goalMinutes: goal,
      score: score,
      breakdown: score == null
          ? null
          : const ScoreBreakdown(durationPoints: 50, consistencyPoints: 20),
    );

void main() {
  const calc = SleepDebtCalculator();
  final now = DateTime(2026, 6, 11, 9, 0);

  test('a night at goal adds no debt', () {
    final debt =
        calc.debtMinutes(sessions: [night(DateTime.utc(2026, 6, 9, 22))], now: now);
    expect(debt, 0);
  });

  test('shortfalls accumulate across the window', () {
    final debt = calc.debtMinutes(sessions: [
      night(DateTime.utc(2026, 6, 8, 22), hours: 6), // 120 short
      night(DateTime.utc(2026, 6, 9, 22), hours: 7), // 60 short
    ], now: now);
    expect(debt, 180);
  });

  test('oversleeping never produces negative debt', () {
    final debt = calc.debtMinutes(
        sessions: [night(DateTime.utc(2026, 6, 9, 22), hours: 10)], now: now);
    expect(debt, 0);
  });

  test('nights older than 14 days are excluded', () {
    final debt = calc.debtMinutes(
        sessions: [night(DateTime.utc(2026, 5, 20, 22), hours: 4)], now: now);
    expect(debt, 0);
  });

  test('naps and unscored nights are excluded', () {
    final nap = SleepSession(
      startUtc: DateTime.utc(2026, 6, 10, 13),
      endUtc: DateTime.utc(2026, 6, 10, 13, 30),
      localOffsetMin: 0,
      type: SessionType.nap,
      goalMinutes: 480,
    );
    final unscored = night(DateTime.utc(2026, 6, 9, 22), hours: 2, score: null);
    expect(calc.debtMinutes(sessions: [nap, unscored], now: now), 0);
  });

  test('each night uses its own stored goal', () {
    final debt = calc.debtMinutes(
        sessions: [night(DateTime.utc(2026, 6, 9, 22), hours: 8, goal: 540)],
        now: now);
    expect(debt, 60); // 9h goal, 8h slept
  });
}
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `flutter test test/domain/sleep_debt_calculator_test.dart`
Expected: FAIL — `SleepDebtCalculator` not defined.

- [ ] **Step 3: Implement**

```dart
// lib/domain/sleep_debt_calculator.dart
import 'entities/sleep_session.dart';

class SleepDebtCalculator {
  static const windowDays = 14;

  const SleepDebtCalculator();

  /// Rolling sum of nightly max(goal - actual, 0) in minutes, over nights
  /// whose experienced wake date falls within the last [windowDays] days.
  /// Only scored nights contribute; naps and missing nights add nothing.
  /// [now] is the device's local now.
  int debtMinutes({
    required List<SleepSession> sessions,
    required DateTime now,
  }) {
    final today = DateTime(now.year, now.month, now.day);
    var debt = 0;
    for (final s in sessions) {
      if (s.type != SessionType.night || s.score == null) continue;
      final end = s.experiencedEnd;
      if (end == null) continue;
      // Compare by calendar date components (flag-free).
      final endDay = DateTime(end.year, end.month, end.day);
      if (today.difference(endDay).inDays >= windowDays) continue;
      final shortfall = s.goalMinutes - (s.durationMinutes ?? 0);
      if (shortfall > 0) debt += shortfall;
    }
    return debt;
  }
}
```

- [ ] **Step 4: Run tests to verify they pass**

Run: `flutter test test/domain/sleep_debt_calculator_test.dart`
Expected: `All tests passed!`

- [ ] **Step 5: Commit**

```powershell
git add lib/domain/sleep_debt_calculator.dart test/domain/sleep_debt_calculator_test.dart
git commit -m "feat: add SleepDebtCalculator (rolling 14-day debt)"
```

---

### Task 4: CircadianStability

**Files:**
- Create: `lib/domain/circadian_stability.dart`
- Test: `test/domain/circadian_stability_test.dart`

Spec §4.3: Steady/Drifting/Chaotic derived from the same bedtime-deviation data that feeds the score's consistency component (it reuses the Phase 1 circular helpers). Decision #6 sets the thresholds.

- [ ] **Step 1: Write the failing tests**

```dart
// test/domain/circadian_stability_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:slumber_cult/domain/circadian_stability.dart';

void main() {
  const stability = CircadianStability();

  test('fewer than 5 nights gives no rating yet', () {
    expect(stability.rate([1380, 1380, 1380, 1380]), isNull);
  });

  test('identical bedtimes are Steady', () {
    expect(stability.rate(List.filled(7, 1380)), StabilityRating.steady);
  });

  test('bedtimes alternating +/-60 minutes are Drifting', () {
    // Deviations from the mean are all 60 min: > 45, <= 90.
    expect(stability.rate([1320, 1440, 1320, 1440, 1320, 1440]),
        StabilityRating.drifting);
  });

  test('wildly scattered bedtimes are Chaotic', () {
    expect(stability.rate([1380, 120, 900, 300, 1200, 600]),
        StabilityRating.chaotic);
  });

  test('bedtimes straddling midnight are judged on the circle', () {
    // 23:30 / 00:30 alternating: every deviation is 30 min -> Steady.
    expect(stability.rate([1410, 30, 1410, 30, 1410, 30]),
        StabilityRating.steady);
  });

  test('only the most recent 14 nights count', () {
    final recent = List.filled(14, 1380);
    final ancientChaos = [120, 600, 900];
    expect(stability.rate([...recent, ...ancientChaos]),
        StabilityRating.steady);
  });
}
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `flutter test test/domain/circadian_stability_test.dart`
Expected: FAIL — `CircadianStability` not defined.

- [ ] **Step 3: Implement**

```dart
// lib/domain/circadian_stability.dart
import 'circular_time.dart';

enum StabilityRating { steady, drifting, chaotic }

class CircadianStability {
  static const minNights = 5;
  static const windowNights = 14;
  static const steadyMaxMin = 45;
  static const driftingMaxMin = 90;

  const CircadianStability();

  /// Rating from the mean circular deviation of the most recent
  /// [windowNights] bedtimes (minute-of-day, most recent first) from their
  /// circular mean. Null until [minNights] scored nights exist.
  StabilityRating? rate(List<int> bedtimesMinuteOfDay) {
    if (bedtimesMinuteOfDay.length < minNights) return null;
    final window = bedtimesMinuteOfDay.take(windowNights).toList();
    final mean = circularMeanMinuteOfDay(window);
    final avgDeviation = window
            .map((b) => circularDistanceMinutes(b, mean))
            .reduce((a, b) => a + b) /
        window.length;
    if (avgDeviation <= steadyMaxMin) return StabilityRating.steady;
    if (avgDeviation <= driftingMaxMin) return StabilityRating.drifting;
    return StabilityRating.chaotic;
  }
}
```

- [ ] **Step 4: Run tests to verify they pass**

Run: `flutter test test/domain/circadian_stability_test.dart`
Expected: `All tests passed!`

- [ ] **Step 5: Commit**

```powershell
git add lib/domain/circadian_stability.dart test/domain/circadian_stability_test.dart
git commit -m "feat: add circadian stability rating"
```

---

### Task 5: Audio levels, ClipTrigger, and the Recording entity

**Files:**
- Create: `lib/domain/audio_levels.dart`
- Create: `lib/domain/clip_trigger.dart`
- Create: `lib/domain/entities/recording.dart`
- Test: `test/domain/audio_levels_test.dart`
- Test: `test/domain/clip_trigger_test.dart`

The heart of Night Whispers (spec §4.1), kept pure: dBFS math and the trigger state machine know nothing about microphones or files. Decision #3 sets the thresholds.

- [ ] **Step 1: Write the failing tests**

```dart
// test/domain/audio_levels_test.dart
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:slumber_cult/domain/audio_levels.dart';

void main() {
  test('silence is -120 dBFS', () {
    expect(dbfsOfPcm16(Int16List.fromList(List.filled(1000, 0))), -120);
    expect(dbfsOfPcm16(Int16List(0)), -120);
  });

  test('a full-scale square wave is ~0 dBFS', () {
    final samples = Int16List.fromList(List.filled(1000, 32767));
    expect(dbfsOfPcm16(samples), closeTo(0, 0.01));
  });

  test('half scale is ~-6 dBFS', () {
    final samples = Int16List.fromList(List.filled(1000, 16384));
    expect(dbfsOfPcm16(samples), closeTo(-6.02, 0.05));
  });
}
```

```dart
// test/domain/clip_trigger_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:slumber_cult/domain/clip_trigger.dart';

void main() {
  final t0 = DateTime(2026, 6, 11, 2, 0, 0);
  DateTime at(int seconds) => t0.add(Duration(seconds: seconds));

  test('quiet samples do nothing', () {
    final trigger = ClipTrigger();
    expect(trigger.onSample(amplitudeDb: -40, now: at(0)), ClipAction.none);
    expect(trigger.isRecording, isFalse);
  });

  test('a loud sample starts a clip', () {
    final trigger = ClipTrigger();
    expect(trigger.onSample(amplitudeDb: -10, now: at(0)),
        ClipAction.startClip);
    expect(trigger.isRecording, isTrue);
    expect(trigger.clipCount, 1);
  });

  test('stays recording while sound continues', () {
    final trigger = ClipTrigger();
    trigger.onSample(amplitudeDb: -10, now: at(0));
    expect(trigger.onSample(amplitudeDb: -12, now: at(3)), ClipAction.none);
    expect(trigger.isRecording, isTrue);
  });

  test('stops after 5 seconds of quiet', () {
    final trigger = ClipTrigger();
    trigger.onSample(amplitudeDb: -10, now: at(0));
    expect(trigger.onSample(amplitudeDb: -40, now: at(3)), ClipAction.none);
    expect(trigger.onSample(amplitudeDb: -40, now: at(5)),
        ClipAction.stopClip);
    expect(trigger.isRecording, isFalse);
  });

  test('stops at 30 seconds even while loud', () {
    final trigger = ClipTrigger();
    trigger.onSample(amplitudeDb: -10, now: at(0));
    expect(trigger.onSample(amplitudeDb: -10, now: at(30)),
        ClipAction.stopClip);
  });

  test('caps at 20 clips per night', () {
    final trigger = ClipTrigger();
    for (var i = 0; i < 20; i++) {
      expect(trigger.onSample(amplitudeDb: -10, now: at(i * 60)),
          ClipAction.startClip);
      expect(
          trigger.onSample(amplitudeDb: -40, now: at(i * 60 + 35)),
          ClipAction.stopClip);
    }
    expect(trigger.onSample(amplitudeDb: -5, now: at(2000)),
        ClipAction.none);
    expect(trigger.clipCount, 20);
  });
}
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `flutter test test/domain/audio_levels_test.dart test/domain/clip_trigger_test.dart`
Expected: FAIL — files don't exist.

- [ ] **Step 3: Implement all three files**

```dart
// lib/domain/audio_levels.dart
import 'dart:math';
import 'dart:typed_data';

/// RMS level of 16-bit PCM samples in dBFS (0 = full scale).
/// Silence and empty input report -120.
double dbfsOfPcm16(Int16List samples) {
  if (samples.isEmpty) return -120;
  var sumSquares = 0.0;
  for (final s in samples) {
    final x = s / 32768.0;
    sumSquares += x * x;
  }
  final rms = sqrt(sumSquares / samples.length);
  if (rms <= 0) return -120;
  return 20 * log(rms) / ln10;
}
```

```dart
// lib/domain/clip_trigger.dart

/// What the recording service must do after feeding in a sample.
enum ClipAction { none, startClip, stopClip }

/// Decides when Night Whispers clips start and stop (spec §4.1).
/// Pure state machine: amplitude in, action out. One instance per night.
class ClipTrigger {
  static const thresholdDb = -18.0; // at/above this counts as "loud"
  static const maxClipSeconds = 30;
  static const quietStopSeconds = 5;
  static const maxClipsPerNight = 20;

  bool _recording = false;
  DateTime? _clipStartedAt;
  DateTime? _lastLoudAt;
  int _clipCount = 0;

  bool get isRecording => _recording;
  int get clipCount => _clipCount;

  ClipAction onSample({required double amplitudeDb, required DateTime now}) {
    final loud = amplitudeDb >= thresholdDb;
    if (!_recording) {
      if (loud && _clipCount < maxClipsPerNight) {
        _recording = true;
        _clipStartedAt = now;
        _lastLoudAt = now;
        _clipCount++;
        return ClipAction.startClip;
      }
      return ClipAction.none;
    }
    if (loud) _lastLoudAt = now;
    final ranLong =
        now.difference(_clipStartedAt!).inSeconds >= maxClipSeconds;
    final wentQuiet =
        now.difference(_lastLoudAt!).inSeconds >= quietStopSeconds;
    if (ranLong || wentQuiet) {
      _recording = false;
      return ClipAction.stopClip;
    }
    return ClipAction.none;
  }
}
```

```dart
// lib/domain/entities/recording.dart
class Recording {
  final int? id;
  final int sessionId;
  final String filePath;
  final int durationSec;
  final double peakAmplitudeDb; // dBFS; 0 = full scale
  final List<double> amplitudeSamples; // ~1/sec, for the waveform preview
  final bool kept;
  final DateTime recordedAtUtc;

  const Recording({
    this.id,
    required this.sessionId,
    required this.filePath,
    required this.durationSec,
    required this.peakAmplitudeDb,
    required this.amplitudeSamples,
    this.kept = false,
    required this.recordedAtUtc,
  });

  Recording copyWith({bool? kept}) => Recording(
        id: id,
        sessionId: sessionId,
        filePath: filePath,
        durationSec: durationSec,
        peakAmplitudeDb: peakAmplitudeDb,
        amplitudeSamples: amplitudeSamples,
        kept: kept ?? this.kept,
        recordedAtUtc: recordedAtUtc,
      );
}
```

- [ ] **Step 4: Run tests to verify they pass**

Run: `flutter test test/domain/audio_levels_test.dart test/domain/clip_trigger_test.dart`
Expected: `All tests passed!`

- [ ] **Step 5: Commit**

```powershell
git add lib/domain/audio_levels.dart lib/domain/clip_trigger.dart lib/domain/entities/recording.dart test/domain/audio_levels_test.dart test/domain/clip_trigger_test.dart
git commit -m "feat: add dBFS math, clip-trigger state machine, Recording entity"
```

---

### Task 6: Storage cap policy

**Files:**
- Create: `lib/domain/storage_policy.dart`
- Test: `test/domain/storage_policy_test.dart`

Spec §4.1: storage capped (default 200 MB); oldest unkept clips auto-deleted. Decision #4: kept clips are never auto-deleted.

- [ ] **Step 1: Write the failing tests**

```dart
// test/domain/storage_policy_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:slumber_cult/domain/storage_policy.dart';

StoredClip clip(int id, {int size = 100, int day = 1, bool kept = false}) =>
    StoredClip(
        id: id,
        sizeBytes: size,
        recordedAtUtc: DateTime.utc(2026, 6, day),
        kept: kept);

void main() {
  test('under the cap deletes nothing', () {
    expect(clipsToDelete(clips: [clip(1), clip(2)], capBytes: 500), isEmpty);
  });

  test('over the cap deletes oldest unkept first, only enough to fit', () {
    final clips = [clip(1, day: 3), clip(2, day: 1), clip(3, day: 2)];
    // total 300, cap 250 -> delete the single oldest (id 2).
    expect(clipsToDelete(clips: clips, capBytes: 250), [2]);
  });

  test('kept clips are never deleted, even when they exceed the cap alone',
      () {
    final clips = [
      clip(1, day: 1, kept: true, size: 300),
      clip(2, day: 2, size: 100),
    ];
    // cap 200: deleting the unkept clip still leaves 300, but kept survives.
    expect(clipsToDelete(clips: clips, capBytes: 200), [2]);
  });

  test('deletes multiple in age order when needed', () {
    final clips = [
      clip(1, day: 1),
      clip(2, day: 2),
      clip(3, day: 3),
    ];
    expect(clipsToDelete(clips: clips, capBytes: 100), [1, 2]);
  });
}
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `flutter test test/domain/storage_policy_test.dart`
Expected: FAIL — `clipsToDelete` not defined.

- [ ] **Step 3: Implement**

```dart
// lib/domain/storage_policy.dart
class StoredClip {
  final int id;
  final int sizeBytes;
  final DateTime recordedAtUtc;
  final bool kept;

  const StoredClip({
    required this.id,
    required this.sizeBytes,
    required this.recordedAtUtc,
    required this.kept,
  });
}

/// Ids of clips to delete (oldest unkept first) so total size fits under
/// [capBytes]. Kept clips are never selected (spec §4.1, decision #4).
List<int> clipsToDelete({
  required List<StoredClip> clips,
  required int capBytes,
}) {
  var total = clips.fold<int>(0, (sum, c) => sum + c.sizeBytes);
  if (total <= capBytes) return const [];
  final unkept = clips.where((c) => !c.kept).toList()
    ..sort((a, b) => a.recordedAtUtc.compareTo(b.recordedAtUtc));
  final toDelete = <int>[];
  for (final clip in unkept) {
    if (total <= capBytes) break;
    toDelete.add(clip.id);
    total -= clip.sizeBytes;
  }
  return toDelete;
}
```

- [ ] **Step 4: Run tests to verify they pass**

Run: `flutter test test/domain/storage_policy_test.dart`
Expected: `All tests passed!`

- [ ] **Step 5: Commit**

```powershell
git add lib/domain/storage_policy.dart test/domain/storage_policy_test.dart
git commit -m "feat: add clip storage cap policy"
```

---

### Task 7: Database schema v2, recording/article repositories, new settings

**Files:**
- Modify: `lib/data/database.dart` (new tables, schemaVersion 2, migration)
- Create: `lib/data/repositories/recording_repository.dart`
- Create: `lib/data/repositories/article_repository.dart`
- Modify: `lib/data/repositories/settings_repository.dart` (two new keys)
- Generated: `lib/data/database.g.dart` (regenerated, committed)
- Test: `test/data/phase2_repositories_test.dart`

Spec §5 tables `recordings` and `article_state`, with decision #10's notes. Fresh installs land directly on v2; existing v1 installs run `onUpgrade`. (Drift's step-by-step migration testing with schema dumps is skipped — YAGNI for a local-first app with no shipped users; a manual upgrade check goes on the device checklist in Task 16.)

- [ ] **Step 1: Write the failing tests**

```dart
// test/data/phase2_repositories_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:slumber_cult/data/database.dart';
import 'package:slumber_cult/data/repositories/article_repository.dart';
import 'package:slumber_cult/data/repositories/recording_repository.dart';
import 'package:slumber_cult/data/repositories/settings_repository.dart';
import 'package:slumber_cult/domain/entities/recording.dart';

import '../helpers/test_db.dart';

Recording rec(int sessionId, {int day = 1}) => Recording(
      sessionId: sessionId,
      filePath: '/tmp/nw_${sessionId}_$day.wav',
      durationSec: 12,
      peakAmplitudeDb: -8.5,
      amplitudeSamples: const [-30.0, -12.0, -8.5, -20.0],
      recordedAtUtc: DateTime.utc(2026, 6, day, 3),
    );

void main() {
  late AppDatabase db;
  setUp(() => db = openTestDb());
  tearDown(() => db.close());

  group('RecordingRepository', () {
    test('round-trips a recording including amplitude samples', () async {
      final repo = RecordingRepository(db);
      final id = await repo.add(rec(7));
      final stored = await repo.forSession(7);
      expect(stored.single.id, id);
      expect(stored.single.peakAmplitudeDb, -8.5);
      expect(stored.single.amplitudeSamples, [-30.0, -12.0, -8.5, -20.0]);
      expect(stored.single.kept, isFalse);
    });

    test('countForSession counts only that session', () async {
      final repo = RecordingRepository(db);
      await repo.add(rec(7, day: 1));
      await repo.add(rec(7, day: 2));
      await repo.add(rec(8, day: 3));
      expect(await repo.countForSession(7), 2);
      expect(await repo.countForSession(99), 0);
    });

    test('setKept and delete', () async {
      final repo = RecordingRepository(db);
      final id = await repo.add(rec(7));
      await repo.setKept(id, true);
      expect((await repo.forSession(7)).single.kept, isTrue);
      await repo.delete(id);
      expect(await repo.forSession(7), isEmpty);
    });

    test('all() returns oldest first', () async {
      final repo = RecordingRepository(db);
      await repo.add(rec(7, day: 5));
      await repo.add(rec(7, day: 2));
      final all = await repo.all();
      expect(all.first.recordedAtUtc.day, 2);
    });
  });

  group('ArticleRepository', () {
    test('markStudied is idempotent and studiedIds reflects it', () async {
      final repo = ArticleRepository(db);
      expect(await repo.studiedIds(), isEmpty);
      await repo.markStudied('01-steady-bedtime', DateTime.utc(2026, 6, 11));
      await repo.markStudied('01-steady-bedtime', DateTime.utc(2026, 6, 12));
      expect(await repo.studiedIds(), {'01-steady-bedtime'});
    });
  });

  group('Settings additions', () {
    test('defaults: recording off, 200 MB cap', () async {
      final settings = SettingsRepository(db);
      expect(await settings.recordingEnabled(), isFalse);
      expect(await settings.storageCapMb(), 200);
    });

    test('round-trips', () async {
      final settings = SettingsRepository(db);
      await settings.setRecordingEnabled(true);
      await settings.setStorageCapMb(350);
      expect(await settings.recordingEnabled(), isTrue);
      expect(await settings.storageCapMb(), 350);
    });
  });
}
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `flutter test test/data/phase2_repositories_test.dart`
Expected: FAIL — new repositories don't exist.

- [ ] **Step 3: Implement tables, migration, repositories, settings**

In `lib/data/database.dart`, add the two tables after `SettingsKv`:

```dart
@DataClassName('RecordingRow')
class Recordings extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get sessionId => integer()(); // sleep_sessions.id, by convention
  TextColumn get filePath => text()();
  IntColumn get durationSec => integer()();
  RealColumn get peakAmplitudeDb => real()();
  TextColumn get amplitudeSamples => text()(); // JSON list of doubles
  BoolColumn get kept => boolean().withDefault(const Constant(false))();
  DateTimeColumn get recordedAtUtc => dateTime()();
}

@DataClassName('ArticleStateRow')
class ArticleStates extends Table {
  TextColumn get articleId => text()();
  DateTimeColumn get readAtUtc => dateTime()();

  @override
  Set<Column> get primaryKey => {articleId};
}
```

Update the database class:

```dart
@DriftDatabase(tables: [
  SleepSessions,
  ColonyStates,
  Creatures,
  SettingsKv,
  Recordings,
  ArticleStates,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(driftDatabase(name: 'slumber_cult'));
  AppDatabase.forTesting(super.e);

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await m.createTable(recordings);
            await m.createTable(articleStates);
          }
        },
      );
}
```

Run codegen:
```powershell
dart run build_runner build --delete-conflicting-outputs
```
Expected: `Succeeded after Xs with N outputs`.

```dart
// lib/data/repositories/recording_repository.dart
import 'dart:convert';

import 'package:drift/drift.dart';

import '../../domain/entities/recording.dart';
import '../database.dart';

class RecordingRepository {
  final AppDatabase db;
  RecordingRepository(this.db);

  Recording _map(RecordingRow r) => Recording(
        id: r.id,
        sessionId: r.sessionId,
        filePath: r.filePath,
        durationSec: r.durationSec,
        peakAmplitudeDb: r.peakAmplitudeDb,
        amplitudeSamples: (jsonDecode(r.amplitudeSamples) as List)
            .map((v) => (v as num).toDouble())
            .toList(),
        kept: r.kept,
        recordedAtUtc: r.recordedAtUtc.toUtc(),
      );

  Future<int> add(Recording r) =>
      db.into(db.recordings).insert(RecordingsCompanion.insert(
            sessionId: r.sessionId,
            filePath: r.filePath,
            durationSec: r.durationSec,
            peakAmplitudeDb: r.peakAmplitudeDb,
            amplitudeSamples: jsonEncode(r.amplitudeSamples),
            recordedAtUtc: r.recordedAtUtc,
          ));

  Future<List<Recording>> forSession(int sessionId) async {
    final rows = await (db.select(db.recordings)
          ..where((t) => t.sessionId.equals(sessionId))
          ..orderBy([(t) => OrderingTerm.asc(t.recordedAtUtc)]))
        .get();
    return rows.map(_map).toList();
  }

  Future<int> countForSession(int sessionId) async =>
      (await forSession(sessionId)).length;

  /// All clips, oldest first — the order the storage sweep wants.
  Future<List<Recording>> all() async {
    final rows = await (db.select(db.recordings)
          ..orderBy([(t) => OrderingTerm.asc(t.recordedAtUtc)]))
        .get();
    return rows.map(_map).toList();
  }

  Future<void> setKept(int id, bool kept) =>
      (db.update(db.recordings)..where((t) => t.id.equals(id)))
          .write(RecordingsCompanion(kept: Value(kept)));

  Future<void> delete(int id) =>
      (db.delete(db.recordings)..where((t) => t.id.equals(id))).go();
}
```

```dart
// lib/data/repositories/article_repository.dart
import '../database.dart';

class ArticleRepository {
  final AppDatabase db;
  ArticleRepository(this.db);

  Future<void> markStudied(String articleId, DateTime readAtUtc) =>
      db.into(db.articleStates).insertOnConflictUpdate(
          ArticleStateRow(articleId: articleId, readAtUtc: readAtUtc));

  Future<Set<String>> studiedIds() async {
    final rows = await db.select(db.articleStates).get();
    return rows.map((r) => r.articleId).toSet();
  }
}
```

In `lib/data/repositories/settings_repository.dart`, add to `SettingsRepository`:

```dart
  Future<bool> recordingEnabled() async =>
      (await _get('recordingEnabled')) == 'true';
  Future<void> setRecordingEnabled(bool v) => _set('recordingEnabled', '$v');

  Future<int> storageCapMb() async =>
      int.parse(await _get('storageCapMb') ?? '200');
  Future<void> setStorageCapMb(int v) => _set('storageCapMb', '$v');
```

- [ ] **Step 4: Run the new tests, then the full suite**

Run: `flutter test test/data/phase2_repositories_test.dart`
Expected: `All tests passed!`
Run: `flutter test`
Expected: `All tests passed!` (schema change must not break Phase 1 tests).

- [ ] **Step 5: Commit**

```powershell
git add lib/data test/data/phase2_repositories_test.dart
git commit -m "feat: add schema v2 (recordings, article state) and repositories"
```

---

### Task 8: Articles — parser, loader, and starter content

**Files:**
- Create: `lib/domain/entities/article.dart`
- Create: `lib/data/article_loader.dart`
- Create: `assets/articles/01-steady-bedtime.md`
- Create: `assets/articles/02-caffeine-half-life.md`
- Create: `assets/articles/03-light-and-screens.md`
- Create: `assets/articles/04-wind-down-rite.md`
- Modify: `pubspec.yaml` (assets entry)
- Test: `test/data/article_loader_test.dart`

Spec §4.4. The four starter articles are real, useful sleep-hygiene content written as **replaceable placeholders** — the spec says articles are authored by the app's owner, so flag them for replacement in the README (Task 16).

- [ ] **Step 1: Write the failing tests**

```dart
// test/data/article_loader_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:slumber_cult/data/article_loader.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('parseArticle', () {
    test('parses frontmatter and body', () {
      const raw = '---\n'
          'title: Test Title\n'
          'category: Rhythm\n'
          'readingTime: 4\n'
          'order: 2\n'
          '---\n'
          '\n'
          'Body **text** here.';
      final a = parseArticle(id: 'test', raw: raw);
      expect(a.title, 'Test Title');
      expect(a.category, 'Rhythm');
      expect(a.readingTimeMin, 4);
      expect(a.order, 2);
      expect(a.body, 'Body **text** here.');
    });

    test('missing keys fall back to defaults', () {
      const raw = '---\ntitle: Only Title\n---\nBody.';
      final a = parseArticle(id: 'x', raw: raw);
      expect(a.category, 'General');
      expect(a.readingTimeMin, 3);
      expect(a.order, 999);
    });
  });

  test('loadAll finds the bundled articles, sorted by order', () async {
    final articles = await const ArticleLoader().loadAll();
    expect(articles.length, greaterThanOrEqualTo(4));
    expect(articles.map((a) => a.id), contains('01-steady-bedtime'));
    final orders = articles.map((a) => a.order).toList();
    expect(orders, List.of(orders)..sort());
  });
}
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `flutter test test/data/article_loader_test.dart`
Expected: FAIL — `article_loader.dart` doesn't exist.

- [ ] **Step 3: Implement entity, parser, loader, and write the articles**

```dart
// lib/domain/entities/article.dart
class Article {
  final String id; // asset filename without extension
  final String title;
  final String category;
  final int readingTimeMin;
  final int order;
  final String body; // markdown, frontmatter stripped

  const Article({
    required this.id,
    required this.title,
    required this.category,
    required this.readingTimeMin,
    required this.order,
    required this.body,
  });
}
```

```dart
// lib/data/article_loader.dart
import 'package:flutter/services.dart';

import '../domain/entities/article.dart';

/// Parses a `---` frontmatter block of `key: value` lines, then the body.
Article parseArticle({required String id, required String raw}) {
  final lines = raw.split('\n');
  final meta = <String, String>{};
  var bodyStart = 0;
  if (lines.isNotEmpty && lines.first.trim() == '---') {
    var i = 1;
    while (i < lines.length && lines[i].trim() != '---') {
      final line = lines[i];
      final colon = line.indexOf(':');
      if (colon > 0) {
        meta[line.substring(0, colon).trim()] =
            line.substring(colon + 1).trim();
      }
      i++;
    }
    bodyStart = i + 1;
  }
  return Article(
    id: id,
    title: meta['title'] ?? id,
    category: meta['category'] ?? 'General',
    readingTimeMin: int.tryParse(meta['readingTime'] ?? '') ?? 3,
    order: int.tryParse(meta['order'] ?? '') ?? 999,
    body: lines.skip(bodyStart).join('\n').trim(),
  );
}

/// Enumerates assets/articles/*.md at runtime — adding an article requires
/// no code change (spec §4.4).
class ArticleLoader {
  const ArticleLoader();

  Future<List<Article>> loadAll() async {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    final paths = manifest
        .listAssets()
        .where((p) => p.startsWith('assets/articles/') && p.endsWith('.md'))
        .toList();
    final articles = <Article>[];
    for (final path in paths) {
      final raw = await rootBundle.loadString(path);
      final id = path.split('/').last.replaceAll('.md', '');
      articles.add(parseArticle(id: id, raw: raw));
    }
    articles.sort((a, b) => a.order.compareTo(b.order));
    return articles;
  }
}
```

```markdown
<!-- assets/articles/01-steady-bedtime.md -->
---
title: Keep a Steady Bedtime
category: Rhythm
readingTime: 3
order: 1
---

The Old One does not care how long you slept on Saturday. It cares that you
arrive at the same hour, night after night.

Your body runs an internal clock that releases melatonin on a schedule — and
that schedule is set by repetition. Going to bed within the same hour every
night (yes, weekends too) makes falling asleep faster, deepens the middle of
the night, and makes mornings less violent.

**Try this:** pick a bedtime you can hit seven nights a week, not your
idealistic best. A steady 00:30 beats an aspirational 22:30 you only manage
twice. The consistency part of your sleep score measures exactly this — drift
under 45 minutes and the full blessing is yours.
```

```markdown
<!-- assets/articles/02-caffeine-half-life.md -->
---
title: Caffeine's Long Shadow
category: Chemistry
readingTime: 3
order: 2
---

Caffeine has a half-life of five to six hours. The 16:00 coffee that "doesn't
affect you" still has half its strength at 21:00 and a quarter at 03:00 —
quietly shaving off the deep sleep you never knew you missed.

You don't have to give it up. You have to give it a curfew.

**Try this:** set a caffeine cutoff 8–10 hours before your bedtime. If you
sleep at 23:00, the last cup lands at 14:00. Watch your duration and score for
two weeks — the difference usually speaks for itself. Alcohol deserves the
same suspicion: it makes you fall asleep faster but fragments the second half
of the night.
```

```markdown
<!-- assets/articles/03-light-and-screens.md -->
---
title: Darkness Is a Signal
category: Environment
readingTime: 4
order: 3
---

Light is the loudest message your body clock receives. Bright light at night
tells your brain it is noon; darkness tells it the void is ready to receive
you.

Two habits matter more than any blue-light filter:

1. **Dim the hour before bed.** Lamps instead of ceiling lights, screens dim
   or away. The brightness matters more than the color.
2. **Flood yourself with light in the morning.** Ten minutes of daylight soon
   after waking anchors the clock harder than anything you do at night.

Keep the bedroom itself cool (around 18 °C) and as dark as you can manage.
Every glowing LED is a tiny heresy.
```

```markdown
<!-- assets/articles/04-wind-down-rite.md -->
---
title: Build a Wind-Down Rite
category: Ritual
readingTime: 4
order: 4
---

You cannot command sleep. You can only invite it — and invitations work better
when they look the same every night.

A wind-down rite is 20–30 minutes of the same low-effort sequence before bed:
dim the lights, put the phone to charge outside arm's reach, wash, stretch,
read something on paper. The content matters less than the repetition; after a
few weeks the sequence itself makes you drowsy, the way a familiar road makes
you yawn.

**If sleep won't come:** after about 20 minutes, rise, keep the lights low, do
something dull, and return when heavy. Lying awake teaches your brain the bed
is a place for worrying. The Offering can wait a quarter hour; it cannot be
forced.
```

(The `<!-- ... -->` comment lines above are file labels for this plan — do
**not** include them in the actual files; each file starts with `---`.)

In `pubspec.yaml`, extend the assets list:

```yaml
  assets:
    - assets/audio/ambient/
    - assets/audio/alarm/
    - assets/articles/
```

- [ ] **Step 4: Run tests to verify they pass**

Run: `flutter test test/data/article_loader_test.dart`
Expected: `All tests passed!` (flutter test serves real assets declared in pubspec).

- [ ] **Step 5: Commit**

```powershell
git add lib/domain/entities/article.dart lib/data/article_loader.dart assets/articles pubspec.yaml test/data/article_loader_test.dart
git commit -m "feat: add article entity, frontmatter loader, starter articles"
```

---

### Task 9: MicMonitor abstraction, WAV writer, record-package implementation

**Files:**
- Create: `lib/application/wav_writer.dart`
- Create: `lib/application/mic_monitor.dart`
- Test: `test/application/wav_writer_test.dart`

`MicMonitor` is the only seam touching the microphone. `RecordMicMonitor` streams 16 kHz mono PCM via the `record` package, publishes a dBFS amplitude stream, and buffers samples into a WAV file only while a clip is active (decision #3 — nothing hits disk while quiet). The real implementation can't run in unit tests (plugin); it's covered by the device checklist in Task 16. The WAV writer and dBFS math (Task 5) are its testable parts.

**API-drift note:** the `record` 5.x API is `AudioRecorder().startStream(RecordConfig(encoder: AudioEncoder.pcm16bits, ...))`. If the resolved major differs, keep the behavior (PCM16 stream, 16 kHz mono) and adjust names per the package changelog.

- [ ] **Step 1: Write the failing WAV-writer test**

```dart
// test/application/wav_writer_test.dart
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:slumber_cult/application/wav_writer.dart';

void main() {
  test('writes a valid 16-bit mono WAV header and payload', () async {
    final dir = Directory.systemTemp.createTempSync('wav_test');
    addTearDown(() => dir.deleteSync(recursive: true));
    final path = '${dir.path}/clip.wav';

    await writeWavFile(
        path: path, samples: List.filled(16000, 1000), sampleRate: 16000);

    final bytes = File(path).readAsBytesSync();
    expect(String.fromCharCodes(bytes.sublist(0, 4)), 'RIFF');
    expect(String.fromCharCodes(bytes.sublist(8, 12)), 'WAVE');
    expect(bytes.length, 44 + 16000 * 2); // header + 1s of 16-bit mono
  });

  test('creates missing parent directories', () async {
    final dir = Directory.systemTemp.createTempSync('wav_test2');
    addTearDown(() => dir.deleteSync(recursive: true));
    final path = '${dir.path}/nested/deep/clip.wav';
    await writeWavFile(path: path, samples: [0, 1, 2], sampleRate: 16000);
    expect(File(path).existsSync(), isTrue);
  });
}
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `flutter test test/application/wav_writer_test.dart`
Expected: FAIL — `wav_writer.dart` doesn't exist.

- [ ] **Step 3: Implement the writer and the monitor**

```dart
// lib/application/wav_writer.dart
import 'dart:io';
import 'dart:typed_data';

/// Writes 16-bit mono PCM samples as a WAV file, creating parent dirs.
Future<void> writeWavFile({
  required String path,
  required List<int> samples,
  required int sampleRate,
}) async {
  final dataLen = samples.length * 2;
  final bytes = BytesBuilder();
  void str(String s) => bytes.add(s.codeUnits);
  void u32(int v) => bytes.add(
      Uint8List(4)..buffer.asByteData().setUint32(0, v, Endian.little));
  void u16(int v) => bytes.add(
      Uint8List(2)..buffer.asByteData().setUint16(0, v, Endian.little));
  str('RIFF');
  u32(36 + dataLen);
  str('WAVE');
  str('fmt ');
  u32(16);
  u16(1); // PCM
  u16(1); // mono
  u32(sampleRate);
  u32(sampleRate * 2); // byte rate
  u16(2); // block align
  u16(16); // bits per sample
  str('data');
  u32(dataLen);
  final pcm = Int16List(samples.length);
  for (var i = 0; i < samples.length; i++) {
    pcm[i] = samples[i].clamp(-32768, 32767);
  }
  bytes.add(pcm.buffer.asUint8List());
  final file = File(path);
  await file.parent.create(recursive: true);
  await file.writeAsBytes(bytes.toBytes());
}
```

```dart
// lib/application/mic_monitor.dart
import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';

import '../domain/audio_levels.dart';
import 'wav_writer.dart';

/// A finished Night Whispers clip, written to disk.
class ClipResult {
  final String filePath;
  final int durationSec;
  final double peakAmplitudeDb;
  final List<double> amplitudeSamples;

  const ClipResult({
    required this.filePath,
    required this.durationSec,
    required this.peakAmplitudeDb,
    required this.amplitudeSamples,
  });
}

/// The only seam that touches the microphone. Faked in tests.
abstract class MicMonitor {
  Future<bool> ensurePermission();
  Future<void> startMonitoring();

  /// dBFS samples while monitoring, roughly a few per second
  /// (one per PCM chunk delivered by the recorder).
  Stream<double> get amplitudeDb;

  Future<void> beginClip(String filePath);

  /// Finishes the active clip and writes it to disk.
  /// Null if no clip was active or no samples arrived.
  Future<ClipResult?> endClip();

  Future<void> stopMonitoring();
}

class RecordMicMonitor implements MicMonitor {
  static const sampleRate = 16000;

  final AudioRecorder _recorder = AudioRecorder();
  final _amplitudes = StreamController<double>.broadcast();
  StreamSubscription<Uint8List>? _sub;
  List<int>? _clipSamples;
  List<double>? _clipAmplitudes;
  String? _clipPath;

  @override
  Future<bool> ensurePermission() async =>
      (await Permission.microphone.request()).isGranted;

  @override
  Future<void> startMonitoring() async {
    final stream = await _recorder.startStream(const RecordConfig(
      encoder: AudioEncoder.pcm16bits,
      sampleRate: sampleRate,
      numChannels: 1,
    ));
    _sub = stream.listen((chunk) {
      final samples = Int16List.view(
          chunk.buffer, chunk.offsetInBytes, chunk.lengthInBytes ~/ 2);
      final db = dbfsOfPcm16(samples);
      _amplitudes.add(db);
      _clipSamples?.addAll(samples);
      _clipAmplitudes?.add(db);
    });
  }

  @override
  Stream<double> get amplitudeDb => _amplitudes.stream;

  @override
  Future<void> beginClip(String filePath) async {
    _clipPath = filePath;
    _clipSamples = [];
    _clipAmplitudes = [];
  }

  @override
  Future<ClipResult?> endClip() async {
    final samples = _clipSamples;
    final amps = _clipAmplitudes;
    final path = _clipPath;
    _clipSamples = null;
    _clipAmplitudes = null;
    _clipPath = null;
    if (samples == null || path == null || samples.isEmpty) return null;
    await writeWavFile(path: path, samples: samples, sampleRate: sampleRate);
    return ClipResult(
      filePath: path,
      durationSec: samples.length ~/ sampleRate,
      peakAmplitudeDb: amps!.reduce(max),
      amplitudeSamples: amps,
    );
  }

  @override
  Future<void> stopMonitoring() async {
    await _sub?.cancel();
    _sub = null;
    _clipSamples = null;
    _clipAmplitudes = null;
    _clipPath = null;
    if (await _recorder.isRecording()) {
      await _recorder.stop();
    }
  }
}
```

- [ ] **Step 4: Run tests to verify they pass**

Run: `flutter test test/application/wav_writer_test.dart`
Expected: `All tests passed!`
Run: `flutter analyze`
Expected: `No issues found!`

- [ ] **Step 5: Commit**

```powershell
git add lib/application/wav_writer.dart lib/application/mic_monitor.dart test/application/wav_writer_test.dart
git commit -m "feat: add MicMonitor abstraction and WAV clip writer"
```

---

### Task 10: NightWhispersService

**Files:**
- Create: `lib/application/night_whispers_service.dart`
- Modify: `lib/application/providers.dart` (new providers)
- Test: `test/application/night_whispers_service_test.dart`

Orchestrates the whole §4.1 loop: amplitude stream → `ClipTrigger` → start/stop clips on the monitor → persist `Recording` rows → enforce the storage cap. Fully tested with a fake monitor and an injected clock. `stop()` is a no-op when monitoring never started — Phase 1 widget tests call it via the wake path and must never touch the real plugin.

- [ ] **Step 1: Write the failing tests**

```dart
// test/application/night_whispers_service_test.dart
import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:slumber_cult/application/mic_monitor.dart';
import 'package:slumber_cult/application/night_whispers_service.dart';
import 'package:slumber_cult/data/database.dart';
import 'package:slumber_cult/data/repositories/recording_repository.dart';
import 'package:slumber_cult/data/repositories/settings_repository.dart';

import '../helpers/test_db.dart';

class FakeMicMonitor implements MicMonitor {
  final bool permission;
  final controller = StreamController<double>();
  bool monitoring = false;
  String? activeClipPath;

  FakeMicMonitor({this.permission = true});

  @override
  Future<bool> ensurePermission() async => permission;

  @override
  Future<void> startMonitoring() async => monitoring = true;

  @override
  Stream<double> get amplitudeDb => controller.stream;

  @override
  Future<void> beginClip(String filePath) async => activeClipPath = filePath;

  @override
  Future<ClipResult?> endClip() async {
    final path = activeClipPath;
    activeClipPath = null;
    if (path == null) return null;
    return ClipResult(
      filePath: path,
      durationSec: 10,
      peakAmplitudeDb: -8,
      amplitudeSamples: const [-30, -10, -8],
    );
  }

  @override
  Future<void> stopMonitoring() async => monitoring = false;
}

void main() {
  late AppDatabase db;
  late RecordingRepository recordings;
  late SettingsRepository settings;
  late FakeMicMonitor monitor;
  late DateTime fakeNow;
  late Directory tempDir;
  late NightWhispersService service;

  Future<void> emit(double dbfs) async {
    monitor.controller.add(dbfs);
    await Future<void>.delayed(Duration.zero); // let the listener run
  }

  setUp(() async {
    db = openTestDb();
    recordings = RecordingRepository(db);
    settings = SettingsRepository(db);
    monitor = FakeMicMonitor();
    fakeNow = DateTime(2026, 6, 11, 2, 0, 0);
    tempDir = Directory.systemTemp.createTempSync('nw_test');
    service = NightWhispersService(
      monitor: monitor,
      recordings: recordings,
      settings: settings,
      clipDir: () async => tempDir.path,
      clock: () => fakeNow,
    );
    await settings.setRecordingEnabled(true);
  });

  tearDown(() async {
    await db.close();
    tempDir.deleteSync(recursive: true);
  });

  test('does not start when the setting is off', () async {
    await settings.setRecordingEnabled(false);
    expect(await service.startForSession(1), isFalse);
    expect(monitor.monitoring, isFalse);
  });

  test('does not start when permission is denied', () async {
    monitor = FakeMicMonitor(permission: false);
    service = NightWhispersService(
      monitor: monitor,
      recordings: recordings,
      settings: settings,
      clipDir: () async => tempDir.path,
      clock: () => fakeNow,
    );
    expect(await service.startForSession(1), isFalse);
  });

  test('loud sound starts a clip; quiet ends and persists it', () async {
    expect(await service.startForSession(7), isTrue);
    await emit(-40); // quiet — nothing
    expect(monitor.activeClipPath, isNull);

    await emit(-10); // loud — clip begins
    expect(monitor.activeClipPath, contains('nw_7_1'));

    fakeNow = fakeNow.add(const Duration(seconds: 6));
    await emit(-40); // 6s of quiet — clip ends
    final stored = await recordings.forSession(7);
    expect(stored, hasLength(1));
    expect(stored.single.durationSec, 10);
    expect(stored.single.peakAmplitudeDb, -8);
  });

  test('stop() finalizes an in-flight clip and stops the monitor', () async {
    await service.startForSession(7);
    await emit(-10); // clip in progress
    await service.stop();
    expect(monitor.monitoring, isFalse);
    expect(await recordings.forSession(7), hasLength(1));
  });

  test('stop() before start is a safe no-op (never touches the monitor)',
      () async {
    await service.stop();
    expect(monitor.monitoring, isFalse);
  });
}
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `flutter test test/application/night_whispers_service_test.dart`
Expected: FAIL — `NightWhispersService` not defined.

- [ ] **Step 3: Implement the service and providers**

```dart
// lib/application/night_whispers_service.dart
import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../data/repositories/recording_repository.dart';
import '../data/repositories/settings_repository.dart';
import '../domain/clip_trigger.dart';
import '../domain/entities/recording.dart';
import '../domain/storage_policy.dart';
import 'mic_monitor.dart';
import 'providers.dart';

class NightWhispersService {
  final MicMonitor monitor;
  final RecordingRepository recordings;
  final SettingsRepository settings;
  final Future<String> Function() clipDir;
  final DateTime Function() clock;

  ClipTrigger _trigger = ClipTrigger();
  StreamSubscription<double>? _sub;
  int? _sessionId;
  int _clipIndex = 0;
  bool _active = false;

  NightWhispersService({
    required this.monitor,
    required this.recordings,
    required this.settings,
    required this.clipDir,
    DateTime Function()? clock,
  }) : clock = clock ?? DateTime.now;

  /// Starts monitoring for [sessionId]. False (and no mic activity) when
  /// the setting is off or permission is denied (spec §6 degradation).
  Future<bool> startForSession(int sessionId) async {
    if (!await settings.recordingEnabled()) return false;
    if (!await monitor.ensurePermission()) return false;
    _sessionId = sessionId;
    _trigger = ClipTrigger();
    _clipIndex = 0;
    _active = true;
    await monitor.startMonitoring();
    _sub = monitor.amplitudeDb.listen(_onAmplitude);
    return true;
  }

  Future<void> _onAmplitude(double db) async {
    final action = _trigger.onSample(amplitudeDb: db, now: clock());
    switch (action) {
      case ClipAction.startClip:
        _clipIndex++;
        final dir = await clipDir();
        await monitor.beginClip('$dir/nw_${_sessionId}_$_clipIndex.wav');
      case ClipAction.stopClip:
        await _finishClip();
      case ClipAction.none:
        break;
    }
  }

  Future<void> _finishClip() async {
    final result = await monitor.endClip();
    final sessionId = _sessionId;
    if (result == null || sessionId == null) return;
    await recordings.add(Recording(
      sessionId: sessionId,
      filePath: result.filePath,
      durationSec: result.durationSec,
      peakAmplitudeDb: result.peakAmplitudeDb,
      amplitudeSamples: result.amplitudeSamples,
      recordedAtUtc: clock().toUtc(),
    ));
    await _enforceStorageCap();
  }

  /// Safe to call any time; a no-op unless monitoring is active.
  Future<void> stop() async {
    if (!_active) return;
    _active = false;
    await _sub?.cancel();
    _sub = null;
    if (_trigger.isRecording) await _finishClip();
    await monitor.stopMonitoring();
    _sessionId = null;
  }

  Future<void> _enforceStorageCap() async {
    final capBytes = (await settings.storageCapMb()) * 1024 * 1024;
    final all = await recordings.all();
    final clips = <StoredClip>[];
    for (final r in all) {
      clips.add(StoredClip(
        id: r.id!,
        sizeBytes: await _fileSize(r.filePath),
        recordedAtUtc: r.recordedAtUtc,
        kept: r.kept,
      ));
    }
    for (final id in clipsToDelete(clips: clips, capBytes: capBytes)) {
      final rec = all.firstWhere((r) => r.id == id);
      try {
        await File(rec.filePath).delete();
      } on FileSystemException {
        // Already gone — still drop the row.
      }
      await recordings.delete(id);
    }
  }

  Future<int> _fileSize(String path) async {
    try {
      return await File(path).length();
    } on FileSystemException {
      return 0;
    }
  }
}

final micMonitorProvider = Provider<MicMonitor>((_) => RecordMicMonitor());

final nightWhispersServiceProvider = Provider((ref) => NightWhispersService(
      monitor: ref.watch(micMonitorProvider),
      recordings: ref.watch(recordingRepositoryProvider),
      settings: ref.watch(settingsRepositoryProvider),
      clipDir: () async {
        final docs = await getApplicationDocumentsDirectory();
        final dir = Directory('${docs.path}/night_whispers');
        await dir.create(recursive: true);
        return dir.path;
      },
    ));
```

In `lib/application/providers.dart`, add the imports

```dart
import '../data/repositories/article_repository.dart';
import '../data/repositories/recording_repository.dart';
import '../data/article_loader.dart';
import '../domain/entities/article.dart';
```

and the providers at the bottom:

```dart
final recordingRepositoryProvider =
    Provider((ref) => RecordingRepository(ref.watch(databaseProvider)));
final articleRepositoryProvider =
    Provider((ref) => ArticleRepository(ref.watch(databaseProvider)));
final articleLoaderProvider = Provider((_) => const ArticleLoader());

final articlesProvider = FutureProvider<List<Article>>(
    (ref) => ref.watch(articleLoaderProvider).loadAll());
final studiedIdsProvider = FutureProvider<Set<String>>(
    (ref) => ref.watch(articleRepositoryProvider).studiedIds());
```

- [ ] **Step 4: Run tests to verify they pass**

Run: `flutter test test/application/night_whispers_service_test.dart`
Expected: `All tests passed!`

- [ ] **Step 5: Commit**

```powershell
git add lib/application/night_whispers_service.dart lib/application/providers.dart test/application/night_whispers_service_test.dart
git commit -m "feat: add NightWhispersService (trigger loop, persistence, storage cap)"
```

---

### Task 11: SessionService integration — clips feed the score

**Files:**
- Modify: `lib/application/session_service.dart`
- Test: `test/application/session_service_test.dart` (extend + constructor update)

The night's clip count becomes `disturbanceEvents` (spec §4.1 → §2.1), and the morning summary needs the clips themselves, so `MorningResult` gains a `recordings` list.

- [ ] **Step 1: Write the failing test and update the test setup**

In `test/application/session_service_test.dart`, add the imports:

```dart
import 'package:slumber_cult/data/repositories/recording_repository.dart';
import 'package:slumber_cult/domain/entities/recording.dart';
```

In `setUp`, the `SessionService` construction gains one line (`recordings:`):

```dart
    service = SessionService(
      sessions: sessions,
      colony: colony,
      settings: SettingsRepository(db),
      recordings: RecordingRepository(db),
      engine: const SleepScoreEngine(),
      rules: const ColonyRules(),
      clock: () => fakeNow,
    );
```

Then append inside `main()`:

```dart
  test('clips recorded during the night penalize the score', () async {
    await service.beginNight();
    final open = (await sessions.openSession())!;
    final recordingRepo = RecordingRepository(db);
    for (var i = 0; i < 5; i++) {
      await recordingRepo.add(Recording(
        sessionId: open.id!,
        filePath: '/tmp/nw_${open.id}_$i.wav',
        durationSec: 10,
        peakAmplitudeDb: -8,
        amplitudeSamples: const [-10.0],
        recordedAtUtc: DateTime.utc(2026, 6, 11, 2),
      ));
    }
    fakeNow = fakeNow.add(const Duration(hours: 8));
    final result = await service.endNight();
    final morning = (result as EndCompleted).result;
    expect(morning.breakdown!.disturbancePenalty, 10); // 5 events, capped
    expect(morning.breakdown!.total, 90); // cold start 100 - 10
    expect(morning.recordings, hasLength(5)); // clips ride along for the UI
  });
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `flutter test test/application/session_service_test.dart`
Expected: FAIL — no named parameter `recordings` on `SessionService`.

- [ ] **Step 3: Implement the integration**

In `lib/application/session_service.dart`:

Add imports:

```dart
import '../data/repositories/recording_repository.dart';
import '../domain/entities/recording.dart';
```

Add the field and constructor parameter to `SessionService`:

```dart
  final RecordingRepository recordings;
```
```dart
  SessionService({
    required this.sessions,
    required this.colony,
    required this.settings,
    required this.recordings,
    required this.engine,
    required this.rules,
    DateTime Function()? clock,
  }) : now = clock ?? DateTime.now;
```

Extend `MorningResult` with the clips (new final field + constructor param):

```dart
class MorningResult {
  final SleepSession session;
  final ScoreBreakdown? breakdown; // null when unscored (duplicate night)
  final double vitalityBefore;
  final double vitalityAfter;
  final List<ColonyEvent> events;
  final bool alreadyScoredTonight;
  final List<Recording> recordings; // Night Whispers clips from this night

  const MorningResult({
    required this.session,
    required this.breakdown,
    required this.vitalityBefore,
    required this.vitalityAfter,
    required this.events,
    this.alreadyScoredTonight = false,
    this.recordings = const [],
  });
}
```

In `_completeAndScore`, fetch the clips first (immediately after the
`stateBefore` line):

```dart
    final nightClips = await recordings.forSession(open.id!);
```

pass them to both `MorningResult` constructions (add `recordings: nightClips,`
to each), and add the event count to the engine call:

```dart
    final breakdown = engine.score(
      actualMinutes: endUtc.difference(open.startUtc).inMinutes,
      goalMinutes: open.goalMinutes,
      bedtimeMinuteOfDay: open.bedtimeMinuteOfDay,
      previousBedtimes: prevBedtimes,
      disturbanceEvents: nightClips.length,
    );
```

Finally, update the provider at the bottom of the file:

```dart
final sessionServiceProvider = Provider((ref) => SessionService(
      sessions: ref.watch(sessionRepositoryProvider),
      colony: ref.watch(colonyRepositoryProvider),
      settings: ref.watch(settingsRepositoryProvider),
      recordings: ref.watch(recordingRepositoryProvider),
      engine: ref.watch(scoreEngineProvider),
      rules: ref.watch(colonyRulesProvider),
    ));
```

- [ ] **Step 4: Run the full test suite**

Run: `flutter test`
Expected: `All tests passed!` — every other Phase 1 `SessionService` test compiles via the updated `setUp`, and behavior with zero clips is unchanged.

- [ ] **Step 5: Commit**

```powershell
git add lib/application/session_service.dart test/application/session_service_test.dart
git commit -m "feat: feed Night Whispers clips into scoring and MorningResult"
```

---

### Task 12: Recording UI wiring — settings, pre-sleep toggle, start/stop

**Files:**
- Modify: `lib/ui/settings/settings_screen.dart` (Night Whispers section)
- Modify: `lib/ui/sleep/pre_sleep_sheet.dart` (toggle + start monitoring)
- Modify: `lib/ui/sleep/sleeping_screen.dart` (stop on wake)
- Modify: `lib/ui/alarm/wake_screen.dart` (stop on dismiss)
- Test: `test/ui/night_whispers_settings_test.dart`

Spec §4.1: mic permission requested only on first enable, with a plain explanation; §6: denial degrades gracefully (toggle stays off, Settings deep-link). The first-enable flow lives in one shared helper used by both the settings screen and the pre-sleep sheet.

- [ ] **Step 1: Write the failing widget tests**

```dart
// test/ui/night_whispers_settings_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slumber_cult/application/mic_monitor.dart';
import 'package:slumber_cult/application/night_whispers_service.dart';
import 'package:slumber_cult/application/providers.dart';
import 'package:slumber_cult/data/repositories/settings_repository.dart';
import 'package:slumber_cult/ui/common/motion.dart';
import 'package:slumber_cult/ui/router.dart';
import 'package:slumber_cult/ui/theme.dart';

import '../helpers/test_db.dart';

class StubMicMonitor implements MicMonitor {
  final bool permission;
  StubMicMonitor({required this.permission});

  @override
  Future<bool> ensurePermission() async => permission;

  @override
  Future<void> startMonitoring() async {}

  @override
  Stream<double> get amplitudeDb => const Stream.empty();

  @override
  Future<void> beginClip(String filePath) async {}

  @override
  Future<ClipResult?> endClip() async => null;

  @override
  Future<void> stopMonitoring() async {}
}

void main() {
  setUp(() => uiAnimationsEnabled = false);

  Future<void> pumpSettings(WidgetTester tester,
      {required bool permission, required dynamic db}) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        micMonitorProvider
            .overrideWithValue(StubMicMonitor(permission: permission)),
      ],
      child: MaterialApp.router(
          theme: buildTheme(),
          routerConfig: buildRouter(onboarded: true)..go('/settings')),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('first enable explains, then turns on when permission granted',
      (tester) async {
    final db = openTestDb();
    addTearDown(db.close);
    await pumpSettings(tester, permission: true, db: db);

    await tester.scrollUntilVisible(find.text('Night Whispers'), 200);
    await tester.tap(find.byKey(const Key('nightWhispersSwitch')));
    await tester.pumpAndSettle();
    expect(find.textContaining('never leaves your device'), findsOneWidget);

    await tester.tap(find.text('Enable'));
    await tester.pumpAndSettle();
    expect(await SettingsRepository(db).recordingEnabled(), isTrue);
  });

  testWidgets('denied permission leaves the toggle off', (tester) async {
    final db = openTestDb();
    addTearDown(db.close);
    await pumpSettings(tester, permission: false, db: db);

    await tester.scrollUntilVisible(find.text('Night Whispers'), 200);
    await tester.tap(find.byKey(const Key('nightWhispersSwitch')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Enable'));
    await tester.pumpAndSettle();

    expect(await SettingsRepository(db).recordingEnabled(), isFalse);
    expect(find.textContaining('permission'), findsOneWidget); // snackbar
  });
}
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `flutter test test/ui/night_whispers_settings_test.dart`
Expected: FAIL — no 'Night Whispers' section exists yet.

- [ ] **Step 3: Implement the enable flow and wire start/stop**

The first-enable flow is shared by the settings screen and the pre-sleep
sheet, so it lives next to the service. Append to
`lib/application/night_whispers_service.dart`:

```dart
/// First-enable flow (spec §4.1/§6): plain explanation, then the permission
/// request. Returns the new enabled state. UI passes [showExplanation] and
/// [onDenied] so this stays testable and platform-free.
Future<bool> enableNightWhispers({
  required MicMonitor monitor,
  required SettingsRepository settings,
  required Future<bool> Function() showExplanation,
  required void Function() onDenied,
}) async {
  if (!await showExplanation()) return false;
  if (!await monitor.ensurePermission()) {
    onDenied();
    return false;
  }
  await settings.setRecordingEnabled(true);
  return true;
}
```

In `lib/ui/settings/settings_screen.dart`:

Add imports:

```dart
import '../../application/night_whispers_service.dart';
import 'package:permission_handler/permission_handler.dart';
```

Add a state field next to the others:

```dart
  bool _recordingEnabled = false;
```

In `_load()`, fetch it with the rest (add before `if (!mounted) return;`):

```dart
    final recording = await _repo.recordingEnabled();
```

and in the `setState` block:

```dart
      _recordingEnabled = recording;
```

Add the section to the `ListView` children, after the snooze `ListTile`:

```dart
                        const Divider(),
                        const Padding(
                          padding: EdgeInsets.all(8),
                          child: Text('Night Whispers (sleep recording)',
                              style: TextStyle(color: Palette.lavender)),
                        ),
                        SwitchListTile(
                          key: const Key('nightWhispersSwitch'),
                          title: const Text('Night Whispers'),
                          subtitle: const Text(
                              'Record snippets of snoring or sleep talk'),
                          value: _recordingEnabled,
                          onChanged: (on) async {
                            if (!on) {
                              await _repo.setRecordingEnabled(false);
                              setState(() => _recordingEnabled = false);
                              return;
                            }
                            final enabled = await enableNightWhispers(
                              monitor: ref.read(micMonitorProvider),
                              settings: _repo,
                              showExplanation: _explainNightWhispers,
                              onDenied: _showMicDeniedSnack,
                            );
                            setState(() => _recordingEnabled = enabled);
                          },
                        ),
                        ListTile(
                          title: const Text('Storage cap'),
                          subtitle: Text('${_storageCapMb ?? 200} MB'),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.remove),
                                onPressed: (_storageCapMb ?? 200) > 50
                                    ? () => _setCap((_storageCapMb ?? 200) - 50)
                                    : null,
                              ),
                              IconButton(
                                icon: const Icon(Icons.add),
                                onPressed: (_storageCapMb ?? 200) < 1000
                                    ? () => _setCap((_storageCapMb ?? 200) + 50)
                                    : null,
                              ),
                            ],
                          ),
                        ),
```

with the supporting field, loader line, and methods:

```dart
  int? _storageCapMb;
```

(in `_load()`: `final cap = await _repo.storageCapMb();` and
`_storageCapMb = cap;` in the `setState` block)

```dart
  Future<void> _setCap(int mb) async {
    await _repo.setStorageCapMb(mb);
    setState(() => _storageCapMb = mb);
  }

  Future<bool> _explainNightWhispers() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Night Whispers'),
        content: const Text(
            'While a night session runs, the microphone listens for loud '
            'moments — snoring, sleep talking — and saves short clips '
            '(up to 30 seconds). Nothing is recorded while the room is '
            'quiet, and audio never leaves your device.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Not now')),
          FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Enable')),
        ],
      ),
    );
    return ok ?? false;
  }

  void _showMicDeniedSnack() {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: const Text(
          'Microphone permission is missing — Night Whispers stays off.'),
      action: SnackBarAction(label: 'Settings', onPressed: openAppSettings),
    ));
  }
```

In `lib/ui/sleep/pre_sleep_sheet.dart`: surface the state and start
monitoring. Add a row in the sheet (after the alarm `SwitchListTile`), driven
by a new state field loaded in `initState`:

```dart
  bool _nightWhispers = false;
```

(in `initState`, alongside the alarm config load:)

```dart
    ref.read(settingsRepositoryProvider).recordingEnabled().then((on) {
      if (mounted) setState(() => _nightWhispers = on);
    });
```

(in `build`, after the alarm tile:)

```dart
          if (_nightWhispers)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 4),
              child: Text('Night Whispers will listen tonight.',
                  style: TextStyle(color: Palette.textSecondary)),
            ),
```

and in `_begin()`, capture the session id and start the service — replace the
`beginNight()` line with:

```dart
    final sessionId = await ref.read(sessionServiceProvider).beginNight();
    if (_nightWhispers) {
      await ref.read(nightWhispersServiceProvider).startForSession(sessionId);
    }
```

with the import:

```dart
import '../../application/night_whispers_service.dart';
```

In `lib/ui/sleep/sleeping_screen.dart`, stop monitoring first in `_wake()`
(add as the first line of the method, plus the same import):

```dart
    await ref.read(nightWhispersServiceProvider).stop();
```

In `lib/ui/alarm/wake_screen.dart`, same line first in `_dismiss()`, same
import. (`stop()` is a no-op when monitoring never started, so Phase 1 widget
tests never touch the plugin.)

- [ ] **Step 4: Run the new tests, then the full suite**

Run: `flutter test test/ui/night_whispers_settings_test.dart`
Expected: `All tests passed!`
Run: `flutter test`
Expected: `All tests passed!`

- [ ] **Step 5: Commit**

```powershell
git add lib/ui/settings/settings_screen.dart lib/ui/sleep/pre_sleep_sheet.dart lib/ui/sleep/sleeping_screen.dart lib/ui/alarm/wake_screen.dart lib/application/night_whispers_service.dart test/ui/night_whispers_settings_test.dart
git commit -m "feat: wire Night Whispers into settings and the session flow"
```

---

### Task 13: Morning summary — Night Whispers section

**Files:**
- Create: `lib/ui/sleep/night_whispers_section.dart`
- Modify: `lib/ui/sleep/morning_summary_screen.dart` (penalty row + section)
- Test: `test/ui/night_whispers_section_test.dart`

Spec §4.1: the morning summary lists clips with waveform previews — play / keep / delete. The breakdown also gains a "Disturbances" row when the penalty is non-zero.

- [ ] **Step 1: Write the failing widget tests**

```dart
// test/ui/night_whispers_section_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slumber_cult/application/providers.dart';
import 'package:slumber_cult/data/repositories/recording_repository.dart';
import 'package:slumber_cult/domain/entities/recording.dart';
import 'package:slumber_cult/ui/sleep/night_whispers_section.dart';
import 'package:slumber_cult/ui/theme.dart';

import '../helpers/test_db.dart';

void main() {
  testWidgets('lists clips; keep toggles; delete removes after confirm',
      (tester) async {
    final db = openTestDb();
    addTearDown(db.close);
    final repo = RecordingRepository(db);
    final ids = <int>[];
    for (var i = 0; i < 2; i++) {
      ids.add(await repo.add(Recording(
        sessionId: 1,
        filePath: '/tmp/missing_$i.wav', // file absent: delete must not crash
        durationSec: 12 + i,
        peakAmplitudeDb: -9,
        amplitudeSamples: const [-40.0, -15.0, -9.0, -22.0],
        recordedAtUtc: DateTime.utc(2026, 6, 11, 2, i),
      )));
    }
    final clips = await repo.forSession(1);

    await tester.pumpWidget(ProviderScope(
      overrides: [databaseProvider.overrideWithValue(db)],
      child: MaterialApp(
        theme: buildTheme(),
        home: Scaffold(
            body: ListView(
                children: [NightWhispersSection(recordings: clips)])),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Night Whispers'), findsOneWidget);
    expect(find.byType(WaveformPreview), findsNWidgets(2));
    expect(find.text('12s'), findsOneWidget);

    // Keep the first clip.
    await tester.tap(find.byIcon(Icons.bookmark_border).first);
    await tester.pumpAndSettle();
    final afterKeep = await repo.forSession(1);
    expect(afterKeep.first.kept, isTrue);

    // Delete the second clip (confirm dialog).
    await tester.tap(find.byIcon(Icons.delete_outline).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Release'));
    await tester.pumpAndSettle();
    expect(find.byType(WaveformPreview), findsOneWidget);
    expect(await repo.forSession(1), hasLength(1));
  });
}
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `flutter test test/ui/night_whispers_section_test.dart`
Expected: FAIL — `night_whispers_section.dart` doesn't exist.

- [ ] **Step 3: Implement the section and hook it into the summary**

```dart
// lib/ui/sleep/night_whispers_section.dart
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';

import '../../application/providers.dart';
import '../../domain/entities/recording.dart';
import '../theme.dart';

/// Clip list for the Rite of Dawn: waveform, play/pause, keep, delete.
class NightWhispersSection extends ConsumerStatefulWidget {
  final List<Recording> recordings;
  const NightWhispersSection({super.key, required this.recordings});

  @override
  ConsumerState<NightWhispersSection> createState() =>
      _NightWhispersSectionState();
}

class _NightWhispersSectionState extends ConsumerState<NightWhispersSection> {
  late List<Recording> _clips = widget.recordings;
  final AudioPlayer _player = AudioPlayer();
  int? _playingId;

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _togglePlay(Recording clip) async {
    if (_playingId == clip.id) {
      await _player.stop();
      setState(() => _playingId = null);
      return;
    }
    await _player.setFilePath(clip.filePath);
    setState(() => _playingId = clip.id);
    _player.play();
  }

  Future<void> _toggleKeep(Recording clip) async {
    final kept = !clip.kept;
    await ref.read(recordingRepositoryProvider).setKept(clip.id!, kept);
    setState(() => _clips = [
          for (final c in _clips)
            c.id == clip.id ? c.copyWith(kept: kept) : c
        ]);
  }

  Future<void> _delete(Recording clip) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Release this whisper?'),
        content: const Text('The clip will be deleted from your device.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Release')),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref.read(recordingRepositoryProvider).delete(clip.id!);
    try {
      await File(clip.filePath).delete();
    } on FileSystemException {
      // Already gone (e.g. swept by the storage cap) — row removal suffices.
    }
    setState(() => _clips = _clips.where((c) => c.id != clip.id).toList());
  }

  @override
  Widget build(BuildContext context) {
    if (_clips.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Night Whispers',
            style: TextStyle(fontSize: 18, color: Palette.mint)),
        const SizedBox(height: 4),
        const Text('The void heard you in the dark.',
            style: TextStyle(color: Palette.textSecondary)),
        const SizedBox(height: 8),
        for (final clip in _clips)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                IconButton(
                  icon: Icon(
                      _playingId == clip.id ? Icons.stop : Icons.play_arrow,
                      color: Palette.lavender),
                  onPressed: () => _togglePlay(clip),
                ),
                Expanded(
                    child: WaveformPreview(samplesDb: clip.amplitudeSamples)),
                const SizedBox(width: 8),
                Text('${clip.durationSec}s',
                    style: const TextStyle(color: Palette.textSecondary)),
                IconButton(
                  icon: Icon(
                      clip.kept ? Icons.bookmark : Icons.bookmark_border,
                      color: Palette.candleGold),
                  tooltip: clip.kept ? 'Kept' : 'Keep',
                  onPressed: () => _toggleKeep(clip),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline,
                      color: Palette.textSecondary),
                  tooltip: 'Delete',
                  onPressed: () => _delete(clip),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// dBFS samples as vertical bars; -60 dB or quieter renders flat.
class WaveformPreview extends StatelessWidget {
  final List<double> samplesDb;
  const WaveformPreview({super.key, required this.samplesDb});

  @override
  Widget build(BuildContext context) => CustomPaint(
        size: const Size(double.infinity, 28),
        painter: _WaveformPainter(samplesDb),
      );
}

class _WaveformPainter extends CustomPainter {
  final List<double> samplesDb;
  const _WaveformPainter(this.samplesDb);

  @override
  void paint(Canvas canvas, Size size) {
    if (samplesDb.isEmpty) return;
    final paint = Paint()
      ..color = Palette.lavender
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final step = size.width / samplesDb.length;
    for (var i = 0; i < samplesDb.length; i++) {
      final norm = ((samplesDb[i] + 60) / 60).clamp(0.0, 1.0);
      final barHeight = (norm * size.height).clamp(2.0, size.height);
      final x = i * step + step / 2;
      canvas.drawLine(
        Offset(x, size.height / 2 - barHeight / 2),
        Offset(x, size.height / 2 + barHeight / 2),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_WaveformPainter old) => old.samplesDb != samplesDb;
}
```

In `lib/ui/sleep/morning_summary_screen.dart`:

Add the import:

```dart
import 'night_whispers_section.dart';
```

Add the penalty row — directly after the cold-start/consistency `if/else`
block (inside the `else if (breakdown != null) ...[` list), insert:

```dart
              if (breakdown.disturbancePenalty > 0)
                _row('Disturbances', '-${breakdown.disturbancePenalty} pts'),
```

Add the clips section — after the events `for` loop, insert:

```dart
            if (result.recordings.isNotEmpty) ...[
              const SizedBox(height: 16),
              NightWhispersSection(recordings: result.recordings),
            ],
```

- [ ] **Step 4: Run the new tests, then the full suite**

Run: `flutter test test/ui/night_whispers_section_test.dart test/ui/morning_summary_test.dart`
Expected: `All tests passed!` (Phase 1 summary tests pass unchanged — their results carry no recordings and no penalty).

- [ ] **Step 5: Commit**

```powershell
git add lib/ui/sleep/night_whispers_section.dart lib/ui/sleep/morning_summary_screen.dart test/ui/night_whispers_section_test.dart
git commit -m "feat: add Night Whispers clips to the Rite of Dawn"
```

---

### Task 14: Stats — Debt to the Void and The Rhythm of the Deep

**Files:**
- Modify: `lib/application/stats_data.dart` (+ `debtMinutes`, `stability`)
- Create: `lib/ui/stats/debt_gauge.dart`
- Create: `lib/ui/stats/circadian_timeline.dart`
- Modify: `lib/ui/stats/stats_screen.dart` (two new cards + chip)
- Test: `test/application/stats_data_test.dart` (extend)
- Test: `test/ui/stats_screen_test.dart` (extend)

Spec §4.2 (gauge + flavor + plain explainer) and §4.3 (vertical bed→wake timeline + stability rating). The timeline uses a noon-anchored 24h axis so a typical night renders as one contiguous bar.

- [ ] **Step 1: Write the failing tests**

Append inside `main()` in `test/application/stats_data_test.dart`:

```dart
  group('Phase 2 fields', () {
    test('debtMinutes sums shortfalls in the window', () {
      final short = SleepSession(
        startUtc: DateTime.utc(2026, 6, 28, 22),
        endUtc: DateTime.utc(2026, 6, 29, 4), // 6h slept vs 8h goal
        localOffsetMin: 0,
        type: SessionType.night,
        goalMinutes: 480,
        score: 70,
        breakdown:
            const ScoreBreakdown(durationPoints: 45, consistencyPoints: 25),
      );
      final data = StatsData.build(
          sessions: [short],
          range: StatsRange.all,
          now: now,
          goalMinutes: 480);
      expect(data.debtMinutes, 120);
    });

    test('stability is null with little data, steady with identical bedtimes',
        () {
      final few = [
        for (var d = 27; d <= 29; d++) night(DateTime.utc(2026, 6, d, 22))
      ];
      expect(
          StatsData.build(
                  sessions: few,
                  range: StatsRange.all,
                  now: now,
                  goalMinutes: 480)
              .stability,
          isNull);

      final many = [
        for (var d = 20; d <= 29; d++) night(DateTime.utc(2026, 6, d, 22))
      ];
      expect(
          StatsData.build(
                  sessions: many,
                  range: StatsRange.all,
                  now: now,
                  goalMinutes: 480)
              .stability,
          StabilityRating.steady);
    });
  });
```

Also add the import the new tests need at the top of the file:

```dart
import 'package:slumber_cult/domain/circadian_stability.dart';
```

Then append inside `main()` in `test/ui/stats_screen_test.dart`:

```dart
  testWidgets('shows the debt gauge, timeline, and stability chip',
      (tester) async {
    final db = openTestDb();
    addTearDown(db.close);
    await seedNights(db, 30); // identical 22:00 bedtimes, at-goal durations
    await tester.pumpWidget(ProviderScope(
      overrides: [databaseProvider.overrideWithValue(db)],
      child: MaterialApp.router(
          theme: buildTheme(),
          routerConfig: buildRouter(onboarded: true)..go('/stats')),
    ));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('Debt to the Void'), 200);
    expect(find.textContaining('holds nothing'), findsOneWidget); // 0 debt
    await tester.scrollUntilVisible(
        find.text('The Rhythm of the Deep'), 200);
    expect(find.byType(CircadianTimeline), findsOneWidget);
    await tester.scrollUntilVisible(
        find.textContaining('Steady'), 200);
    expect(find.textContaining('Steady'), findsOneWidget);
  });
```

with the new import at the top:

```dart
import 'package:slumber_cult/ui/stats/circadian_timeline.dart';
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `flutter test test/application/stats_data_test.dart test/ui/stats_screen_test.dart`
Expected: FAIL — `StatsData` has no `debtMinutes`/`stability`.

- [ ] **Step 3: Implement data fields and the two widgets**

In `lib/application/stats_data.dart`:

Add imports:

```dart
import '../domain/circadian_stability.dart';
import '../domain/sleep_debt_calculator.dart';
```

Add two fields to `StatsData` (with constructor params):

```dart
  final int debtMinutes; // Debt to the Void, last 14 days
  final StabilityRating? stability; // null until 5 scored nights
```
```dart
  const StatsData({
    required this.nights,
    required this.vitalitySeries,
    required this.napCount,
    required this.napMinutes,
    required this.goalMinutes,
    required this.debtMinutes,
    required this.stability,
  });
```

In `build`, before the `return`, compute them (note: `scoredNights` is
oldest-first, and `CircadianStability.rate` wants most-recent-first):

```dart
    final debt =
        const SleepDebtCalculator().debtMinutes(sessions: sessions, now: now);
    final stability = const CircadianStability().rate(
        [for (final s in scoredNights.reversed) s.bedtimeMinuteOfDay]);
```

and add to the returned `StatsData`:

```dart
      debtMinutes: debt,
      stability: stability,
```

```dart
// lib/ui/stats/debt_gauge.dart
import 'dart:math';

import 'package:flutter/material.dart';

import '../common/time_format.dart';
import '../theme.dart';

/// "Debt to the Void" (spec §4.2): a gauge with flavor copy and a
/// plain-language explainer. The arc fills at 12h of debt.
class DebtGauge extends StatelessWidget {
  final int debtMinutes;
  const DebtGauge({super.key, required this.debtMinutes});

  @override
  Widget build(BuildContext context) {
    final flavor = debtMinutes == 0
        ? 'The Void holds nothing of you. Balance.'
        : 'The Void holds ${durationLabel(debtMinutes)} of you.';
    return Column(
      children: [
        SizedBox(
          height: 90,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(
                size: const Size(140, 90),
                painter: _GaugePainter(
                    fraction: (debtMinutes / 720).clamp(0.0, 1.0)),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 24),
                child: Text(
                    debtMinutes == 0 ? '0' : durationLabel(debtMinutes),
                    style: const TextStyle(
                        fontSize: 18, color: Palette.candleGold)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(flavor, style: const TextStyle(color: Palette.textPrimary)),
        const SizedBox(height: 4),
        const Text(
          'Sleep debt is your shortfall against the goal over the last 14 '
          'days. It is repaid gradually by earlier bedtimes — a weekend '
          'binge does not erase it.',
          style: TextStyle(fontSize: 12, color: Palette.textSecondary),
        ),
      ],
    );
  }
}

class _GaugePainter extends CustomPainter {
  final double fraction;
  const _GaugePainter({required this.fraction});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height);
    final radius = size.height - 8;
    final track = Paint()
      ..color = Palette.night300
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round;
    final fill = Paint()
      ..color = Palette.candleGold
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round;
    final rect = Rect.fromCircle(center: center, radius: radius);
    canvas.drawArc(rect, pi, pi, false, track);
    if (fraction > 0) {
      canvas.drawArc(rect, pi, pi * fraction, false, fill);
    }
  }

  @override
  bool shouldRepaint(_GaugePainter old) => old.fraction != fraction;
}
```

```dart
// lib/ui/stats/circadian_timeline.dart
import 'package:flutter/material.dart';

import '../../application/stats_data.dart';
import '../../domain/circadian_stability.dart';
import '../theme.dart';

/// "The Rhythm of the Deep" (spec §4.3): one row per night, bed->wake bars
/// on a noon-anchored 24h axis, newest at the top. Scrolls inside its card.
class CircadianTimeline extends StatelessWidget {
  final List<NightPoint> nights; // oldest first (StatsData order)
  const CircadianTimeline({super.key, required this.nights});

  @override
  Widget build(BuildContext context) {
    final rows = nights.reversed.take(28).toList();
    if (rows.isEmpty) return const SizedBox.shrink();
    return ListView.builder(
      itemCount: rows.length,
      itemExtent: 20,
      itemBuilder: (context, i) {
        final n = rows[i];
        return Row(
          children: [
            SizedBox(
              width: 44,
              child: Text('${n.nightOf.month}/${n.nightOf.day}',
                  style: const TextStyle(
                      fontSize: 10, color: Palette.textSecondary)),
            ),
            Expanded(
              child: CustomPaint(
                size: const Size(double.infinity, 14),
                painter: _NightBarPainter(
                    bedMin: n.bedMinuteOfDay, wakeMin: n.wakeMinuteOfDay),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _NightBarPainter extends CustomPainter {
  final int bedMin;
  final int wakeMin;
  const _NightBarPainter({required this.bedMin, required this.wakeMin});

  /// Noon-anchored x: 12:00 -> 0.0, midnight -> 0.5, 11:59 -> ~1.0.
  double _x(int minuteOfDay, double width) =>
      ((minuteOfDay - 720 + 1440) % 1440) / 1440 * width;

  @override
  void paint(Canvas canvas, Size size) {
    final track = Paint()
      ..color = Palette.night300
      ..strokeWidth = 2;
    canvas.drawLine(Offset(0, size.height / 2),
        Offset(size.width, size.height / 2), track);

    final bar = Paint()
      ..color = Palette.lavender
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round;
    final x1 = _x(bedMin, size.width);
    final x2 = _x(wakeMin, size.width);
    final y = size.height / 2;
    if (x1 <= x2) {
      canvas.drawLine(Offset(x1, y), Offset(x2, y), bar);
    } else {
      // Sleeping across noon (rare): draw the wrap as two segments.
      canvas.drawLine(Offset(x1, y), Offset(size.width, y), bar);
      canvas.drawLine(Offset(0, y), Offset(x2, y), bar);
    }
  }

  @override
  bool shouldRepaint(_NightBarPainter old) =>
      old.bedMin != bedMin || old.wakeMin != wakeMin;
}

/// Stability rating chip (decision #6) with flavor + plain meaning.
class StabilityChip extends StatelessWidget {
  final StabilityRating? rating;
  const StabilityChip({super.key, required this.rating});

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (rating) {
      null => (
          'The Deep is still listening — a rhythm rating appears after '
              'five scored nights.',
          Palette.textSecondary
        ),
      StabilityRating.steady => (
          'Steady — the Deep approves of your rhythm.',
          Palette.mint
        ),
      StabilityRating.drifting => (
          'Drifting — your bedtimes wander. Aim for the same hour.',
          Palette.candleGold
        ),
      StabilityRating.chaotic => (
          'Chaotic — the tide pulls at you. Anchor one steady bedtime.',
          Palette.lavender
        ),
    };
    return Row(
      children: [
        Icon(Icons.circle, size: 10, color: color),
        const SizedBox(width: 8),
        Expanded(
            child:
                Text(label, style: const TextStyle(color: Palette.textPrimary))),
      ],
    );
  }
}
```

In `lib/ui/stats/stats_screen.dart`: add the imports

```dart
import 'circadian_timeline.dart';
import 'debt_gauge.dart';
```

and, inside the `else ...[` chart list, after the `'Colony vitality'`
`ChartCard`, insert:

```dart
                          ChartCard(
                              title: 'Debt to the Void',
                              child: DebtGauge(debtMinutes: data.debtMinutes)),
                          ChartCard(
                              title: 'The Rhythm of the Deep',
                              child: CircadianTimeline(nights: data.nights)),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: StabilityChip(rating: data.stability),
                          ),
```

- [ ] **Step 4: Run the tests, then the full suite**

Run: `flutter test test/application/stats_data_test.dart test/ui/stats_screen_test.dart`
Expected: `All tests passed!`
Run: `flutter test`
Expected: `All tests passed!`

- [ ] **Step 5: Commit**

```powershell
git add lib/application/stats_data.dart lib/ui/stats test/application/stats_data_test.dart test/ui/stats_screen_test.dart
git commit -m "feat: add Debt to the Void gauge and Rhythm of the Deep timeline"
```

---

### Task 15: The Codex — library and article reader

**Files:**
- Modify: `lib/ui/library/library_screen.dart` (full replacement of the placeholder)
- Create: `lib/ui/library/article_screen.dart`
- Modify: `lib/ui/router.dart` (add `/article`)
- Modify: `test/ui/settings_screen_test.dart` (remove the obsolete placeholder test)
- Test: `test/ui/library_screen_test.dart`

Spec §4.4: scroll-styled library grouped by category, "studied" mark on read articles, everything available from day one. Decision #9: studied = opened.

- [ ] **Step 1: Write the failing widget tests**

```dart
// test/ui/library_screen_test.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slumber_cult/application/providers.dart';
import 'package:slumber_cult/data/repositories/article_repository.dart';
import 'package:slumber_cult/ui/common/motion.dart';
import 'package:slumber_cult/ui/router.dart';
import 'package:slumber_cult/ui/theme.dart';

import '../helpers/test_db.dart';

void main() {
  setUp(() => uiAnimationsEnabled = false);

  testWidgets('lists bundled articles grouped by category', (tester) async {
    final db = openTestDb();
    addTearDown(db.close);
    await tester.pumpWidget(ProviderScope(
      overrides: [databaseProvider.overrideWithValue(db)],
      child: MaterialApp.router(
          theme: buildTheme(),
          routerConfig: buildRouter(onboarded: true)..go('/library')),
    ));
    await tester.pumpAndSettle();

    expect(find.text('The Codex'), findsOneWidget);
    expect(find.text('Rhythm'), findsOneWidget); // a category header
    expect(find.text('Keep a Steady Bedtime'), findsOneWidget);
    expect(find.textContaining('3 min read'), findsWidgets);
  });

  testWidgets('opening an article shows it and marks it studied',
      (tester) async {
    final db = openTestDb();
    addTearDown(db.close);
    await tester.pumpWidget(ProviderScope(
      overrides: [databaseProvider.overrideWithValue(db)],
      child: MaterialApp.router(
          theme: buildTheme(),
          routerConfig: buildRouter(onboarded: true)..go('/library')),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Keep a Steady Bedtime'));
    await tester.pumpAndSettle();

    // Markdown renders as RichText.
    expect(
        find.textContaining('internal clock', findRichText: true),
        findsOneWidget);
    expect(await ArticleRepository(db).studiedIds(),
        contains('01-steady-bedtime'));
  });
}
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `flutter test test/ui/library_screen_test.dart`
Expected: FAIL — the library still shows the Phase 1 placeholder.

- [ ] **Step 3: Implement both screens and the route**

Replace `lib/ui/library/library_screen.dart` entirely:

```dart
// lib/ui/library/library_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../application/providers.dart';
import '../../domain/entities/article.dart';
import '../temple/slim_nav_bar.dart';
import '../theme.dart';

/// "The Codex" (spec §4.4): all articles available from day one, grouped by
/// category, with a studied mark on read ones.
class LibraryScreen extends ConsumerWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final articlesAsync = ref.watch(articlesProvider);
    final studied = ref.watch(studiedIdsProvider).value ?? const <String>{};
    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: SafeArea(
              child: articlesAsync.when(
                loading: () =>
                    const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(
                    child: Text('$e',
                        style:
                            const TextStyle(color: Palette.textSecondary))),
                data: (articles) {
                  final byCategory = <String, List<Article>>{};
                  for (final a in articles) {
                    byCategory.putIfAbsent(a.category, () => []).add(a);
                  }
                  return ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      const Text('The Codex',
                          style: TextStyle(
                              fontSize: 28, color: Palette.textPrimary)),
                      const SizedBox(height: 4),
                      const Text('Writings on the craft of slumber.',
                          style: TextStyle(color: Palette.textSecondary)),
                      const SizedBox(height: 12),
                      for (final entry in byCategory.entries) ...[
                        Padding(
                          padding: const EdgeInsets.only(top: 12, bottom: 4),
                          child: Text(entry.key,
                              style: const TextStyle(
                                  color: Palette.lavender, fontSize: 16)),
                        ),
                        for (final article in entry.value)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(article.title,
                                style: const TextStyle(
                                    color: Palette.textPrimary)),
                            subtitle: Text(
                                '${article.readingTimeMin} min read',
                                style: const TextStyle(
                                    color: Palette.textSecondary)),
                            trailing: studied.contains(article.id)
                                ? const Icon(Icons.check_circle,
                                    color: Palette.mint)
                                : const Icon(Icons.circle_outlined,
                                    color: Palette.textSecondary),
                            onTap: () =>
                                context.push('/article', extra: article),
                          ),
                      ],
                    ],
                  );
                },
              ),
            ),
          ),
          const SlimNavBar(currentRoute: '/library'),
        ],
      ),
    );
  }
}
```

```dart
// lib/ui/library/article_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../application/providers.dart';
import '../../domain/entities/article.dart';
import '../theme.dart';

class ArticleScreen extends ConsumerStatefulWidget {
  final Article article;
  const ArticleScreen({super.key, required this.article});

  @override
  ConsumerState<ArticleScreen> createState() => _ArticleScreenState();
}

class _ArticleScreenState extends ConsumerState<ArticleScreen> {
  @override
  void initState() {
    super.initState();
    // Decision #9: opening an article marks it studied.
    Future.microtask(() async {
      await ref
          .read(articleRepositoryProvider)
          .markStudied(widget.article.id, DateTime.now().toUtc());
      ref.invalidate(studiedIdsProvider);
    });
  }

  @override
  Widget build(BuildContext context) {
    final article = widget.article;
    return Scaffold(
      appBar: AppBar(title: Text(article.title)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text('${article.category} · ${article.readingTimeMin} min read',
                style: const TextStyle(color: Palette.textSecondary)),
            const SizedBox(height: 16),
            MarkdownBody(
              data: article.body,
              styleSheet:
                  MarkdownStyleSheet.fromTheme(Theme.of(context)).copyWith(
                p: const TextStyle(color: Palette.textPrimary, height: 1.5),
                strong: const TextStyle(
                    color: Palette.candleGold, fontWeight: FontWeight.bold),
                listBullet: const TextStyle(color: Palette.textPrimary),
              ),
            ),
            const SizedBox(height: 24),
            const Center(
              child: Text('— studied —',
                  style: TextStyle(color: Palette.textSecondary)),
            ),
          ],
        ),
      ),
    );
  }
}
```

In `lib/ui/router.dart`: add the imports

```dart
import '../domain/entities/article.dart';
import 'library/article_screen.dart';
```

and the route after `/library`:

```dart
        GoRoute(
            path: '/article',
            builder: (_, state) =>
                ArticleScreen(article: state.extra! as Article)),
```

In `test/ui/settings_screen_test.dart`: **delete** the Phase 1
`testWidgets('library shows the Codex placeholder', ...)` test — it asserted
the "Phase 2" placeholder copy, which no longer exists; the new
`library_screen_test.dart` supersedes it.

- [ ] **Step 4: Run the new tests, then the full suite**

Run: `flutter test test/ui/library_screen_test.dart`
Expected: `All tests passed!`
Run: `flutter test`
Expected: `All tests passed!`

- [ ] **Step 5: Commit**

```powershell
git add lib/ui/library lib/ui/router.dart test/ui/library_screen_test.dart test/ui/settings_screen_test.dart
git commit -m "feat: replace the library placeholder with the Codex"
```

---

### Task 16: Manual checklist, README, and final verification

**Files:**
- Create: `docs/manual-testing/night-whispers-checklist.md`
- Modify: `README.md`

- [ ] **Step 1: Write the Night Whispers device checklist**

```markdown
# Night Whispers — manual device checklist

Mic capture cannot run in CI. Run on a physical device before calling
Phase 2 done. Repeat on Android and iOS.

Setup: Settings → enable Night Whispers (verify the explanation dialog and
the permission prompt appear in that order), begin an Offering.

- [ ] Quiet room: no clips are created over several minutes.
- [ ] Speak loudly near the phone: a clip starts, ends ~5 s after you stop,
      and appears in the Rite of Dawn with a sensible waveform.
- [ ] Sustained noise: the clip cuts off at 30 s.
- [ ] Clip playback works from the morning summary.
- [ ] Keep / delete behave; deleted clip files disappear from
      Documents/night_whispers.
- [ ] Set the storage cap to 50 MB, accumulate clips, verify oldest unkept
      clips are removed while kept ones survive.
- [ ] Disturbance penalty: a night with 2+ clips shows the
      "Disturbances" row and a lower score.
- [ ] Permission denied at the system prompt: toggle stays off, snackbar
      offers Settings, re-enabling re-runs the flow (spec §6).
- [ ] Screen locked mid-session: note whether capture continues on this
      OS/device; document the result in the README if it stops (known
      platform limitation — the sleeping screen is designed to stay on).
- [ ] One-night battery sanity check: monitoring overnight does not
      visibly drain the battery (< ~10% overnight delta vs. a normal night).
- [ ] Upgrade path: install the Phase 1 build, create data, install the
      Phase 2 build over it — colony and sessions survive (schema v2
      migration), recordings/articles work.
```

- [ ] **Step 2: Update the README**

In `README.md`, replace the "Design docs" section with:

```markdown
## Articles ("The Codex")

Articles live in `assets/articles/*.md` with frontmatter
(`title`, `category`, `readingTime`, `order`). Adding one requires no code
change — drop in a file and rebuild. **The four bundled articles are starter
placeholders: replace them with your own writing.**

## Design docs

- Spec: `docs/superpowers/specs/2026-06-11-slumber-cult-design.md`
- Phase 1 plan: `docs/superpowers/plans/2026-06-11-slumber-cult-phase-1.md`
- Phase 2 plan: `docs/superpowers/plans/2026-06-11-slumber-cult-phase-2.md`
- Alarm manual checklist: `docs/manual-testing/alarm-checklist.md`
- Night Whispers manual checklist: `docs/manual-testing/night-whispers-checklist.md`
```

- [ ] **Step 3: Full verification pass**

Run:
```powershell
flutter analyze
flutter test
```
Expected: `No issues found!` and `All tests passed!`

- [ ] **Step 4: Commit**

```powershell
git add docs/manual-testing/night-whispers-checklist.md README.md
git commit -m "docs: add Night Whispers checklist and Phase 2 README notes"
```

- [ ] **Step 5: Run the manual checklist on a real device**

Walk `docs/manual-testing/night-whispers-checklist.md` top to bottom on a
physical device and check the boxes in that file. The upgrade-path item is
the only test of the v1→v2 migration — do not skip it.

---

## Done criteria

Phase 2 is complete when:

1. Every task above is checked off, with a commit per task.
2. `flutter test` and `flutter analyze` are clean.
3. On a device: enable Night Whispers → sleep a (simulated) night with noise
   → Rite of Dawn shows clips and a penalized score → stats show the debt
   gauge, the rhythm timeline, and a stability rating → the shrine opens the
   Codex and articles gain studied marks.
4. The Night Whispers manual checklist (including the v1→v2 upgrade check)
   has passed on at least one physical device.

This completes the full feature set of the approved spec. Anything beyond
(spec §9: backend, wearables, smart wake, sound mixing, …) is explicitly out
of scope.
