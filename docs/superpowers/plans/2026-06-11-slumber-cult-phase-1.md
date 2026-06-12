# Slumber Cult — Phase 1 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build the Phase 1 shippable demo of Slumber Cult: a Flutter sleep app where a living temple of cute void-creatures thrives on the user's real sleep — temple home screen, onboarding, scored sleep sessions ("The Offering"), ambient sounds, a reliable native alarm ("Rite of Awakening"), and stats charts ("The Obelisk").

**Architecture:** Layered, pure-Flutter, local-first. All game math (sleep score, vitality EMA, colony rules, temple progression) lives in `lib/domain/` as pure Dart with exhaustive unit tests. `lib/data/` holds a Drift/SQLite database and repositories. `lib/application/` holds Riverpod services. `lib/ui/` renders everything with 100% code-drawn vector art (CustomPaint) in the "Midnight Pastel" palette.

**Tech Stack:** Flutter 3.x / Dart 3 · flutter_riverpod · drift + drift_flutter (SQLite) · go_router · just_audio · `alarm` (native alarm scheduling) · fl_chart · permission_handler.

**Spec:** `docs/superpowers/specs/2026-06-11-slumber-cult-design.md`. Phase 2 features (snore/talk recording, sleep debt, circadian view, Codex articles) are **not** in this plan; they get their own plan later.

---

## Conventions

- Project root: `C:\Users\Darre\Downloads\sleepmaxxing` — run all commands from here.
- Package name: `slumber_cult` (imports are `package:slumber_cult/...`).
- In TDD steps, "Expected: FAIL" before implementation usually means a **compilation error** (`Error: ... isn't defined`); that counts as the failing state.
- Commit after every task (step 5 of each task). Commit messages use conventional prefixes (`feat:`, `test:`, `chore:`).
- The repo has a stray zero-byte file `a` at the root that belongs to the user. Never stage, modify, or delete it — always `git add` specific paths, never `git add -A` or `git add .`.

## Decisions this plan makes where the spec was silent

The spec defines the mechanics; these are concrete choices needed to code them. All follow the "cozy, not cruel" principle:

1. **Never wander the last creature.** A departure (vitality < 30 two nights running) is skipped if only one creature is present — the temple is never empty.
2. **Departure resets the low-vitality streak.** After one creature wanders, it takes two more sub-30 nights for another departure.
3. **Who wanders / who returns:** the most recently arrived present creature wanders (the newest is least bonded); the longest-wandered creature returns first.
4. **Arrival species choice is deterministic:** among species unlocked at the current temple level, pick the one with the fewest existing creatures; ties break in enum order. (No `Random` — fully testable.)
5. **Devotion XP per night = the night's score** (0–100). Temple level thresholds: level 1 at 0 XP, 2 at 300, 3 at 800, 4 at 1500, 5 at 2400.
6. **Species roster (6):** `orbling`, `mosskin` (level 1), `lanterneye` (level 2), `whisperwing` (level 3), `inkmaw` (level 4), `starspawn` (level 5).
7. **Population cap 12 counts present + wandered** creatures (wandered ones always come back, so they keep their slot).
8. **"One scored night per calendar night"** is enforced by the experienced (wall-clock) wake date: if a scored night session already ended on the same local date, a second night session completes unscored.
9. **Audio assets are synthesized** by `tool/generate_audio.dart` (noise/sine-based WAVs) — royalty-free by construction, matching the "100% code-drawn" ethos. They can be swapped for nicer recordings later without code changes.
10. **DB deltas vs. the spec's sketch:** the `colony_state` table drops `population` (derived from the creatures table — avoids desync) and adds `nextArrivalCost` and `lowNightStreak` (both required by §2.3 mechanics). `recordings` and `article_state` tables are Phase 2.
11. **Bedtime consistency math uses a circular mean** over minute-of-day values, so bedtimes straddling midnight (23:30 and 00:30) average to 00:00, not noon.

## File structure

```
lib/
  main.dart                          app bootstrap: Alarm.init, open DB, pick start route
  domain/
    circular_time.dart               circular mean/distance for minute-of-day math
    sleep_score_engine.dart          nightly 0–100 score (spec §2.1)
    vitality_calculator.dart         EMA vitality + bands + series replay (spec §2.2)
    temple_progression.dart          devotion XP → temple level, species unlocks (spec §2.4)
    colony_rules.dart                blessings/arrivals/departures/returns (spec §2.3)
    session_validation.dart          false-start + 14h cap rules (spec §6)
    entities/
      sleep_session.dart             SleepSession + SessionType
      score_breakdown.dart           ScoreBreakdown (+ JSON for DB column)
      colony_state.dart              ColonyState value object
      creature.dart                  Creature + Species + CreatureStatus
  data/
    database.dart                    Drift tables + AppDatabase
    repositories/
      session_repository.dart        session CRUD + bedtime-history queries
      colony_repository.dart         colony state + creatures persistence
      settings_repository.dart       typed access over key/value settings
  application/
    providers.dart                   shared Riverpod providers (db, repos, engines, streams)
    session_service.dart             begin/end/log sessions; composes engine + rules; MorningResult
    onboarding_service.dart          first-run setup (settings, colony, first Somnling)
    audio_controller.dart            ambient playback + volume + fade timer
    alarm_service.dart               native alarm scheduling, snooze, ring stream
    stats_data.dart                  pure chart-dataset builders (StatsData)
  ui/
    theme.dart                       Midnight Pastel palette + ThemeData
    router.dart                      go_router routes
    common/time_format.dart          hh:mm helpers
    common/motion.dart               uiAnimationsEnabled flag (tests set false)
    temple/
      temple_screen.dart             home: scene + moon icon + slim nav + orphan recovery
      temple_scene.dart              layered Stack; tappable altar/obelisk/shrine; waypoints
      temple_structure_painter.dart  hall + per-level decorations (candles … the Eye)
      creature_widget.dart           bob/wiggle/flavor-line creature with mood variants
      species_painters.dart          parameterized CustomPainter per species × mood
      moon_phase_icon.dart           vitality-at-a-glance moon
      slim_nav_bar.dart              translucent Sleep · Stats · Library · Settings bar
    onboarding/onboarding_screen.dart
    sleep/
      sleep_tab_screen.dart          ambient player + session/manual-log entry points
      pre_sleep_sheet.dart           alarm confirm + sound + fade picker ("The Offering")
      sleeping_screen.dart           dim OLED screen with breathing void
      morning_summary_screen.dart    "Rite of Dawn" score/vitality/events
      manual_log_sheets.dart         "Log last night" + nap sheets
    alarm/wake_screen.dart           full-screen Rite of Awakening dismiss/snooze
    stats/stats_screen.dart          range selector + 4 charts ("The Obelisk")
    stats/charts.dart                fl_chart wrappers + empty states
    library/library_screen.dart      Phase-1 placeholder for the Codex
    settings/settings_screen.dart    goal/bedtime/cult name/alarm defaults
tool/generate_audio.dart             synthesizes all bundled WAVs (ambient + alarm)
assets/audio/ambient/*.wav           generated, committed
assets/audio/alarm/*.wav             generated, committed
test/                                mirrors lib/ (unit, widget, golden)
docs/manual-testing/alarm-checklist.md
```

---

### Task 1: Flutter project scaffold

**Files:**
- Create: Flutter project files in the repo root (`pubspec.yaml`, `lib/main.dart`, `android/`, `ios/`, …)

- [x] **Step 1: Create the Flutter project in the existing repo root**

Run:
```powershell
flutter create . --project-name slumber_cult --platforms=android,ios --empty
```
Expected: ends with `All done!` and a `lib/main.dart` exists. (`--empty` gives a minimal main.dart instead of the counter demo.)

- [x] **Step 2: Add dependencies**

Run:
```powershell
flutter pub add flutter_riverpod drift drift_flutter go_router just_audio alarm fl_chart permission_handler
flutter pub add --dev build_runner drift_dev sqlite3
```
Expected: each command ends with `Changed N dependencies!`. (`sqlite3` dev dep is for running Drift tests on the Windows host — see Task 9.)

- [x] **Step 3: Verify the project analyzes and builds for tests**

Run:
```powershell
flutter analyze
```
Expected: `No issues found!`

- [x] **Step 4: Commit**

```powershell
git add pubspec.yaml pubspec.lock lib android ios analysis_options.yaml .gitignore .metadata
git commit -m "chore: scaffold Flutter project with Phase 1 dependencies"
```
(Note: `flutter create` appends Flutter entries to the existing `.gitignore`; that file already contains `.superpowers/` — keep that line.)

---

### Task 2: Domain entities

**Files:**
- Create: `lib/domain/entities/score_breakdown.dart`
- Create: `lib/domain/entities/sleep_session.dart`
- Create: `lib/domain/entities/colony_state.dart`
- Create: `lib/domain/entities/creature.dart`
- Test: `test/domain/entities_test.dart`

These are pure Dart — zero Flutter imports anywhere under `lib/domain/`.

- [x] **Step 1: Write the failing tests**

```dart
// test/domain/entities_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:slumber_cult/domain/entities/colony_state.dart';
import 'package:slumber_cult/domain/entities/score_breakdown.dart';
import 'package:slumber_cult/domain/entities/sleep_session.dart';

void main() {
  group('ScoreBreakdown', () {
    test('total sums duration + consistency minus penalty, clamped to 0..100', () {
      const b = ScoreBreakdown(durationPoints: 60, consistencyPoints: 40);
      expect(b.total, 100);
      const c = ScoreBreakdown(
          durationPoints: 5, consistencyPoints: 0, disturbancePenalty: 10);
      expect(c.total, 0); // floors at 0
    });

    test('JSON round-trip preserves all fields', () {
      const b = ScoreBreakdown(
          durationPoints: 45,
          consistencyPoints: 28,
          disturbancePenalty: 0,
          coldStart: true);
      final restored = ScoreBreakdown.fromJson(b.toJson());
      expect(restored.durationPoints, 45);
      expect(restored.consistencyPoints, 28);
      expect(restored.disturbancePenalty, 0);
      expect(restored.coldStart, isTrue);
    });
  });

  group('SleepSession', () {
    test('durationMinutes from start/end', () {
      final s = SleepSession(
        startUtc: DateTime.utc(2026, 6, 10, 14, 0), // 23:00 UTC+9
        endUtc: DateTime.utc(2026, 6, 10, 22, 0),
        localOffsetMin: 540,
        type: SessionType.night,
        goalMinutes: 480,
      );
      expect(s.durationMinutes, 480);
    });

    test('bedtimeMinuteOfDay uses the experienced wall clock', () {
      final s = SleepSession(
        startUtc: DateTime.utc(2026, 6, 10, 14, 30), // 23:30 local at UTC+9
        localOffsetMin: 540,
        type: SessionType.night,
        goalMinutes: 480,
      );
      expect(s.bedtimeMinuteOfDay, 23 * 60 + 30);
    });
  });

  group('ColonyState', () {
    test('initial state matches spec', () {
      final s = ColonyState.initial();
      expect(s.vitality, 70);
      expect(s.blessings, 0);
      expect(s.nextArrivalCost, 2);
      expect(s.templeLevel, 1);
      expect(s.devotionXp, 0);
      expect(s.lowNightStreak, 0);
    });

    test('copyWith replaces only given fields', () {
      final s = ColonyState.initial().copyWith(vitality: 55.5, blessings: 3);
      expect(s.vitality, 55.5);
      expect(s.blessings, 3);
      expect(s.nextArrivalCost, 2);
    });
  });
}
```

- [x] **Step 2: Run tests to verify they fail**

Run: `flutter test test/domain/entities_test.dart`
Expected: FAIL — compilation errors (`Error: Couldn't resolve the package 'slumber_cult'` paths / classes not defined).

- [x] **Step 3: Implement the entities**

```dart
// lib/domain/entities/score_breakdown.dart
class ScoreBreakdown {
  final int durationPoints; // 0–60 normally; 0–100 when coldStart
  final int consistencyPoints; // 0–40; always 0 when coldStart
  final int disturbancePenalty; // 0 in Phase 1 (Phase 2: up to 10)
  final bool coldStart;

  const ScoreBreakdown({
    required this.durationPoints,
    required this.consistencyPoints,
    this.disturbancePenalty = 0,
    this.coldStart = false,
  });

  int get total =>
      (durationPoints + consistencyPoints - disturbancePenalty).clamp(0, 100);

  Map<String, dynamic> toJson() => {
        'durationPoints': durationPoints,
        'consistencyPoints': consistencyPoints,
        'disturbancePenalty': disturbancePenalty,
        'coldStart': coldStart,
      };

  factory ScoreBreakdown.fromJson(Map<String, dynamic> json) => ScoreBreakdown(
        durationPoints: json['durationPoints'] as int,
        consistencyPoints: json['consistencyPoints'] as int,
        disturbancePenalty: json['disturbancePenalty'] as int? ?? 0,
        coldStart: json['coldStart'] as bool? ?? false,
      );
}
```

```dart
// lib/domain/entities/sleep_session.dart
import 'score_breakdown.dart';

enum SessionType { night, nap }

class SleepSession {
  final int? id;
  final DateTime startUtc;
  final DateTime? endUtc; // null while the session is open
  final int localOffsetMin; // UTC offset in minutes, captured at session start
  final SessionType type;
  final int goalMinutes;
  final int? score; // null for naps, open, discarded-as-duplicate sessions
  final ScoreBreakdown? breakdown;

  const SleepSession({
    this.id,
    required this.startUtc,
    this.endUtc,
    required this.localOffsetMin,
    required this.type,
    required this.goalMinutes,
    this.score,
    this.breakdown,
  });

  int? get durationMinutes => endUtc?.difference(startUtc).inMinutes;

  /// Wall-clock time the user experienced at bedtime (DST/timezone safe).
  DateTime get experiencedStart =>
      startUtc.add(Duration(minutes: localOffsetMin));

  DateTime? get experiencedEnd =>
      endUtc?.add(Duration(minutes: localOffsetMin));

  int get bedtimeMinuteOfDay =>
      experiencedStart.hour * 60 + experiencedStart.minute;

  int? get wakeMinuteOfDay {
    final e = experiencedEnd;
    return e == null ? null : e.hour * 60 + e.minute;
  }
}
```

```dart
// lib/domain/entities/colony_state.dart
class ColonyState {
  final double vitality; // 0–100, EMA of nightly scores
  final int blessings; // earned by nights >= 80, spent on arrivals
  final int nextArrivalCost; // 2, then 3, 4, 5, ...
  final int templeLevel; // 1–5
  final int devotionXp;
  final int lowNightStreak; // consecutive nights ending with vitality < 30

  const ColonyState({
    required this.vitality,
    required this.blessings,
    required this.nextArrivalCost,
    required this.templeLevel,
    required this.devotionXp,
    required this.lowNightStreak,
  });

  factory ColonyState.initial() => const ColonyState(
        vitality: 70,
        blessings: 0,
        nextArrivalCost: 2,
        templeLevel: 1,
        devotionXp: 0,
        lowNightStreak: 0,
      );

  ColonyState copyWith({
    double? vitality,
    int? blessings,
    int? nextArrivalCost,
    int? templeLevel,
    int? devotionXp,
    int? lowNightStreak,
  }) =>
      ColonyState(
        vitality: vitality ?? this.vitality,
        blessings: blessings ?? this.blessings,
        nextArrivalCost: nextArrivalCost ?? this.nextArrivalCost,
        templeLevel: templeLevel ?? this.templeLevel,
        devotionXp: devotionXp ?? this.devotionXp,
        lowNightStreak: lowNightStreak ?? this.lowNightStreak,
      );
}
```

```dart
// lib/domain/entities/creature.dart
enum Species { orbling, mosskin, lanterneye, whisperwing, inkmaw, starspawn }

enum CreatureStatus { present, wandered }

class Creature {
  final int? id;
  final Species species;
  final DateTime arrivedAtUtc;
  final CreatureStatus status;

  const Creature({
    this.id,
    required this.species,
    required this.arrivedAtUtc,
    this.status = CreatureStatus.present,
  });

  Creature copyWith({CreatureStatus? status}) => Creature(
        id: id,
        species: species,
        arrivedAtUtc: arrivedAtUtc,
        status: status ?? this.status,
      );
}
```

- [x] **Step 4: Run tests to verify they pass**

Run: `flutter test test/domain/entities_test.dart`
Expected: `All tests passed!`

- [x] **Step 5: Commit**

```powershell
git add lib/domain/entities test/domain/entities_test.dart
git commit -m "feat: add domain entities (SleepSession, ScoreBreakdown, ColonyState, Creature)"
```

---

### Task 3: Circular time helpers

**Files:**
- Create: `lib/domain/circular_time.dart`
- Test: `test/domain/circular_time_test.dart`

Bedtimes straddle midnight; a plain average of 23:30 and 00:30 gives 12:00. Circular math fixes this (decision #11).

- [x] **Step 1: Write the failing tests**

```dart
// test/domain/circular_time_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:slumber_cult/domain/circular_time.dart';

void main() {
  group('circularMeanMinuteOfDay', () {
    test('identical values return that value', () {
      expect(circularMeanMinuteOfDay([1380, 1380, 1380]), 1380); // 23:00
    });

    test('values straddling midnight average to midnight', () {
      // 23:30 and 00:30 -> 00:00, NOT 12:00
      expect(circularMeanMinuteOfDay([1410, 30]), 0);
    });

    test('simple same-side average', () {
      expect(circularMeanMinuteOfDay([1320, 1380]), 1350); // 22:00 & 23:00 -> 22:30
    });
  });

  group('circularDistanceMinutes', () {
    test('plain distance on the same side', () {
      expect(circularDistanceMinutes(1380, 1320), 60);
    });

    test('wraps around midnight', () {
      expect(circularDistanceMinutes(1410, 30), 60); // 23:30 vs 00:30
    });

    test('max distance is 720', () {
      expect(circularDistanceMinutes(0, 720), 720);
    });
  });
}
```

- [x] **Step 2: Run tests to verify they fail**

Run: `flutter test test/domain/circular_time_test.dart`
Expected: FAIL — `circularMeanMinuteOfDay` not defined.

- [x] **Step 3: Implement**

```dart
// lib/domain/circular_time.dart
import 'dart:math';

/// Mean of minute-of-day values (0-1439) on the 24h circle.
/// Bedtimes straddling midnight average correctly (23:30 & 00:30 -> 00:00).
int circularMeanMinuteOfDay(List<int> minutes) {
  assert(minutes.isNotEmpty);
  var x = 0.0, y = 0.0;
  for (final m in minutes) {
    final a = m / 1440 * 2 * pi;
    x += cos(a);
    y += sin(a);
  }
  var angle = atan2(y, x);
  if (angle < 0) angle += 2 * pi;
  return (angle / (2 * pi) * 1440).round() % 1440;
}

/// Shortest distance between two minute-of-day values on the 24h circle (0-720).
int circularDistanceMinutes(int a, int b) {
  final d = (a - b).abs() % 1440;
  return min(d, 1440 - d);
}
```

- [x] **Step 4: Run tests to verify they pass**

Run: `flutter test test/domain/circular_time_test.dart`
Expected: `All tests passed!`

- [x] **Step 5: Commit**

```powershell
git add lib/domain/circular_time.dart test/domain/circular_time_test.dart
git commit -m "feat: add circular minute-of-day math for bedtime consistency"
```

---

### Task 4: SleepScoreEngine

**Files:**
- Create: `lib/domain/sleep_score_engine.dart`
- Test: `test/domain/sleep_score_engine_test.dart`

Spec §2.1: duration 60 pts (`min(actual/goal, 1) * 60`), consistency 40 pts (full within ±45 min of the rolling average of the last ≤7 scored-night bedtimes, linear to 0 at ±3h), cold start (< 3 previous scored nights) = duration-only scaled to 100.

- [x] **Step 1: Write the failing tests**

```dart
// test/domain/sleep_score_engine_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:slumber_cult/domain/sleep_score_engine.dart';

void main() {
  const engine = SleepScoreEngine();
  // Stable history: bedtime 23:00 every night.
  final steady = List<int>.filled(7, 1380);

  group('duration component', () {
    test('at goal earns full 60', () {
      final b = engine.score(
          actualMinutes: 480,
          goalMinutes: 480,
          bedtimeMinuteOfDay: 1380,
          previousBedtimes: steady);
      expect(b.durationPoints, 60);
    });

    test('half of goal earns 30', () {
      final b = engine.score(
          actualMinutes: 240,
          goalMinutes: 480,
          bedtimeMinuteOfDay: 1380,
          previousBedtimes: steady);
      expect(b.durationPoints, 30);
    });

    test('oversleep is capped at 60 (no penalty)', () {
      final b = engine.score(
          actualMinutes: 700,
          goalMinutes: 480,
          bedtimeMinuteOfDay: 1380,
          previousBedtimes: steady);
      expect(b.durationPoints, 60);
    });

    test('zero sleep earns 0 duration points', () {
      final b = engine.score(
          actualMinutes: 0,
          goalMinutes: 480,
          bedtimeMinuteOfDay: 1380,
          previousBedtimes: steady);
      expect(b.durationPoints, 0);
    });
  });

  group('consistency component', () {
    test('within +/-45 min earns full 40', () {
      final b = engine.score(
          actualMinutes: 480,
          goalMinutes: 480,
          bedtimeMinuteOfDay: 1380 + 45,
          previousBedtimes: steady);
      expect(b.consistencyPoints, 40);
      expect(b.total, 100);
    });

    test('90 min off earns 27 (linear between 45 and 180)', () {
      // 40 * (180 - 90) / (180 - 45) = 26.67 -> rounds to 27
      final b = engine.score(
          actualMinutes: 480,
          goalMinutes: 480,
          bedtimeMinuteOfDay: 1380 - 90,
          previousBedtimes: steady);
      expect(b.consistencyPoints, 27);
    });

    test('3h or more off earns 0', () {
      final b = engine.score(
          actualMinutes: 480,
          goalMinutes: 480,
          bedtimeMinuteOfDay: 1380 - 180,
          previousBedtimes: steady);
      expect(b.consistencyPoints, 0);
      expect(b.total, 60);
    });

    test('history straddling midnight is judged on the circle', () {
      // History alternates 23:30 / 00:30 -> circular mean 00:00.
      // Tonight at 00:00 is 0 min off -> full 40.
      final b = engine.score(
          actualMinutes: 480,
          goalMinutes: 480,
          bedtimeMinuteOfDay: 0,
          previousBedtimes: [1410, 30, 1410, 30, 1410, 30, 1410]);
      expect(b.consistencyPoints, 40);
    });

    test('only the 7 most recent previous bedtimes are used', () {
      // First 7 entries are 23:00; an 8th wildly different entry must be ignored.
      final history = [...List<int>.filled(7, 1380), 720];
      final b = engine.score(
          actualMinutes: 480,
          goalMinutes: 480,
          bedtimeMinuteOfDay: 1380,
          previousBedtimes: history);
      expect(b.consistencyPoints, 40);
    });
  });

  group('cold start (< 3 previous scored nights)', () {
    test('duration-only scaled to 100, flagged coldStart', () {
      final b = engine.score(
          actualMinutes: 360,
          goalMinutes: 480,
          bedtimeMinuteOfDay: 1380,
          previousBedtimes: [1380, 1390]); // only 2 prior nights
      expect(b.coldStart, isTrue);
      expect(b.durationPoints, 75); // 360/480 * 100
      expect(b.consistencyPoints, 0);
      expect(b.total, 75);
    });

    test('3 previous nights is no longer cold start', () {
      final b = engine.score(
          actualMinutes: 480,
          goalMinutes: 480,
          bedtimeMinuteOfDay: 1380,
          previousBedtimes: [1380, 1380, 1380]);
      expect(b.coldStart, isFalse);
    });
  });
}
```

- [x] **Step 2: Run tests to verify they fail**

Run: `flutter test test/domain/sleep_score_engine_test.dart`
Expected: FAIL — `SleepScoreEngine` not defined.

- [x] **Step 3: Implement**

```dart
// lib/domain/sleep_score_engine.dart
import 'circular_time.dart';
import 'entities/score_breakdown.dart';

class SleepScoreEngine {
  static const consistencyFullWindowMin = 45; // +/- minutes for full credit
  static const consistencyZeroAtMin = 180; // +/- minutes for zero credit
  static const coldStartNights = 3;
  static const rollingWindow = 7;

  const SleepScoreEngine();

  /// [previousBedtimes] are minute-of-day bedtimes of previously *scored*
  /// nights, most recent first. Only the first [rollingWindow] are used.
  ScoreBreakdown score({
    required int actualMinutes,
    required int goalMinutes,
    required int bedtimeMinuteOfDay,
    required List<int> previousBedtimes,
  }) {
    final durationRatio = (actualMinutes / goalMinutes).clamp(0.0, 1.0);

    if (previousBedtimes.length < coldStartNights) {
      return ScoreBreakdown(
        durationPoints: (durationRatio * 100).round(),
        consistencyPoints: 0,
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
    );
  }
}
```

- [x] **Step 4: Run tests to verify they pass**

Run: `flutter test test/domain/sleep_score_engine_test.dart`
Expected: `All tests passed!`

- [x] **Step 5: Commit**

```powershell
git add lib/domain/sleep_score_engine.dart test/domain/sleep_score_engine_test.dart
git commit -m "feat: add SleepScoreEngine (duration + consistency + cold start)"
```

---

### Task 5: VitalityCalculator

**Files:**
- Create: `lib/domain/vitality_calculator.dart`
- Test: `test/domain/vitality_calculator_test.dart`

Spec §2.2: `V' = 0.7·V + 0.3·S`, new users start at 70, bands Thriving/Content/Ailing/Fading. `series()` replays the EMA over a score history — the stats screen uses it to chart the vitality trend without storing history (Task 18).

- [x] **Step 1: Write the failing tests**

```dart
// test/domain/vitality_calculator_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:slumber_cult/domain/vitality_calculator.dart';

void main() {
  const calc = VitalityCalculator();

  test('EMA: next = 0.7*V + 0.3*S', () {
    expect(calc.next(current: 70, nightScore: 100), closeTo(79, 0.001));
    expect(calc.next(current: 70, nightScore: 0), closeTo(49, 0.001));
  });

  test('one bad night dents but does not sink vitality', () {
    final v = calc.next(current: 80, nightScore: 20);
    expect(v, closeTo(62, 0.001)); // still Content, not Fading
  });

  test('clamps to 0..100', () {
    expect(calc.next(current: 0, nightScore: 0), 0);
    expect(calc.next(current: 100, nightScore: 100), 100);
  });

  test('series replays EMA from the initial 70', () {
    final s = calc.series([100, 100]);
    expect(s.length, 2);
    expect(s[0], closeTo(79, 0.001));
    expect(s[1], closeTo(85.3, 0.001));
  });

  test('series of empty history is empty', () {
    expect(calc.series([]), isEmpty);
  });

  group('VitalityBand', () {
    test('band boundaries match spec', () {
      expect(VitalityBand.of(80), VitalityBand.thriving);
      expect(VitalityBand.of(79.9), VitalityBand.content);
      expect(VitalityBand.of(50), VitalityBand.content);
      expect(VitalityBand.of(49.9), VitalityBand.ailing);
      expect(VitalityBand.of(30), VitalityBand.ailing);
      expect(VitalityBand.of(29.9), VitalityBand.fading);
    });
  });
}
```

- [x] **Step 2: Run tests to verify they fail**

Run: `flutter test test/domain/vitality_calculator_test.dart`
Expected: FAIL — `VitalityCalculator` not defined.

- [x] **Step 3: Implement**

```dart
// lib/domain/vitality_calculator.dart
enum VitalityBand {
  thriving,
  content,
  ailing,
  fading;

  static VitalityBand of(double vitality) {
    if (vitality >= 80) return thriving;
    if (vitality >= 50) return content;
    if (vitality >= 30) return ailing;
    return fading;
  }
}

class VitalityCalculator {
  static const double initial = 70;

  const VitalityCalculator();

  double next({required double current, required int nightScore}) =>
      (0.7 * current + 0.3 * nightScore).clamp(0.0, 100.0);

  /// Replays the EMA over a chronological score history, starting from
  /// [initial]. Element i is the vitality after night i.
  List<double> series(List<int> scores) {
    var v = initial;
    return [for (final s in scores) v = next(current: v, nightScore: s)];
  }
}
```

- [x] **Step 4: Run tests to verify they pass**

Run: `flutter test test/domain/vitality_calculator_test.dart`
Expected: `All tests passed!`

- [x] **Step 5: Commit**

```powershell
git add lib/domain/vitality_calculator.dart test/domain/vitality_calculator_test.dart
git commit -m "feat: add VitalityCalculator EMA, bands, and series replay"
```

---

### Task 6: TempleProgression and species unlocks

**Files:**
- Create: `lib/domain/temple_progression.dart`
- Test: `test/domain/temple_progression_test.dart`

Spec §2.4 + decisions #5 and #6: XP per night = score; level thresholds 0/300/800/1500/2400; species unlock by level.

- [x] **Step 1: Write the failing tests**

```dart
// test/domain/temple_progression_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:slumber_cult/domain/entities/creature.dart';
import 'package:slumber_cult/domain/temple_progression.dart';

void main() {
  group('levelFor', () {
    test('threshold boundaries', () {
      expect(TempleProgression.levelFor(0), 1);
      expect(TempleProgression.levelFor(299), 1);
      expect(TempleProgression.levelFor(300), 2);
      expect(TempleProgression.levelFor(799), 2);
      expect(TempleProgression.levelFor(800), 3);
      expect(TempleProgression.levelFor(1500), 4);
      expect(TempleProgression.levelFor(2400), 5);
      expect(TempleProgression.levelFor(99999), 5); // level 5 is max
    });
  });

  test('xpForNight equals the night score', () {
    expect(TempleProgression.xpForNight(0), 0);
    expect(TempleProgression.xpForNight(85), 85);
  });

  group('unlockedSpecies', () {
    test('level 1 unlocks orbling and mosskin', () {
      expect(TempleProgression.unlockedSpecies(1),
          [Species.orbling, Species.mosskin]);
    });

    test('level 5 unlocks everything', () {
      expect(TempleProgression.unlockedSpecies(5), Species.values);
    });

    test('level 3 excludes inkmaw and starspawn', () {
      final unlocked = TempleProgression.unlockedSpecies(3);
      expect(unlocked, contains(Species.whisperwing));
      expect(unlocked, isNot(contains(Species.inkmaw)));
      expect(unlocked, isNot(contains(Species.starspawn)));
    });
  });
}
```

- [x] **Step 2: Run tests to verify they fail**

Run: `flutter test test/domain/temple_progression_test.dart`
Expected: FAIL — `TempleProgression` not defined.

- [x] **Step 3: Implement**

```dart
// lib/domain/temple_progression.dart
import 'entities/creature.dart';

abstract final class TempleProgression {
  /// XP required to *reach* each level; index 0 = level 1.
  static const levelThresholds = [0, 300, 800, 1500, 2400];

  static const speciesUnlockLevel = {
    Species.orbling: 1,
    Species.mosskin: 1,
    Species.lanterneye: 2,
    Species.whisperwing: 3,
    Species.inkmaw: 4,
    Species.starspawn: 5,
  };

  static int xpForNight(int nightScore) => nightScore;

  static int levelFor(int devotionXp) {
    var level = 1;
    for (var i = 0; i < levelThresholds.length; i++) {
      if (devotionXp >= levelThresholds[i]) level = i + 1;
    }
    return level;
  }

  static List<Species> unlockedSpecies(int templeLevel) => Species.values
      .where((s) => speciesUnlockLevel[s]! <= templeLevel)
      .toList();
}
```

- [x] **Step 4: Run tests to verify they pass**

Run: `flutter test test/domain/temple_progression_test.dart`
Expected: `All tests passed!`

- [x] **Step 5: Commit**

```powershell
git add lib/domain/temple_progression.dart test/domain/temple_progression_test.dart
git commit -m "feat: add temple progression (devotion XP, levels, species unlocks)"
```

---

### Task 7: ColonyRules

**Files:**
- Create: `lib/domain/colony_rules.dart`
- Test: `test/domain/colony_rules_test.dart`

The heart of the game layer (spec §2.2–2.4). One pure function takes the colony state, the creature list, and tonight's score, and returns the new state plus a list of events. The caller (SessionService, Task 13) persists state and applies events. Decisions #1–#7 apply.

Processing order inside `applyNight`: vitality → devotion XP/level → blessing → return → arrival → departure. A creature arriving tonight is only an event (not yet in the input list), so it can never be picked as tonight's wanderer.

- [x] **Step 1: Write the failing tests**

```dart
// test/domain/colony_rules_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:slumber_cult/domain/colony_rules.dart';
import 'package:slumber_cult/domain/entities/colony_state.dart';
import 'package:slumber_cult/domain/entities/creature.dart';

Creature c(int id, {Species species = Species.orbling,
    CreatureStatus status = CreatureStatus.present, int day = 1}) =>
  Creature(id: id, species: species, status: status,
      arrivedAtUtc: DateTime.utc(2026, 6, day));

void main() {
  const rules = ColonyRules();

  group('vitality and devotion', () {
    test('vitality moves by EMA and XP accrues by score', () {
      final out = rules.applyNight(
          state: ColonyState.initial(), creatures: [c(1)], nightScore: 100);
      expect(out.state.vitality, closeTo(79, 0.001));
      expect(out.state.devotionXp, 100);
      expect(out.state.templeLevel, 1);
    });

    test('crossing an XP threshold emits TempleLevelUp', () {
      final state = ColonyState.initial().copyWith(devotionXp: 250);
      final out =
          rules.applyNight(state: state, creatures: [c(1)], nightScore: 60);
      expect(out.state.devotionXp, 310);
      expect(out.state.templeLevel, 2);
      expect(out.events.whereType<TempleLevelUp>().single.newLevel, 2);
    });
  });

  group('blessings and arrivals', () {
    test('night >= 80 earns a blessing', () {
      final out = rules.applyNight(
          state: ColonyState.initial(), creatures: [c(1)], nightScore: 80);
      expect(out.state.blessings, 1);
      expect(out.events.whereType<BlessingEarned>(), hasLength(1));
    });

    test('night of 79 earns no blessing', () {
      final out = rules.applyNight(
          state: ColonyState.initial(), creatures: [c(1)], nightScore: 79);
      expect(out.state.blessings, 0);
    });

    test('reaching the arrival cost spends it and escalates the next cost', () {
      final state = ColonyState.initial().copyWith(blessings: 1); // cost is 2
      final out =
          rules.applyNight(state: state, creatures: [c(1)], nightScore: 90);
      expect(out.state.blessings, 0); // 1 + 1 earned - 2 spent
      expect(out.state.nextArrivalCost, 3);
      expect(out.events.whereType<CreatureArrived>(), hasLength(1));
    });

    test('arrival picks the unlocked species with fewest members', () {
      // Two orblings, zero mosskins at level 1 -> mosskin arrives.
      final state = ColonyState.initial().copyWith(blessings: 1);
      final out = rules.applyNight(
          state: state, creatures: [c(1), c(2)], nightScore: 90);
      final arrived = out.events.whereType<CreatureArrived>().single;
      expect(arrived.species, Species.mosskin);
    });

    test('no arrival at the population cap of 12', () {
      final full = [for (var i = 1; i <= 12; i++) c(i)];
      final state = ColonyState.initial().copyWith(blessings: 5);
      final out =
          rules.applyNight(state: state, creatures: full, nightScore: 90);
      expect(out.events.whereType<CreatureArrived>(), isEmpty);
      expect(out.state.blessings, 6); // banked, not spent
    });
  });

  group('departures', () {
    // Score 0 from vitality 30 -> 21 (< 30), builds the streak.
    test('first sub-30 night only builds the streak', () {
      final state = ColonyState.initial().copyWith(vitality: 30);
      final out = rules.applyNight(
          state: state, creatures: [c(1), c(2)], nightScore: 0);
      expect(out.state.lowNightStreak, 1);
      expect(out.events.whereType<CreatureWandered>(), isEmpty);
    });

    test('second consecutive sub-30 night wanders the newest creature', () {
      final state =
          ColonyState.initial().copyWith(vitality: 25, lowNightStreak: 1);
      final out = rules.applyNight(
          state: state,
          creatures: [c(1, day: 1), c(2, day: 5)],
          nightScore: 0);
      final wandered = out.events.whereType<CreatureWandered>().single;
      expect(wandered.creatureId, 2); // most recent arrival
      expect(out.state.lowNightStreak, 0); // streak resets after a departure
    });

    test('the last present creature never wanders', () {
      final state =
          ColonyState.initial().copyWith(vitality: 25, lowNightStreak: 1);
      final out =
          rules.applyNight(state: state, creatures: [c(1)], nightScore: 0);
      expect(out.events.whereType<CreatureWandered>(), isEmpty);
    });

    test('a good night resets the streak', () {
      final state =
          ColonyState.initial().copyWith(vitality: 60, lowNightStreak: 1);
      final out = rules.applyNight(
          state: state, creatures: [c(1), c(2)], nightScore: 80);
      expect(out.state.lowNightStreak, 0);
    });
  });

  group('returns', () {
    test('night >= 70 brings back the longest-wandered creature', () {
      final creatures = [
        c(1, day: 1, status: CreatureStatus.wandered),
        c(2, day: 3, status: CreatureStatus.wandered),
        c(3, day: 5),
      ];
      final out = rules.applyNight(
          state: ColonyState.initial(), creatures: creatures, nightScore: 70);
      final ret = out.events.whereType<CreatureReturned>().single;
      expect(ret.creatureId, 1);
    });

    test('night of 69 brings nobody back', () {
      final creatures = [c(1, status: CreatureStatus.wandered), c(2)];
      final out = rules.applyNight(
          state: ColonyState.initial(), creatures: creatures, nightScore: 69);
      expect(out.events.whereType<CreatureReturned>(), isEmpty);
    });
  });
}
```

- [x] **Step 2: Run tests to verify they fail**

Run: `flutter test test/domain/colony_rules_test.dart`
Expected: FAIL — `ColonyRules` not defined.

- [x] **Step 3: Implement**

```dart
// lib/domain/colony_rules.dart
import 'entities/colony_state.dart';
import 'entities/creature.dart';
import 'temple_progression.dart';
import 'vitality_calculator.dart';

sealed class ColonyEvent {
  const ColonyEvent();
}

class BlessingEarned extends ColonyEvent {
  const BlessingEarned();
}

class CreatureArrived extends ColonyEvent {
  final Species species;
  const CreatureArrived(this.species);
}

class CreatureReturned extends ColonyEvent {
  final int creatureId;
  const CreatureReturned(this.creatureId);
}

class CreatureWandered extends ColonyEvent {
  final int creatureId;
  const CreatureWandered(this.creatureId);
}

class TempleLevelUp extends ColonyEvent {
  final int newLevel;
  const TempleLevelUp(this.newLevel);
}

class NightOutcome {
  final ColonyState state;
  final List<ColonyEvent> events;
  const NightOutcome({required this.state, required this.events});
}

class ColonyRules {
  static const populationCap = 12;
  static const blessingScore = 80;
  static const returnScore = 70;
  static const fadingThreshold = 30.0;

  const ColonyRules();

  /// Applies one scored night. [creatures] is the full roster (present and
  /// wandered) ordered by arrival. Pure: persistence happens in the caller.
  NightOutcome applyNight({
    required ColonyState state,
    required List<Creature> creatures,
    required int nightScore,
  }) {
    final events = <ColonyEvent>[];
    var s = state;

    // 1. Vitality (EMA).
    final newVitality = const VitalityCalculator()
        .next(current: s.vitality, nightScore: nightScore);
    s = s.copyWith(vitality: newVitality);

    // 2. Devotion XP and temple level.
    final newXp = s.devotionXp + TempleProgression.xpForNight(nightScore);
    final newLevel = TempleProgression.levelFor(newXp);
    if (newLevel > s.templeLevel) events.add(TempleLevelUp(newLevel));
    s = s.copyWith(devotionXp: newXp, templeLevel: newLevel);

    // 3. Blessing for a great night.
    if (nightScore >= blessingScore) {
      s = s.copyWith(blessings: s.blessings + 1);
      events.add(const BlessingEarned());
    }

    // 4. A wanderer returns on a good night (longest-wandered first;
    //    list is arrival-ordered, so the first wandered entry qualifies).
    if (nightScore >= returnScore) {
      final wandered =
          creatures.where((cr) => cr.status == CreatureStatus.wandered);
      if (wandered.isNotEmpty) {
        events.add(CreatureReturned(wandered.first.id!));
      }
    }

    // 5. New arrival if blessings cover the cost and there is room.
    if (s.blessings >= s.nextArrivalCost &&
        creatures.length < populationCap) {
      final species = _pickSpecies(s.templeLevel, creatures);
      s = s.copyWith(
        blessings: s.blessings - s.nextArrivalCost,
        nextArrivalCost: s.nextArrivalCost + 1,
      );
      events.add(CreatureArrived(species));
    }

    // 6. Departure after two consecutive sub-30 nights (never the last one).
    if (newVitality < fadingThreshold) {
      final streak = s.lowNightStreak + 1;
      final present = creatures
          .where((cr) => cr.status == CreatureStatus.present)
          .toList();
      if (streak >= 2 && present.length > 1) {
        events.add(CreatureWandered(present.last.id!)); // newest arrival
        s = s.copyWith(lowNightStreak: 0);
      } else {
        s = s.copyWith(lowNightStreak: streak);
      }
    } else {
      s = s.copyWith(lowNightStreak: 0);
    }

    return NightOutcome(state: s, events: events);
  }

  Species _pickSpecies(int templeLevel, List<Creature> creatures) {
    final unlocked = TempleProgression.unlockedSpecies(templeLevel);
    var best = unlocked.first;
    var bestCount = 1 << 30;
    for (final sp in unlocked) {
      final count = creatures.where((cr) => cr.species == sp).length;
      if (count < bestCount) {
        best = sp;
        bestCount = count;
      }
    }
    return best;
  }
}
```

- [x] **Step 4: Run tests to verify they pass**

Run: `flutter test test/domain/colony_rules_test.dart`
Expected: `All tests passed!`

- [x] **Step 5: Commit**

```powershell
git add lib/domain/colony_rules.dart test/domain/colony_rules_test.dart
git commit -m "feat: add ColonyRules (blessings, arrivals, departures, returns)"
```

---

### Task 8: Session validation

**Files:**
- Create: `lib/domain/session_validation.dart`
- Test: `test/domain/session_validation_test.dart`

Spec §6: sessions under 30 minutes are false starts (discard, never score); durations cap at 14h (ask the user to trim the wake time).

- [x] **Step 1: Write the failing tests**

```dart
// test/domain/session_validation_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:slumber_cult/domain/session_validation.dart';

void main() {
  final start = DateTime.utc(2026, 6, 10, 22, 0);

  test('under 30 minutes is a false start', () {
    final check = checkNightSession(
        startUtc: start, endUtc: start.add(const Duration(minutes: 29)));
    expect(check, isA<FalseStart>());
  });

  test('exactly 30 minutes is valid', () {
    final check = checkNightSession(
        startUtc: start, endUtc: start.add(const Duration(minutes: 30)));
    expect(check, isA<SessionOk>());
  });

  test('exactly 14 hours is valid', () {
    final check = checkNightSession(
        startUtc: start, endUtc: start.add(const Duration(hours: 14)));
    expect(check, isA<SessionOk>());
  });

  test('over 14 hours suggests a trimmed end time', () {
    final check = checkNightSession(
        startUtc: start, endUtc: start.add(const Duration(hours: 20)));
    expect(check, isA<OverlongSession>());
    expect((check as OverlongSession).suggestedEndUtc,
        start.add(const Duration(hours: 14)));
  });
}
```

- [x] **Step 2: Run tests to verify they fail**

Run: `flutter test test/domain/session_validation_test.dart`
Expected: FAIL — `checkNightSession` not defined.

- [x] **Step 3: Implement**

```dart
// lib/domain/session_validation.dart
const falseStartMaxMinutes = 30;
const sessionCapMinutes = 14 * 60;

sealed class SessionCheck {
  const SessionCheck();
}

class FalseStart extends SessionCheck {
  const FalseStart();
}

class OverlongSession extends SessionCheck {
  final DateTime suggestedEndUtc;
  const OverlongSession(this.suggestedEndUtc);
}

class SessionOk extends SessionCheck {
  const SessionOk();
}

SessionCheck checkNightSession({
  required DateTime startUtc,
  required DateTime endUtc,
}) {
  final minutes = endUtc.difference(startUtc).inMinutes;
  if (minutes < falseStartMaxMinutes) return const FalseStart();
  if (minutes > sessionCapMinutes) {
    return OverlongSession(
        startUtc.add(const Duration(minutes: sessionCapMinutes)));
  }
  return const SessionOk();
}
```

- [x] **Step 4: Run tests to verify they pass**

Run: `flutter test test/domain/session_validation_test.dart`
Expected: `All tests passed!`

- [x] **Step 5: Commit**

```powershell
git add lib/domain/session_validation.dart test/domain/session_validation_test.dart
git commit -m "feat: add session validation (false starts, 14h cap)"
```

---

### Task 9: Drift database

**Files:**
- Create: `lib/data/database.dart`
- Create: `test/helpers/test_db.dart`
- Generated: `lib/data/database.g.dart` (committed)
- Test: `test/data/database_test.dart`
- Modify: `.gitignore` (add `sqlite3.dll`)

Spec §5 data model, with decision #10's deltas. Generated Drift data classes are renamed (`SleepSessionRow`, etc.) so they don't collide with the domain entities.

**Drift datetime gotcha:** Drift stores `DateTime` as Unix seconds and reads them back as *local-flagged* `DateTime`s. The instant is preserved but the UTC flag is lost — every repository read must call `.toUtc()` before the value reaches domain code, or the wall-clock math in `SleepSession.experiencedStart` double-shifts.

- [ ] **Step 1: Write the failing test and the test-DB helper**

```dart
// test/helpers/test_db.dart
import 'dart:ffi';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:slumber_cult/data/database.dart';
import 'package:sqlite3/open.dart';

/// In-memory database for tests. On Windows hosts the sqlite3 native library
/// is not bundled; if a sqlite3.dll sits in the project root, use it.
AppDatabase openTestDb() {
  if (Platform.isWindows) {
    final dll = File('sqlite3.dll');
    if (dll.existsSync()) {
      open.overrideFor(OperatingSystem.windows,
          () => DynamicLibrary.open(dll.absolute.path));
    }
  }
  return AppDatabase.forTesting(NativeDatabase.memory());
}
```

```dart
// test/data/database_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:slumber_cult/data/database.dart';
import 'package:slumber_cult/domain/entities/sleep_session.dart';

import '../helpers/test_db.dart';

void main() {
  late AppDatabase db;
  setUp(() => db = openTestDb());
  tearDown(() => db.close());

  test('sleep session rows round-trip with the instant preserved', () async {
    final start = DateTime.utc(2026, 6, 10, 14, 0);
    final id = await db.into(db.sleepSessions).insert(
        SleepSessionsCompanion.insert(
            startUtc: start,
            localOffsetMin: 540,
            type: SessionType.night,
            goalMinutes: 480));
    final row = await (db.select(db.sleepSessions)
          ..where((t) => t.id.equals(id)))
        .getSingle();
    expect(row.startUtc.toUtc(), start); // instant survives; flag may not
    expect(row.endUtc, null);
    expect(row.type, SessionType.night);
  });

  test('colony state row 1 upserts as a singleton', () async {
    await db.into(db.colonyStates).insertOnConflictUpdate(ColonyStateRow(
        id: 1,
        vitality: 70,
        blessings: 0,
        nextArrivalCost: 2,
        templeLevel: 1,
        devotionXp: 0,
        lowNightStreak: 0));
    await db.into(db.colonyStates).insertOnConflictUpdate(ColonyStateRow(
        id: 1,
        vitality: 79,
        blessings: 1,
        nextArrivalCost: 2,
        templeLevel: 1,
        devotionXp: 100,
        lowNightStreak: 0));
    final rows = await db.select(db.colonyStates).get();
    expect(rows, hasLength(1));
    expect(rows.single.vitality, 79);
  });
}
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `flutter test test/data/database_test.dart`
Expected: FAIL — `lib/data/database.dart` doesn't exist.

- [ ] **Step 3: Implement the database and run codegen**

```dart
// lib/data/database.dart
import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../domain/entities/creature.dart';
import '../domain/entities/sleep_session.dart';

part 'database.g.dart';

@DataClassName('SleepSessionRow')
class SleepSessions extends Table {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get startUtc => dateTime()();
  DateTimeColumn get endUtc => dateTime().nullable()();
  IntColumn get localOffsetMin => integer()();
  TextColumn get type => textEnum<SessionType>()();
  IntColumn get goalMinutes => integer()();
  IntColumn get score => integer().nullable()();
  TextColumn get scoreBreakdown => text().nullable()(); // ScoreBreakdown JSON
}

@DataClassName('ColonyStateRow')
class ColonyStates extends Table {
  IntColumn get id => integer()(); // always 1 — singleton row
  RealColumn get vitality => real()();
  IntColumn get blessings => integer()();
  IntColumn get nextArrivalCost => integer()();
  IntColumn get templeLevel => integer()();
  IntColumn get devotionXp => integer()();
  IntColumn get lowNightStreak => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('CreatureRow')
class Creatures extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get species => textEnum<Species>()();
  DateTimeColumn get arrivedAtUtc => dateTime()();
  TextColumn get status => textEnum<CreatureStatus>()();
}

@DataClassName('SettingRow')
class SettingsKv extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

@DriftDatabase(tables: [SleepSessions, ColonyStates, Creatures, SettingsKv])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(driftDatabase(name: 'slumber_cult'));
  AppDatabase.forTesting(super.e);

  @override
  int get schemaVersion => 1;
}
```

Run codegen:
```powershell
dart run build_runner build --delete-conflicting-outputs
```
Expected: `Succeeded after Xs with N outputs` and `lib/data/database.g.dart` exists.

- [ ] **Step 4: Run the test to verify it passes (Windows sqlite3.dll step if needed)**

Run: `flutter test test/data/database_test.dart`

If it fails with `Failed to load dynamic library 'sqlite3.dll'`: download "Precompiled Binaries for Windows → 64-bit DLL (x64) for SQLite" from https://www.sqlite.org/download.html, extract `sqlite3.dll` into the project root, and add a line `sqlite3.dll` to `.gitignore`. Then re-run.

Expected: `All tests passed!`

- [ ] **Step 5: Commit**

```powershell
git add lib/data/database.dart lib/data/database.g.dart test/helpers/test_db.dart test/data/database_test.dart .gitignore
git commit -m "feat: add Drift database (sessions, colony, creatures, settings)"
```

---

### Task 10: Repositories

**Files:**
- Create: `lib/data/repositories/session_repository.dart`
- Create: `lib/data/repositories/colony_repository.dart`
- Create: `lib/data/repositories/settings_repository.dart`
- Test: `test/data/repositories_test.dart`

Repositories map Drift rows to domain entities (always `.toUtc()` on datetimes — see Task 9) and own all queries. `AlarmConfig` lives with the settings repository because it is pure persisted configuration.

- [ ] **Step 1: Write the failing tests**

```dart
// test/data/repositories_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:slumber_cult/data/database.dart';
import 'package:slumber_cult/data/repositories/colony_repository.dart';
import 'package:slumber_cult/data/repositories/session_repository.dart';
import 'package:slumber_cult/data/repositories/settings_repository.dart';
import 'package:slumber_cult/domain/entities/colony_state.dart';
import 'package:slumber_cult/domain/entities/creature.dart';
import 'package:slumber_cult/domain/entities/score_breakdown.dart';
import 'package:slumber_cult/domain/entities/sleep_session.dart';

import '../helpers/test_db.dart';

void main() {
  late AppDatabase db;
  late SessionRepository sessions;
  late ColonyRepository colony;
  late SettingsRepository settings;

  setUp(() {
    db = openTestDb();
    sessions = SessionRepository(db);
    colony = ColonyRepository(db);
    settings = SettingsRepository(db);
  });
  tearDown(() => db.close());

  // Inserts a completed, scored night starting at [startUtc] (UTC+0 offset).
  Future<void> scoredNight(DateTime startUtc, {int score = 80}) =>
      sessions.insertCompleted(SleepSession(
        startUtc: startUtc,
        endUtc: startUtc.add(const Duration(hours: 8)),
        localOffsetMin: 0,
        type: SessionType.night,
        goalMinutes: 480,
        score: score,
        breakdown:
            const ScoreBreakdown(durationPoints: 60, consistencyPoints: 20),
      ));

  group('SessionRepository', () {
    test('start, find open, complete, then no open session', () async {
      final id = await sessions.startSession(
          startUtc: DateTime.utc(2026, 6, 10, 22),
          localOffsetMin: 0,
          type: SessionType.night,
          goalMinutes: 480);
      final open = (await sessions.openSession())!;
      expect(open.id, id);
      expect(open.startUtc.isUtc, isTrue); // repository normalizes to UTC

      await sessions.completeSession(id,
          endUtc: DateTime.utc(2026, 6, 11, 6),
          score: 95,
          breakdown:
              const ScoreBreakdown(durationPoints: 60, consistencyPoints: 35));
      expect(await sessions.openSession(), isNull);

      final all = await sessions.allCompleted();
      expect(all.single.score, 95);
      expect(all.single.breakdown!.consistencyPoints, 35);
    });

    test('discardSession deletes the row', () async {
      final id = await sessions.startSession(
          startUtc: DateTime.utc(2026, 6, 10, 22),
          localOffsetMin: 0,
          type: SessionType.night,
          goalMinutes: 480);
      await sessions.discardSession(id);
      expect(await sessions.openSession(), isNull);
      expect(await sessions.allCompleted(), isEmpty);
    });

    test('recentNightBedtimes: scored nights only, most recent first', () async {
      await scoredNight(DateTime.utc(2026, 6, 8, 22, 0)); // bed 22:00
      await scoredNight(DateTime.utc(2026, 6, 9, 23, 0)); // bed 23:00
      // A nap and an unscored night must be excluded.
      await sessions.insertCompleted(SleepSession(
          startUtc: DateTime.utc(2026, 6, 9, 13),
          endUtc: DateTime.utc(2026, 6, 9, 14),
          localOffsetMin: 0,
          type: SessionType.nap,
          goalMinutes: 480));
      await sessions.insertCompleted(SleepSession(
          startUtc: DateTime.utc(2026, 6, 7, 21),
          endUtc: DateTime.utc(2026, 6, 8, 5),
          localOffsetMin: 0,
          type: SessionType.night,
          goalMinutes: 480)); // no score
      final bedtimes = await sessions.recentNightBedtimes();
      expect(bedtimes, [23 * 60, 22 * 60]);
    });

    test('hasScoredNightEndingOn matches the experienced wake date', () async {
      await scoredNight(DateTime.utc(2026, 6, 9, 22)); // wakes Jun 10 06:00
      expect(await sessions.hasScoredNightEndingOn(DateTime(2026, 6, 10)),
          isTrue);
      expect(await sessions.hasScoredNightEndingOn(DateTime(2026, 6, 11)),
          isFalse);
    });
  });

  group('ColonyRepository', () {
    test('state round-trips through the singleton row', () async {
      expect(await colony.getState(), isNull);
      await colony.saveState(ColonyState.initial().copyWith(vitality: 81.5));
      final s = (await colony.getState())!;
      expect(s.vitality, 81.5);
      expect(s.nextArrivalCost, 2);
    });

    test('creatures are ordered by arrival and update status', () async {
      final late = await colony.addCreature(
          Species.mosskin, DateTime.utc(2026, 6, 5));
      final early = await colony.addCreature(
          Species.orbling, DateTime.utc(2026, 6, 1));
      final roster = await colony.getCreatures();
      expect(roster.map((c) => c.id), [early, late]);

      await colony.setCreatureStatus(late, CreatureStatus.wandered);
      final updated = await colony.getCreatures();
      expect(updated.last.status, CreatureStatus.wandered);
    });
  });

  group('SettingsRepository', () {
    test('returns documented defaults when unset', () async {
      expect(await settings.goalMinutes(), 480);
      expect(await settings.typicalBedtimeMinute(), 1380);
      expect(await settings.cultName(), 'The Drowsing');
      expect(await settings.onboardingComplete(), isFalse);
      final alarm = await settings.alarmConfig();
      expect(alarm.hour, 7);
      expect(alarm.weekdays, {1, 2, 3, 4, 5});
    });

    test('set/get round-trips, including empty alarm weekdays', () async {
      await settings.setGoalMinutes(450);
      await settings.setOnboardingComplete(true);
      await settings.setAlarmConfig(AlarmConfig.defaults
          .copyWith(weekdays: <int>{}, snoozeMinutes: 5));
      expect(await settings.goalMinutes(), 450);
      expect(await settings.onboardingComplete(), isTrue);
      final alarm = await settings.alarmConfig();
      expect(alarm.weekdays, isEmpty);
      expect(alarm.snoozeMinutes, 5);
    });
  });
}
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `flutter test test/data/repositories_test.dart`
Expected: FAIL — repository files don't exist.

- [ ] **Step 3: Implement the three repositories**

```dart
// lib/data/repositories/session_repository.dart
import 'dart:convert';

import 'package:drift/drift.dart';

import '../../domain/entities/score_breakdown.dart';
import '../../domain/entities/sleep_session.dart';
import '../database.dart';

class SessionRepository {
  final AppDatabase db;
  SessionRepository(this.db);

  SleepSession _map(SleepSessionRow row) => SleepSession(
        id: row.id,
        startUtc: row.startUtc.toUtc(),
        endUtc: row.endUtc?.toUtc(),
        localOffsetMin: row.localOffsetMin,
        type: row.type,
        goalMinutes: row.goalMinutes,
        score: row.score,
        breakdown: row.scoreBreakdown == null
            ? null
            : ScoreBreakdown.fromJson(
                jsonDecode(row.scoreBreakdown!) as Map<String, dynamic>),
      );

  Future<int> startSession({
    required DateTime startUtc,
    required int localOffsetMin,
    required SessionType type,
    required int goalMinutes,
  }) =>
      db.into(db.sleepSessions).insert(SleepSessionsCompanion.insert(
            startUtc: startUtc,
            localOffsetMin: localOffsetMin,
            type: type,
            goalMinutes: goalMinutes,
          ));

  /// The open (endUtc == null) session, if any. At most one exists.
  Future<SleepSession?> openSession() async {
    final row = await (db.select(db.sleepSessions)
          ..where((t) => t.endUtc.isNull()))
        .getSingleOrNull();
    return row == null ? null : _map(row);
  }

  Future<void> completeSession(
    int id, {
    required DateTime endUtc,
    int? score,
    ScoreBreakdown? breakdown,
  }) =>
      (db.update(db.sleepSessions)..where((t) => t.id.equals(id)))
          .write(SleepSessionsCompanion(
        endUtc: Value(endUtc),
        score: Value(score),
        scoreBreakdown:
            Value(breakdown == null ? null : jsonEncode(breakdown.toJson())),
      ));

  Future<void> discardSession(int id) =>
      (db.delete(db.sleepSessions)..where((t) => t.id.equals(id))).go();

  /// Inserts an already-finished session (manual logs and naps).
  Future<int> insertCompleted(SleepSession s) =>
      db.into(db.sleepSessions).insert(SleepSessionsCompanion.insert(
            startUtc: s.startUtc,
            endUtc: Value(s.endUtc),
            localOffsetMin: s.localOffsetMin,
            type: s.type,
            goalMinutes: s.goalMinutes,
            score: Value(s.score),
            scoreBreakdown: Value(s.breakdown == null
                ? null
                : jsonEncode(s.breakdown!.toJson())),
          ));

  /// Bedtimes (minute-of-day, experienced wall clock) of scored nights,
  /// most recent first. Excludes naps, unscored sessions, and [excludeId].
  Future<List<int>> recentNightBedtimes({int limit = 7, int? excludeId}) async {
    final query = db.select(db.sleepSessions)
      ..where(
          (t) => t.type.equalsValue(SessionType.night) & t.score.isNotNull())
      ..orderBy([(t) => OrderingTerm.desc(t.startUtc)])
      ..limit(limit + 1); // one spare in case excludeId is in range
    final rows = await query.get();
    return rows
        .where((r) => r.id != excludeId)
        .take(limit)
        .map((r) => _map(r).bedtimeMinuteOfDay)
        .toList();
  }

  /// All completed sessions (nights and naps), oldest first.
  Future<List<SleepSession>> allCompleted() async {
    final rows = await (db.select(db.sleepSessions)
          ..where((t) => t.endUtc.isNotNull())
          ..orderBy([(t) => OrderingTerm.asc(t.startUtc)]))
        .get();
    return rows.map(_map).toList();
  }

  Stream<List<SleepSession>> watchCompleted() => (db.select(db.sleepSessions)
        ..where((t) => t.endUtc.isNotNull())
        ..orderBy([(t) => OrderingTerm.asc(t.startUtc)]))
      .watch()
      .map((rows) => rows.map(_map).toList());

  /// True if a scored night already ended on the given experienced
  /// (wall-clock) date. Enforces "one scored night per calendar night".
  Future<bool> hasScoredNightEndingOn(DateTime experiencedDate) async {
    final rows = await (db.select(db.sleepSessions)
          ..where((t) =>
              t.type.equalsValue(SessionType.night) & t.score.isNotNull()))
        .get();
    return rows.map(_map).any((s) {
      final e = s.experiencedEnd;
      return e != null &&
          e.year == experiencedDate.year &&
          e.month == experiencedDate.month &&
          e.day == experiencedDate.day;
    });
  }
}
```

```dart
// lib/data/repositories/colony_repository.dart
import 'package:drift/drift.dart';

import '../../domain/entities/colony_state.dart';
import '../../domain/entities/creature.dart';
import '../database.dart';

class ColonyRepository {
  final AppDatabase db;
  ColonyRepository(this.db);

  ColonyState _mapState(ColonyStateRow r) => ColonyState(
        vitality: r.vitality,
        blessings: r.blessings,
        nextArrivalCost: r.nextArrivalCost,
        templeLevel: r.templeLevel,
        devotionXp: r.devotionXp,
        lowNightStreak: r.lowNightStreak,
      );

  Creature _mapCreature(CreatureRow r) => Creature(
        id: r.id,
        species: r.species,
        arrivedAtUtc: r.arrivedAtUtc.toUtc(),
        status: r.status,
      );

  Future<ColonyState?> getState() async {
    final row = await db.select(db.colonyStates).getSingleOrNull();
    return row == null ? null : _mapState(row);
  }

  Future<void> saveState(ColonyState s) =>
      db.into(db.colonyStates).insertOnConflictUpdate(ColonyStateRow(
            id: 1,
            vitality: s.vitality,
            blessings: s.blessings,
            nextArrivalCost: s.nextArrivalCost,
            templeLevel: s.templeLevel,
            devotionXp: s.devotionXp,
            lowNightStreak: s.lowNightStreak,
          ));

  Stream<ColonyState?> watchState() => db
      .select(db.colonyStates)
      .watchSingleOrNull()
      .map((r) => r == null ? null : _mapState(r));

  /// Roster ordered by arrival, then id — the order ColonyRules expects.
  Future<List<Creature>> getCreatures() async {
    final rows = await (db.select(db.creatures)
          ..orderBy([
            (t) => OrderingTerm.asc(t.arrivedAtUtc),
            (t) => OrderingTerm.asc(t.id),
          ]))
        .get();
    return rows.map(_mapCreature).toList();
  }

  Stream<List<Creature>> watchCreatures() => (db.select(db.creatures)
        ..orderBy([
          (t) => OrderingTerm.asc(t.arrivedAtUtc),
          (t) => OrderingTerm.asc(t.id),
        ]))
      .watch()
      .map((rows) => rows.map(_mapCreature).toList());

  Future<int> addCreature(Species species, DateTime arrivedAtUtc) =>
      db.into(db.creatures).insert(CreaturesCompanion.insert(
            species: species,
            arrivedAtUtc: arrivedAtUtc,
            status: CreatureStatus.present,
          ));

  Future<void> setCreatureStatus(int id, CreatureStatus status) =>
      (db.update(db.creatures)..where((t) => t.id.equals(id)))
          .write(CreaturesCompanion(status: Value(status)));
}
```

```dart
// lib/data/repositories/settings_repository.dart
import '../database.dart';

class AlarmConfig {
  final bool enabled;
  final int hour; // 0–23
  final int minute; // 0–59
  final Set<int> weekdays; // DateTime.monday..sunday; empty = one-shot
  final String soundAsset;
  final int snoozeMinutes;

  const AlarmConfig({
    required this.enabled,
    required this.hour,
    required this.minute,
    required this.weekdays,
    required this.soundAsset,
    required this.snoozeMinutes,
  });

  static const defaults = AlarmConfig(
    enabled: true,
    hour: 7,
    minute: 0,
    weekdays: {1, 2, 3, 4, 5},
    soundAsset: 'assets/audio/alarm/soft_bells.wav',
    snoozeMinutes: 9,
  );

  AlarmConfig copyWith({
    bool? enabled,
    int? hour,
    int? minute,
    Set<int>? weekdays,
    String? soundAsset,
    int? snoozeMinutes,
  }) =>
      AlarmConfig(
        enabled: enabled ?? this.enabled,
        hour: hour ?? this.hour,
        minute: minute ?? this.minute,
        weekdays: weekdays ?? this.weekdays,
        soundAsset: soundAsset ?? this.soundAsset,
        snoozeMinutes: snoozeMinutes ?? this.snoozeMinutes,
      );
}

class SettingsRepository {
  final AppDatabase db;
  SettingsRepository(this.db);

  Future<String?> _get(String key) async {
    final row = await (db.select(db.settingsKv)
          ..where((t) => t.key.equals(key)))
        .getSingleOrNull();
    return row?.value;
  }

  Future<void> _set(String key, String value) => db
      .into(db.settingsKv)
      .insertOnConflictUpdate(SettingRow(key: key, value: value));

  Future<int> goalMinutes() async =>
      int.parse(await _get('goalMinutes') ?? '480');
  Future<void> setGoalMinutes(int v) => _set('goalMinutes', '$v');

  Future<int> typicalBedtimeMinute() async =>
      int.parse(await _get('typicalBedtimeMinute') ?? '1380');
  Future<void> setTypicalBedtimeMinute(int v) =>
      _set('typicalBedtimeMinute', '$v');

  Future<String> cultName() async => await _get('cultName') ?? 'The Drowsing';
  Future<void> setCultName(String v) => _set('cultName', v);

  Future<bool> onboardingComplete() async =>
      (await _get('onboardingComplete')) == 'true';
  Future<void> setOnboardingComplete(bool v) =>
      _set('onboardingComplete', '$v');

  Future<AlarmConfig> alarmConfig() async {
    final d = AlarmConfig.defaults;
    final weekdaysCsv = await _get('alarmWeekdays');
    return AlarmConfig(
      enabled: (await _get('alarmEnabled') ?? '${d.enabled}') == 'true',
      hour: int.parse(await _get('alarmHour') ?? '${d.hour}'),
      minute: int.parse(await _get('alarmMinute') ?? '${d.minute}'),
      weekdays: weekdaysCsv == null
          ? d.weekdays
          : weekdaysCsv.isEmpty
              ? <int>{}
              : weekdaysCsv.split(',').map(int.parse).toSet(),
      soundAsset: await _get('alarmSound') ?? d.soundAsset,
      snoozeMinutes:
          int.parse(await _get('snoozeMinutes') ?? '${d.snoozeMinutes}'),
    );
  }

  Future<void> setAlarmConfig(AlarmConfig c) async {
    await _set('alarmEnabled', '${c.enabled}');
    await _set('alarmHour', '${c.hour}');
    await _set('alarmMinute', '${c.minute}');
    await _set('alarmWeekdays', c.weekdays.join(','));
    await _set('alarmSound', c.soundAsset);
    await _set('snoozeMinutes', '${c.snoozeMinutes}');
  }
}
```

- [ ] **Step 4: Run tests to verify they pass**

Run: `flutter test test/data/repositories_test.dart`
Expected: `All tests passed!`

- [ ] **Step 5: Commit**

```powershell
git add lib/data/repositories test/data/repositories_test.dart
git commit -m "feat: add session, colony, and settings repositories"
```

---

### Task 11: Theme, router, and app shell

**Files:**
- Create: `lib/ui/theme.dart`
- Create: `lib/ui/common/time_format.dart`
- Create: `lib/ui/common/motion.dart`
- Create: `lib/ui/temple/slim_nav_bar.dart`
- Create: `lib/ui/temple/temple_screen.dart` (basic version — Task 19 adds the full scene)
- Create: `lib/ui/router.dart`
- Create: `lib/application/providers.dart`
- Modify: `lib/main.dart` (replace the `flutter create --empty` placeholder entirely)
- Test: `test/ui/app_shell_test.dart`

The router starts with inline `_StubScreen`s for Sleep/Stats/Library/Settings/Onboarding; later tasks replace each stub with the real screen (12: onboarding · 15: sleep · 18: stats · 21: library + settings).

- [ ] **Step 1: Write the failing widget tests**

```dart
// test/ui/app_shell_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slumber_cult/application/providers.dart';
import 'package:slumber_cult/ui/common/motion.dart';
import 'package:slumber_cult/ui/router.dart';
import 'package:slumber_cult/ui/temple/slim_nav_bar.dart';
import 'package:slumber_cult/ui/theme.dart';

import '../helpers/test_db.dart';

void main() {
  setUp(() => uiAnimationsEnabled = false);

  testWidgets('onboarded user lands on the temple with the slim nav',
      (tester) async {
    final db = openTestDb();
    addTearDown(db.close);
    await tester.pumpWidget(ProviderScope(
      overrides: [databaseProvider.overrideWithValue(db)],
      child: MaterialApp.router(
          theme: buildTheme(), routerConfig: buildRouter(onboarded: true)),
    ));
    await tester.pumpAndSettle();
    expect(find.byType(SlimNavBar), findsOneWidget);
    expect(find.byIcon(Icons.nightlight_round), findsOneWidget);
    expect(find.byIcon(Icons.insights), findsOneWidget);
    expect(find.byIcon(Icons.menu_book), findsOneWidget);
    expect(find.byIcon(Icons.settings), findsOneWidget);
  });

  testWidgets('new user lands on onboarding', (tester) async {
    final db = openTestDb();
    addTearDown(db.close);
    await tester.pumpWidget(ProviderScope(
      overrides: [databaseProvider.overrideWithValue(db)],
      child: MaterialApp.router(
          theme: buildTheme(), routerConfig: buildRouter(onboarded: false)),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Onboarding'), findsOneWidget); // stub until Task 12
  });
}
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `flutter test test/ui/app_shell_test.dart`
Expected: FAIL — `providers.dart`, `router.dart`, `theme.dart` don't exist.

- [ ] **Step 3: Implement theme, providers, nav, temple shell, router, main**

```dart
// lib/ui/theme.dart
import 'package:flutter/material.dart';

/// Midnight Pastel (spec §1/§5): deep indigo nights, soft lavender,
/// warm candle-gold, mint accents.
abstract final class Palette {
  static const night900 = Color(0xFF0F0C1A);
  static const night700 = Color(0xFF1B1530);
  static const night500 = Color(0xFF241B3E);
  static const night300 = Color(0xFF3A2D63);
  static const lavenderDim = Color(0xFF5A4A8F);
  static const lavender = Color(0xFFB39DF1);
  static const candleGold = Color(0xFFFFE9A8);
  static const mint = Color(0xFF9FEBD6);
  static const textPrimary = Color(0xFFEDE8FA);
  static const textSecondary = Color(0xFF8D80B8);
}

ThemeData buildTheme() {
  const scheme = ColorScheme.dark(
    primary: Palette.lavender,
    secondary: Palette.candleGold,
    tertiary: Palette.mint,
    surface: Palette.night700,
    onSurface: Palette.textPrimary,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: Palette.night900,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      foregroundColor: Palette.textPrimary,
      elevation: 0,
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: Palette.night300,
      contentTextStyle: TextStyle(color: Palette.textPrimary),
    ),
  );
}
```

```dart
// lib/ui/common/time_format.dart
String hhmm(DateTime t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

String minuteOfDayLabel(int minuteOfDay) =>
    '${(minuteOfDay ~/ 60).toString().padLeft(2, '0')}:'
    '${(minuteOfDay % 60).toString().padLeft(2, '0')}';

String durationLabel(int minutes) =>
    '${minutes ~/ 60}h ${(minutes % 60).toString().padLeft(2, '0')}m';
```

```dart
// lib/ui/common/motion.dart

/// Master switch for looping UI animation (creature bobbing, wandering,
/// the breathing void). Widget tests set this to false so repeating
/// AnimationControllers and timers never start — otherwise pumpAndSettle
/// would hang forever.
bool uiAnimationsEnabled = true;
```

```dart
// lib/application/providers.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/database.dart';
import '../data/repositories/colony_repository.dart';
import '../data/repositories/session_repository.dart';
import '../data/repositories/settings_repository.dart';
import '../domain/colony_rules.dart';
import '../domain/entities/colony_state.dart';
import '../domain/entities/creature.dart';
import '../domain/sleep_score_engine.dart';

/// Overridden with a real instance in main() and in tests.
final databaseProvider = Provider<AppDatabase>(
    (ref) => throw UnimplementedError('override databaseProvider'));

final sessionRepositoryProvider =
    Provider((ref) => SessionRepository(ref.watch(databaseProvider)));
final colonyRepositoryProvider =
    Provider((ref) => ColonyRepository(ref.watch(databaseProvider)));
final settingsRepositoryProvider =
    Provider((ref) => SettingsRepository(ref.watch(databaseProvider)));

final scoreEngineProvider = Provider((_) => const SleepScoreEngine());
final colonyRulesProvider = Provider((_) => const ColonyRules());

final colonyStateProvider = StreamProvider<ColonyState?>(
    (ref) => ref.watch(colonyRepositoryProvider).watchState());
final creaturesProvider = StreamProvider<List<Creature>>(
    (ref) => ref.watch(colonyRepositoryProvider).watchCreatures());
```

```dart
// lib/ui/temple/slim_nav_bar.dart
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme.dart';

class SlimNavBar extends StatelessWidget {
  final String currentRoute;
  const SlimNavBar({super.key, required this.currentRoute});

  static const items = [
    (route: '/sleep', icon: Icons.nightlight_round, label: 'Sleep'),
    (route: '/stats', icon: Icons.insights, label: 'Stats'),
    (route: '/library', icon: Icons.menu_book, label: 'Library'),
    (route: '/settings', icon: Icons.settings, label: 'Settings'),
  ];

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
        child: Container(
          height: 56,
          color: Palette.night700.withValues(alpha: 0.75),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              for (final item in items)
                IconButton(
                  tooltip: item.label,
                  icon: Icon(item.icon,
                      color: currentRoute == item.route
                          ? Palette.candleGold
                          : Palette.textSecondary),
                  onPressed: () => context.go(item.route),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
```

```dart
// lib/ui/temple/temple_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../theme.dart';
import 'slim_nav_bar.dart';

/// Basic shell version. Task 19 replaces the body with the full temple scene
/// (creatures, tappable altar/obelisk/shrine, moon-phase icon).
class TempleScreen extends ConsumerWidget {
  const TempleScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Palette.night900, Palette.night500],
                ),
              ),
              child: const SafeArea(
                child: Center(
                  child: Text('The temple awaits…',
                      style: TextStyle(color: Palette.textSecondary)),
                ),
              ),
            ),
          ),
          const SlimNavBar(currentRoute: '/'),
        ],
      ),
    );
  }
}
```

```dart
// lib/ui/router.dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'temple/slim_nav_bar.dart';
import 'temple/temple_screen.dart';
import 'theme.dart';

GoRouter buildRouter({required bool onboarded}) => GoRouter(
      initialLocation: onboarded ? '/' : '/onboarding',
      routes: [
        GoRoute(
            path: '/onboarding',
            builder: (_, __) => const _StubScreen('Onboarding')),
        GoRoute(path: '/', builder: (_, __) => const TempleScreen()),
        GoRoute(
            path: '/sleep', builder: (_, __) => const _StubScreen('Sleep')),
        GoRoute(
            path: '/stats', builder: (_, __) => const _StubScreen('Stats')),
        GoRoute(
            path: '/library',
            builder: (_, __) => const _StubScreen('Library')),
        GoRoute(
            path: '/settings',
            builder: (_, __) => const _StubScreen('Settings')),
      ],
    );

/// Placeholder until the real screen's task lands.
class _StubScreen extends StatelessWidget {
  final String title;
  const _StubScreen(this.title);

  @override
  Widget build(BuildContext context) {
    final route = GoRouterState.of(context).uri.path;
    return Scaffold(
      body: Column(
        children: [
          Expanded(
              child: Center(
                  child: Text(title,
                      style: const TextStyle(color: Palette.textPrimary)))),
          if (route != '/onboarding') SlimNavBar(currentRoute: route),
        ],
      ),
    );
  }
}
```

```dart
// lib/main.dart  (full replacement of the scaffold placeholder)
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'application/providers.dart';
import 'data/database.dart';
import 'data/repositories/settings_repository.dart';
import 'ui/router.dart';
import 'ui/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = AppDatabase();
  final onboarded = await SettingsRepository(db).onboardingComplete();
  runApp(ProviderScope(
    overrides: [databaseProvider.overrideWithValue(db)],
    child: SlumberCultApp(onboarded: onboarded),
  ));
}

class SlumberCultApp extends StatefulWidget {
  final bool onboarded;
  const SlumberCultApp({super.key, required this.onboarded});

  @override
  State<SlumberCultApp> createState() => _SlumberCultAppState();
}

class _SlumberCultAppState extends State<SlumberCultApp> {
  late final GoRouter _router = buildRouter(onboarded: widget.onboarded);

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Slumber Cult',
      theme: buildTheme(),
      routerConfig: _router,
    );
  }
}
```

- [ ] **Step 4: Run tests to verify they pass**

Run: `flutter test test/ui/app_shell_test.dart`
Expected: `All tests passed!`
Also run: `flutter analyze` — Expected: `No issues found!`

- [ ] **Step 5: Commit**

```powershell
git add lib/ui lib/application/providers.dart lib/main.dart test/ui/app_shell_test.dart
git commit -m "feat: add app shell (theme, router, slim nav, temple placeholder)"
```

---

### Task 12: Onboarding

**Files:**
- Create: `lib/application/onboarding_service.dart`
- Create: `lib/ui/onboarding/onboarding_screen.dart`
- Modify: `lib/ui/router.dart` (replace the `/onboarding` stub)
- Test: `test/application/onboarding_service_test.dart`
- Test: `test/ui/onboarding_screen_test.dart`

Spec §3.2: three steps under a minute, all skippable with defaults (goal 8h, bedtime 23:00, name "The Drowsing"), ending with the first Somnling arriving.

- [ ] **Step 1: Write the failing tests**

```dart
// test/application/onboarding_service_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:slumber_cult/application/onboarding_service.dart';
import 'package:slumber_cult/data/database.dart';
import 'package:slumber_cult/data/repositories/colony_repository.dart';
import 'package:slumber_cult/data/repositories/settings_repository.dart';
import 'package:slumber_cult/domain/entities/creature.dart';

import '../helpers/test_db.dart';

void main() {
  late AppDatabase db;
  setUp(() => db = openTestDb());
  tearDown(() => db.close());

  test('complete() saves settings, initial colony, and the first Somnling',
      () async {
    final colony = ColonyRepository(db);
    final settings = SettingsRepository(db);
    final service = OnboardingService(
        settings: settings,
        colony: colony,
        clock: () => DateTime.utc(2026, 6, 11, 12));

    await service.complete(
        goalMinutes: 450, bedtimeMinute: 1350, cultName: '  Night Friends ');

    expect(await settings.goalMinutes(), 450);
    expect(await settings.typicalBedtimeMinute(), 1350);
    expect(await settings.cultName(), 'Night Friends'); // trimmed
    expect(await settings.onboardingComplete(), isTrue);

    final state = (await colony.getState())!;
    expect(state.vitality, 70);
    final roster = await colony.getCreatures();
    expect(roster.single.species, Species.orbling);
    expect(roster.single.status, CreatureStatus.present);
  });

  test('blank cult name falls back to the default', () async {
    final service = OnboardingService(
        settings: SettingsRepository(db), colony: ColonyRepository(db));
    await service.complete(
        goalMinutes: 480, bedtimeMinute: 1380, cultName: '   ');
    expect(await SettingsRepository(db).cultName(), 'The Drowsing');
  });
}
```

```dart
// test/ui/onboarding_screen_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slumber_cult/application/providers.dart';
import 'package:slumber_cult/data/repositories/colony_repository.dart';
import 'package:slumber_cult/ui/common/motion.dart';
import 'package:slumber_cult/ui/router.dart';
import 'package:slumber_cult/ui/temple/slim_nav_bar.dart';
import 'package:slumber_cult/ui/theme.dart';

import '../helpers/test_db.dart';

void main() {
  setUp(() => uiAnimationsEnabled = false);

  testWidgets('tapping through onboarding founds the cult and lands home',
      (tester) async {
    final db = openTestDb();
    addTearDown(db.close);
    await tester.pumpWidget(ProviderScope(
      overrides: [databaseProvider.overrideWithValue(db)],
      child: MaterialApp.router(
          theme: buildTheme(), routerConfig: buildRouter(onboarded: false)),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Next'), findsOneWidget);
    await tester.tap(find.text('Next')); // goal -> bedtime
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next')); // bedtime -> name
    await tester.pumpAndSettle();
    await tester.tap(find.text('Found the cult'));
    await tester.pumpAndSettle();

    expect(find.byType(SlimNavBar), findsOneWidget); // on the temple now
    final roster = await ColonyRepository(db).getCreatures();
    expect(roster, hasLength(1)); // the first Somnling arrived
  });
}
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `flutter test test/application/onboarding_service_test.dart test/ui/onboarding_screen_test.dart`
Expected: FAIL — `OnboardingService` and `OnboardingScreen` don't exist.

- [ ] **Step 3: Implement service and screen, wire the route**

```dart
// lib/application/onboarding_service.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/colony_repository.dart';
import '../data/repositories/settings_repository.dart';
import '../domain/entities/colony_state.dart';
import '../domain/entities/creature.dart';
import 'providers.dart';

class OnboardingService {
  final SettingsRepository settings;
  final ColonyRepository colony;
  final DateTime Function() now;

  OnboardingService({
    required this.settings,
    required this.colony,
    DateTime Function()? clock,
  }) : now = clock ?? DateTime.now;

  Future<void> complete({
    required int goalMinutes,
    required int bedtimeMinute,
    required String cultName,
  }) async {
    await settings.setGoalMinutes(goalMinutes);
    await settings.setTypicalBedtimeMinute(bedtimeMinute);
    final name = cultName.trim();
    await settings.setCultName(name.isEmpty ? 'The Drowsing' : name);
    await colony.saveState(ColonyState.initial());
    await colony.addCreature(Species.orbling, now().toUtc());
    await settings.setOnboardingComplete(true);
  }
}

final onboardingServiceProvider = Provider((ref) => OnboardingService(
      settings: ref.watch(settingsRepositoryProvider),
      colony: ref.watch(colonyRepositoryProvider),
    ));
```

```dart
// lib/ui/onboarding/onboarding_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../application/onboarding_service.dart';
import '../theme.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _page = PageController();
  final _name = TextEditingController();
  double _goalHours = 8;
  TimeOfDay _bedtime = const TimeOfDay(hour: 23, minute: 0);
  int _index = 0;

  Future<void> _finish() async {
    await ref.read(onboardingServiceProvider).complete(
          goalMinutes: (_goalHours * 60).round(),
          bedtimeMinute: _bedtime.hour * 60 + _bedtime.minute,
          cultName: _name.text,
        );
    if (mounted) context.go('/');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Expanded(
                child: PageView(
                  controller: _page,
                  physics: const NeverScrollableScrollPhysics(),
                  onPageChanged: (i) => setState(() => _index = i),
                  children: [
                    _step(
                      'How long should a night of rest be?',
                      Column(children: [
                        Text('${_goalHours.toStringAsFixed(1)} hours',
                            style: const TextStyle(
                                fontSize: 28, color: Palette.candleGold)),
                        Slider(
                          value: _goalHours,
                          min: 4,
                          max: 12,
                          divisions: 16,
                          onChanged: (v) => setState(() => _goalHours = v),
                        ),
                      ]),
                    ),
                    _step(
                      'When do you usually drift off?',
                      OutlinedButton(
                        onPressed: () async {
                          final picked = await showTimePicker(
                              context: context, initialTime: _bedtime);
                          if (picked != null) {
                            setState(() => _bedtime = picked);
                          }
                        },
                        child: Text(_bedtime.format(context),
                            style: const TextStyle(fontSize: 24)),
                      ),
                    ),
                    _step(
                      'Name your congregation (optional)',
                      TextField(
                        controller: _name,
                        decoration:
                            const InputDecoration(hintText: 'The Drowsing'),
                      ),
                    ),
                  ],
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton(onPressed: _finish, child: const Text('Skip')),
                  FilledButton(
                    onPressed: _index < 2
                        ? () => _page.nextPage(
                            duration: const Duration(milliseconds: 250),
                            curve: Curves.easeOut)
                        : _finish,
                    child: Text(_index < 2 ? 'Next' : 'Found the cult'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _step(String title, Widget body) => Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(title,
              textAlign: TextAlign.center,
              style:
                  const TextStyle(fontSize: 20, color: Palette.textPrimary)),
          const SizedBox(height: 32),
          body,
        ],
      );
}
```

In `lib/ui/router.dart`, add the import and replace the onboarding stub route:

```dart
import 'onboarding/onboarding_screen.dart';
```
```dart
        GoRoute(
            path: '/onboarding',
            builder: (_, __) => const OnboardingScreen()),
```

- [ ] **Step 4: Run tests to verify they pass**

Run: `flutter test test/application/onboarding_service_test.dart test/ui/onboarding_screen_test.dart test/ui/app_shell_test.dart`
Expected: the new tests pass; the Task-11 "new user lands on onboarding" test now fails on `find.text('Onboarding')` — update that expectation to `find.text('Next')` (the real screen), then re-run.
Expected after the fix: `All tests passed!`

- [ ] **Step 5: Commit**

```powershell
git add lib/application/onboarding_service.dart lib/ui/onboarding lib/ui/router.dart test/application/onboarding_service_test.dart test/ui/onboarding_screen_test.dart test/ui/app_shell_test.dart
git commit -m "feat: add onboarding (goal, bedtime, cult name, first Somnling)"
```

---

### Task 13: SessionService — begin/end/score a night

**Files:**
- Create: `lib/application/session_service.dart`
- Test: `test/application/session_service_test.dart`

The orchestrator for "The Offering" (spec §3.3) and edge cases (§6): validates, scores, applies colony rules, persists, and returns a `MorningResult` for the Rite of Dawn UI. Naps (§3.7) and "log last night" (§6) run through the same service.

- [ ] **Step 1: Write the failing tests**

```dart
// test/application/session_service_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:slumber_cult/application/session_service.dart';
import 'package:slumber_cult/data/database.dart';
import 'package:slumber_cult/data/repositories/colony_repository.dart';
import 'package:slumber_cult/data/repositories/session_repository.dart';
import 'package:slumber_cult/data/repositories/settings_repository.dart';
import 'package:slumber_cult/domain/colony_rules.dart';
import 'package:slumber_cult/domain/entities/colony_state.dart';
import 'package:slumber_cult/domain/entities/creature.dart';
import 'package:slumber_cult/domain/sleep_score_engine.dart';

import '../helpers/test_db.dart';

void main() {
  late AppDatabase db;
  late SessionRepository sessions;
  late ColonyRepository colony;
  late DateTime fakeNow;
  late SessionService service;

  setUp(() async {
    db = openTestDb();
    sessions = SessionRepository(db);
    colony = ColonyRepository(db);
    // Simulate a completed onboarding.
    await colony.saveState(ColonyState.initial());
    await colony.addCreature(Species.orbling, DateTime.utc(2026, 6, 1));
    fakeNow = DateTime(2026, 6, 10, 23, 0);
    service = SessionService(
      sessions: sessions,
      colony: colony,
      settings: SettingsRepository(db),
      engine: const SleepScoreEngine(),
      rules: const ColonyRules(),
      clock: () => fakeNow,
    );
  });
  tearDown(() => db.close());

  test('beginNight opens a session with the configured goal', () async {
    await service.beginNight();
    final open = (await sessions.openSession())!;
    expect(open.goalMinutes, 480); // default goal
    expect(open.endUtc, isNull);
  });

  test('ending after 10 minutes discards as a false start', () async {
    await service.beginNight();
    fakeNow = fakeNow.add(const Duration(minutes: 10));
    final result = await service.endNight();
    expect(result, isA<EndDiscardedFalseStart>());
    expect(await sessions.openSession(), isNull);
    expect(await sessions.allCompleted(), isEmpty);
    expect((await colony.getState())!.vitality, 70); // colony untouched
  });

  test('ending after 20 hours asks to trim, then completes with override',
      () async {
    await service.beginNight();
    final startUtc = (await sessions.openSession())!.startUtc;
    fakeNow = fakeNow.add(const Duration(hours: 20));
    final result = await service.endNight();
    expect(result, isA<EndNeedsTrim>());
    final suggested = (result as EndNeedsTrim).suggestedEndUtc;
    expect(suggested, startUtc.add(const Duration(hours: 14)));

    final confirmed = await service.endNight(endUtcOverride: suggested);
    expect(confirmed, isA<EndCompleted>());
  });

  test('a full night is scored, persisted, and moves the colony', () async {
    await service.beginNight();
    fakeNow = fakeNow.add(const Duration(hours: 8));
    final result = await service.endNight();
    expect(result, isA<EndCompleted>());
    final morning = (result as EndCompleted).result;

    // Cold start: first night ever, duration-only at goal -> 100.
    expect(morning.breakdown!.coldStart, isTrue);
    expect(morning.breakdown!.total, 100);
    expect(morning.vitalityBefore, 70);
    expect(morning.vitalityAfter, closeTo(79, 0.001));
    expect(morning.events.whereType<BlessingEarned>(), hasLength(1));

    final saved = await sessions.allCompleted();
    expect(saved.single.score, 100);
    expect((await colony.getState())!.blessings, 1);
  });

  test('second night ending on the same wake date completes unscored',
      () async {
    // Night one: 23:00 -> 07:00, wakes Jun 11.
    await service.beginNight();
    fakeNow = fakeNow.add(const Duration(hours: 8));
    await service.endNight();

    // Night two: starts Jun 11 08:00, ends Jun 11 16:00 — same wake date.
    fakeNow = fakeNow.add(const Duration(hours: 1));
    await service.beginNight();
    fakeNow = fakeNow.add(const Duration(hours: 8));
    final result = await service.endNight();
    final morning = (result as EndCompleted).result;
    expect(morning.alreadyScoredTonight, isTrue);
    expect(morning.breakdown, isNull);
    expect(morning.events, isEmpty);
  });

  test('logLastNight scores a manual entry through the same path', () async {
    final result = await service.logLastNight(
      bedLocal: DateTime(2026, 6, 9, 23, 0),
      wakeLocal: DateTime(2026, 6, 10, 7, 0),
    );
    expect(result, isA<EndCompleted>());
    final saved = await sessions.allCompleted();
    expect(saved.single.score, isNotNull);
    expect(await sessions.openSession(), isNull);
  });

  test('logNap stores an unscored nap and leaves the colony alone', () async {
    await service.logNap(
      startLocal: DateTime(2026, 6, 10, 14, 0),
      endLocal: DateTime(2026, 6, 10, 15, 0),
    );
    final saved = await sessions.allCompleted();
    expect(saved.single.type, SessionType.nap);
    expect(saved.single.score, isNull);
    expect((await colony.getState())!.vitality, 70);
  });
}
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `flutter test test/application/session_service_test.dart`
Expected: FAIL — `SessionService` not defined.

- [ ] **Step 3: Implement**

```dart
// lib/application/session_service.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/colony_repository.dart';
import '../data/repositories/session_repository.dart';
import '../data/repositories/settings_repository.dart';
import '../domain/colony_rules.dart';
import '../domain/entities/colony_state.dart';
import '../domain/entities/creature.dart';
import '../domain/entities/score_breakdown.dart';
import '../domain/entities/sleep_session.dart';
import '../domain/session_validation.dart';
import '../domain/sleep_score_engine.dart';
import 'providers.dart';

/// Everything the "Rite of Dawn" morning summary needs to render.
class MorningResult {
  final SleepSession session;
  final ScoreBreakdown? breakdown; // null when unscored (duplicate night)
  final double vitalityBefore;
  final double vitalityAfter;
  final List<ColonyEvent> events;
  final bool alreadyScoredTonight;

  const MorningResult({
    required this.session,
    required this.breakdown,
    required this.vitalityBefore,
    required this.vitalityAfter,
    required this.events,
    this.alreadyScoredTonight = false,
  });
}

sealed class EndSessionResult {
  const EndSessionResult();
}

/// Session was under 30 minutes — discarded, gentle copy in the UI.
class EndDiscardedFalseStart extends EndSessionResult {
  const EndDiscardedFalseStart();
}

/// Session ran past 14h — UI must ask the user to confirm a wake time,
/// then call endNight(endUtcOverride: ...).
class EndNeedsTrim extends EndSessionResult {
  final DateTime suggestedEndUtc;
  const EndNeedsTrim(this.suggestedEndUtc);
}

class EndCompleted extends EndSessionResult {
  final MorningResult result;
  const EndCompleted(this.result);
}

class SessionService {
  final SessionRepository sessions;
  final ColonyRepository colony;
  final SettingsRepository settings;
  final SleepScoreEngine engine;
  final ColonyRules rules;
  final DateTime Function() now; // injectable local-time clock

  SessionService({
    required this.sessions,
    required this.colony,
    required this.settings,
    required this.engine,
    required this.rules,
    DateTime Function()? clock,
  }) : now = clock ?? DateTime.now;

  int _offsetMinOf(DateTime local) => local.timeZoneOffset.inMinutes;

  /// Starts the night session ("The Offering").
  Future<int> beginNight() async {
    final local = now();
    return sessions.startSession(
      startUtc: local.toUtc(),
      localOffsetMin: _offsetMinOf(local),
      type: SessionType.night,
      goalMinutes: await settings.goalMinutes(),
    );
  }

  Future<SleepSession?> openSession() => sessions.openSession();

  /// Ends the open night session. [endUtcOverride] is used by the trim flow
  /// and orphan recovery when the user confirms an earlier wake time.
  Future<EndSessionResult> endNight({DateTime? endUtcOverride}) async {
    final open = await sessions.openSession();
    if (open == null) {
      throw StateError('endNight called with no open session');
    }
    final endUtc = (endUtcOverride ?? now().toUtc()).toUtc();
    final check = checkNightSession(startUtc: open.startUtc, endUtc: endUtc);
    if (check is FalseStart) {
      await sessions.discardSession(open.id!);
      return const EndDiscardedFalseStart();
    }
    if (check is OverlongSession && endUtcOverride == null) {
      return EndNeedsTrim(check.suggestedEndUtc);
    }
    return EndCompleted(await _completeAndScore(open, endUtc));
  }

  Future<MorningResult> _completeAndScore(
      SleepSession open, DateTime endUtc) async {
    final experiencedEnd = endUtc.add(Duration(minutes: open.localOffsetMin));
    final duplicate = await sessions.hasScoredNightEndingOn(experiencedEnd);
    final stateBefore = await colony.getState() ?? ColonyState.initial();

    if (duplicate) {
      // Spec §3.7: only one scored night per calendar night.
      await sessions.completeSession(open.id!, endUtc: endUtc);
      return MorningResult(
        session: SleepSession(
          id: open.id,
          startUtc: open.startUtc,
          endUtc: endUtc,
          localOffsetMin: open.localOffsetMin,
          type: open.type,
          goalMinutes: open.goalMinutes,
        ),
        breakdown: null,
        vitalityBefore: stateBefore.vitality,
        vitalityAfter: stateBefore.vitality,
        events: const [],
        alreadyScoredTonight: true,
      );
    }

    final prevBedtimes =
        await sessions.recentNightBedtimes(limit: 7, excludeId: open.id);
    final breakdown = engine.score(
      actualMinutes: endUtc.difference(open.startUtc).inMinutes,
      goalMinutes: open.goalMinutes,
      bedtimeMinuteOfDay: open.bedtimeMinuteOfDay,
      previousBedtimes: prevBedtimes,
    );

    final creatures = await colony.getCreatures();
    final outcome = rules.applyNight(
        state: stateBefore,
        creatures: creatures,
        nightScore: breakdown.total);

    await sessions.completeSession(open.id!,
        endUtc: endUtc, score: breakdown.total, breakdown: breakdown);
    await colony.saveState(outcome.state);
    for (final event in outcome.events) {
      switch (event) {
        case CreatureArrived(:final species):
          await colony.addCreature(species, endUtc);
        case CreatureReturned(:final creatureId):
          await colony.setCreatureStatus(creatureId, CreatureStatus.present);
        case CreatureWandered(:final creatureId):
          await colony.setCreatureStatus(creatureId, CreatureStatus.wandered);
        case BlessingEarned() || TempleLevelUp():
          break; // carried in state / shown via events list
      }
    }

    return MorningResult(
      session: SleepSession(
        id: open.id,
        startUtc: open.startUtc,
        endUtc: endUtc,
        localOffsetMin: open.localOffsetMin,
        type: open.type,
        goalMinutes: open.goalMinutes,
        score: breakdown.total,
        breakdown: breakdown,
      ),
      breakdown: breakdown,
      vitalityBefore: stateBefore.vitality,
      vitalityAfter: outcome.state.vitality,
      events: outcome.events,
    );
  }

  /// "Log last night" (spec §6): manual bed/wake entry, scored normally.
  Future<EndSessionResult> logLastNight({
    required DateTime bedLocal,
    required DateTime wakeLocal,
  }) async {
    if (await sessions.openSession() != null) {
      throw StateError('cannot log a night while a session is open');
    }
    final startUtc = bedLocal.toUtc();
    final endUtc = wakeLocal.toUtc();
    final check = checkNightSession(startUtc: startUtc, endUtc: endUtc);
    if (check is FalseStart) return const EndDiscardedFalseStart();
    if (check is OverlongSession) return EndNeedsTrim(check.suggestedEndUtc);
    await sessions.startSession(
      startUtc: startUtc,
      localOffsetMin: _offsetMinOf(bedLocal),
      type: SessionType.night,
      goalMinutes: await settings.goalMinutes(),
    );
    final open = (await sessions.openSession())!;
    return EndCompleted(await _completeAndScore(open, endUtc));
  }

  /// Naps are logged, never scored, never touch the colony (spec §3.7).
  Future<void> logNap({
    required DateTime startLocal,
    required DateTime endLocal,
  }) async {
    await sessions.insertCompleted(SleepSession(
      startUtc: startLocal.toUtc(),
      endUtc: endLocal.toUtc(),
      localOffsetMin: _offsetMinOf(startLocal),
      type: SessionType.nap,
      goalMinutes: await settings.goalMinutes(),
    ));
  }
}

final sessionServiceProvider = Provider((ref) => SessionService(
      sessions: ref.watch(sessionRepositoryProvider),
      colony: ref.watch(colonyRepositoryProvider),
      settings: ref.watch(settingsRepositoryProvider),
      engine: ref.watch(scoreEngineProvider),
      rules: ref.watch(colonyRulesProvider),
    ));
```

- [ ] **Step 4: Run tests to verify they pass**

Run: `flutter test test/application/session_service_test.dart`
Expected: `All tests passed!`

- [ ] **Step 5: Commit**

```powershell
git add lib/application/session_service.dart test/application/session_service_test.dart
git commit -m "feat: add SessionService (begin/end night, manual log, naps)"
```

---

### Task 14: Audio — generated assets and AudioController

**Files:**
- Create: `tool/generate_audio.dart`
- Create: `assets/audio/ambient/*.wav` + `assets/audio/alarm/*.wav` (generated, committed)
- Create: `lib/application/audio_controller.dart`
- Modify: `pubspec.yaml` (assets section)
- Test: `test/application/audio_controller_test.dart`

Decision #9: assets are synthesized — 6 ambient loops (rain, ocean, white noise, fire crackle, wind, void whispers) and 3 alarm sounds (soft bells, low chant, chimes). The fade timer's math is pure and unit-tested; actual playback goes on the manual checklist (Task 23) since plugins don't run in unit tests.

- [ ] **Step 1: Write the failing test for the fade math**

```dart
// test/application/audio_controller_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:slumber_cult/application/audio_controller.dart';

void main() {
  const total = Duration(minutes: 30);

  test('full volume until 2 minutes before the fade deadline', () {
    expect(fadeMultiplier(elapsed: Duration.zero, total: total), 1);
    expect(fadeMultiplier(elapsed: const Duration(minutes: 28), total: total),
        1);
  });

  test('linear fade across the final 2 minutes', () {
    expect(fadeMultiplier(elapsed: const Duration(minutes: 29), total: total),
        closeTo(0.5, 0.001));
  });

  test('silent at and after the deadline', () {
    expect(fadeMultiplier(elapsed: const Duration(minutes: 30), total: total),
        0);
    expect(fadeMultiplier(elapsed: const Duration(minutes: 45), total: total),
        0);
  });

  test('manifest has 6 ambient sounds with unique ids', () {
    expect(ambientSounds, hasLength(6));
    expect(ambientSounds.map((s) => s.id).toSet(), hasLength(6));
  });
}
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `flutter test test/application/audio_controller_test.dart`
Expected: FAIL — `audio_controller.dart` doesn't exist.

- [ ] **Step 3: Write the generator, run it, add assets, implement the controller**

```dart
// tool/generate_audio.dart
//
// Synthesizes all bundled audio as 16-bit mono WAVs. Run once:
//   dart run tool/generate_audio.dart
// Royalty-free by construction; swap files for recordings any time.
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

const sampleRate = 44100;

void main() {
  final rng = Random(42); // fixed seed -> reproducible assets
  final ambient = <String, List<double>>{
    'rain': pinkishNoise(rng, seconds: 12),
    'ocean': swellNoise(rng, seconds: 16, swellHz: 0.12),
    'white_noise': whiteNoise(rng, seconds: 10),
    'fire_crackle': crackle(rng, seconds: 12),
    'wind': swellNoise(rng, seconds: 14, swellHz: 0.25),
    'void_whispers': deepHum(seconds: 16),
  };
  final alarms = <String, List<double>>{
    'soft_bells': bells(seconds: 8, baseHz: 660),
    'low_chant': chant(seconds: 8),
    'chimes': bells(seconds: 8, baseHz: 1320),
  };
  ambient.forEach(
      (name, samples) => writeWav('assets/audio/ambient/$name.wav', samples));
  alarms.forEach(
      (name, samples) => writeWav('assets/audio/alarm/$name.wav', samples));
  stdout.writeln('Wrote ${ambient.length + alarms.length} WAV files.');
}

List<double> whiteNoise(Random rng, {required int seconds}) =>
    List.generate(
        seconds * sampleRate, (_) => (rng.nextDouble() * 2 - 1) * 0.4);

/// Low-passed noise: softer, rain-like hiss.
List<double> pinkishNoise(Random rng, {required int seconds}) {
  var last = 0.0;
  return List.generate(seconds * sampleRate, (_) {
    last = 0.95 * last + 0.05 * (rng.nextDouble() * 2 - 1);
    return last * 4.0;
  });
}

/// Noise with a slow amplitude swell: ocean (slow) or wind (faster).
List<double> swellNoise(Random rng,
    {required int seconds, required double swellHz}) {
  var last = 0.0;
  return List.generate(seconds * sampleRate, (i) {
    last = 0.98 * last + 0.02 * (rng.nextDouble() * 2 - 1);
    final swell = 0.55 + 0.45 * sin(2 * pi * swellHz * i / sampleRate);
    return last * 6.0 * swell;
  });
}

/// Sparse pops over a soft bed: fire crackle.
List<double> crackle(Random rng, {required int seconds}) {
  var last = 0.0;
  var burst = 0.0;
  return List.generate(seconds * sampleRate, (_) {
    last = 0.9 * last + 0.1 * (rng.nextDouble() * 2 - 1);
    if (rng.nextInt(8000) == 0) burst = 0.9;
    burst *= 0.9995;
    final pop = burst > 0.01 ? (rng.nextDouble() * 2 - 1) * burst : 0.0;
    return ((last * 1.5 + pop).clamp(-1.0, 1.0)) * 0.5;
  });
}

/// Layered low sines: the deep hum of the void.
List<double> deepHum({required int seconds}) =>
    List.generate(seconds * sampleRate, (i) {
      final t = i / sampleRate;
      final v = 0.5 * sin(2 * pi * 55 * t) +
          0.3 * sin(2 * pi * 82.5 * t) +
          0.2 * sin(2 * pi * 36.7 * t + sin(2 * pi * 0.1 * t));
      return v * 0.45;
    });

/// Decaying plucks restriking every 2s: bells (660Hz) / chimes (1320Hz).
List<double> bells({required int seconds, required double baseHz}) =>
    List.generate(seconds * sampleRate, (i) {
      final t = (i / sampleRate) % 2.0;
      final env = exp(-3.0 * t);
      final v =
          sin(2 * pi * baseHz * t) + 0.5 * sin(2 * pi * baseHz * 2.01 * t);
      return v * env * 0.35;
    });

/// Slow swelling low triad: a sleepy chant.
List<double> chant({required int seconds}) =>
    List.generate(seconds * sampleRate, (i) {
      final t = i / sampleRate;
      final swell = 0.5 + 0.5 * sin(2 * pi * 0.25 * t - pi / 2);
      final v = sin(2 * pi * 110 * t) +
          0.7 * sin(2 * pi * 138.6 * t) +
          0.5 * sin(2 * pi * 164.8 * t);
      return v * swell * 0.22;
    });

void writeWav(String path, List<double> samples) {
  final file = File(path)..createSync(recursive: true);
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
    pcm[i] = (samples[i].clamp(-1.0, 1.0) * 32767).round();
  }
  bytes.add(pcm.buffer.asUint8List());
  file.writeAsBytesSync(bytes.toBytes());
}
```

Run: `dart run tool/generate_audio.dart`
Expected: `Wrote 9 WAV files.` and the files exist under `assets/audio/`.

In `pubspec.yaml`, under the existing `flutter:` section, add:

```yaml
flutter:
  uses-material-design: true
  assets:
    - assets/audio/ambient/
    - assets/audio/alarm/
```

```dart
// lib/application/audio_controller.dart
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';

class AmbientSound {
  final String id;
  final String name;
  final String asset;
  const AmbientSound(
      {required this.id, required this.name, required this.asset});
}

const ambientSounds = [
  AmbientSound(
      id: 'rain', name: 'Rain', asset: 'assets/audio/ambient/rain.wav'),
  AmbientSound(
      id: 'ocean', name: 'Ocean', asset: 'assets/audio/ambient/ocean.wav'),
  AmbientSound(
      id: 'white_noise',
      name: 'White Noise',
      asset: 'assets/audio/ambient/white_noise.wav'),
  AmbientSound(
      id: 'fire_crackle',
      name: 'Fire Crackle',
      asset: 'assets/audio/ambient/fire_crackle.wav'),
  AmbientSound(
      id: 'wind', name: 'Wind', asset: 'assets/audio/ambient/wind.wav'),
  AmbientSound(
      id: 'void_whispers',
      name: 'Void Whispers',
      asset: 'assets/audio/ambient/void_whispers.wav'),
];

/// Fade-out options for the pre-sleep sheet; null = all night (spec §3.4).
const fadeOptions = <Duration?>[
  Duration(minutes: 15),
  Duration(minutes: 30),
  Duration(minutes: 60),
  null,
];

/// Volume multiplier [0..1] for a fade timer: full until 2 minutes before
/// [total], then linear to silence. Pure — unit tested.
double fadeMultiplier({required Duration elapsed, required Duration total}) {
  const fadeWindow = Duration(minutes: 2);
  final fadeStart = total - fadeWindow;
  if (elapsed <= fadeStart) return 1;
  if (elapsed >= total) return 0;
  return 1 - (elapsed - fadeStart).inMilliseconds / fadeWindow.inMilliseconds;
}

class AudioState {
  final String? playingId;
  final double volume;
  final Duration? fade; // null = all night

  const AudioState({this.playingId, this.volume = 0.8, this.fade});

  AudioState copyWith({
    String? Function()? playingId,
    double? volume,
    Duration? Function()? fade,
  }) =>
      AudioState(
        playingId: playingId == null ? this.playingId : playingId(),
        volume: volume ?? this.volume,
        fade: fade == null ? this.fade : fade(),
      );
}

class AudioController extends Notifier<AudioState> {
  final AudioPlayer _player = AudioPlayer();
  Timer? _fadeTicker;
  DateTime? _playStartedAt;

  @override
  AudioState build() {
    ref.onDispose(() {
      _fadeTicker?.cancel();
      _player.dispose();
    });
    return const AudioState();
  }

  Future<void> play(AmbientSound sound) async {
    await _player.setAsset(sound.asset);
    await _player.setLoopMode(LoopMode.one);
    await _player.setVolume(state.volume);
    _playStartedAt = DateTime.now();
    _startFadeTicker();
    _player.play();
    state = state.copyWith(playingId: () => sound.id);
  }

  Future<void> stop() async {
    _fadeTicker?.cancel();
    await _player.stop();
    state = state.copyWith(playingId: () => null);
  }

  Future<void> setVolume(double v) async {
    await _player.setVolume(v);
    state = state.copyWith(volume: v);
  }

  void setFade(Duration? fade) {
    state = state.copyWith(fade: () => fade);
    _startFadeTicker();
  }

  void _startFadeTicker() {
    _fadeTicker?.cancel();
    final total = state.fade;
    if (total == null || _playStartedAt == null) return;
    _fadeTicker = Timer.periodic(const Duration(seconds: 1), (_) {
      final elapsed = DateTime.now().difference(_playStartedAt!);
      final mult = fadeMultiplier(elapsed: elapsed, total: total);
      _player.setVolume(state.volume * mult);
      if (mult == 0) stop();
    });
  }
}

final audioControllerProvider =
    NotifierProvider<AudioController, AudioState>(AudioController.new);
```

- [ ] **Step 4: Run tests to verify they pass**

Run: `flutter test test/application/audio_controller_test.dart`
Expected: `All tests passed!`

- [ ] **Step 5: Commit**

```powershell
git add tool/generate_audio.dart assets pubspec.yaml lib/application/audio_controller.dart test/application/audio_controller_test.dart
git commit -m "feat: add synthesized audio assets and ambient AudioController"
```

---

### Task 15: Session flow UI — sleep tab, pre-sleep sheet, sleeping screen

**Files:**
- Create: `lib/ui/sleep/sleep_tab_screen.dart`
- Create: `lib/ui/sleep/pre_sleep_sheet.dart`
- Create: `lib/ui/sleep/sleeping_screen.dart`
- Modify: `lib/ui/router.dart` (replace `/sleep` stub; add `/sleeping`)
- Test: `test/ui/session_flow_test.dart`

Spec §3.3 steps 1–3. Notes:
- The sheet's alarm row edits and persists `AlarmConfig`; **native scheduling is wired in Task 17** (the `_begin` method gets one extra call then).
- The `EndCompleted` path navigates to `/summary`, which Task 16 adds next; Task-15 tests only exercise the false-start path, so nothing hits the missing route yet.

- [ ] **Step 1: Write the failing widget tests**

```dart
// test/ui/session_flow_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slumber_cult/application/providers.dart';
import 'package:slumber_cult/data/database.dart';
import 'package:slumber_cult/data/repositories/session_repository.dart';
import 'package:slumber_cult/ui/common/motion.dart';
import 'package:slumber_cult/ui/router.dart';
import 'package:slumber_cult/ui/theme.dart';

import '../helpers/test_db.dart';

Future<AppDatabase> pumpAt(WidgetTester tester, String location) async {
  final db = openTestDb();
  await tester.pumpWidget(ProviderScope(
    overrides: [databaseProvider.overrideWithValue(db)],
    child: MaterialApp.router(
        theme: buildTheme(),
        routerConfig: buildRouter(onboarded: true)..go(location)),
  ));
  await tester.pumpAndSettle();
  return db;
}

void main() {
  setUp(() => uiAnimationsEnabled = false);

  testWidgets('sleep tab opens the pre-sleep sheet', (tester) async {
    final db = await pumpAt(tester, '/sleep');
    addTearDown(db.close);
    await tester.tap(find.text('Begin the Offering'));
    await tester.pumpAndSettle();
    expect(find.text('The Offering'), findsOneWidget); // sheet title
    expect(find.text('Rain'), findsOneWidget); // sound chips
  });

  testWidgets('beginning the offering opens a session and shows the '
      'sleeping screen', (tester) async {
    final db = await pumpAt(tester, '/sleep');
    addTearDown(db.close);
    await tester.tap(find.text('Begin the Offering'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sleep now')); // confirm button on the sheet
    await tester.pumpAndSettle();
    expect(find.text('I have awakened'), findsOneWidget);
    expect(await SessionRepository(db).openSession(), isNotNull);
  });

  testWidgets('waking immediately is a gentle false start', (tester) async {
    final db = await pumpAt(tester, '/sleep');
    addTearDown(db.close);
    await tester.tap(find.text('Begin the Offering'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sleep now'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('I have awakened'));
    await tester.pumpAndSettle();
    expect(find.textContaining('false start'), findsOneWidget);
    expect(await SessionRepository(db).openSession(), isNull); // discarded
  });
}
```

(The sheet's confirm button is labeled `Sleep now` so `find.text` doesn't collide with the tab's `Sleep` title or its `Begin the Offering` button.)

Note: `play()` calls into the just_audio plugin, which is missing in widget tests. The sheet must therefore only start audio when a sound is selected — the tests never select one. Same for `Alarm` scheduling later (Task 17 guards it).

- [ ] **Step 2: Run tests to verify they fail**

Run: `flutter test test/ui/session_flow_test.dart`
Expected: FAIL — screens don't exist.

- [ ] **Step 3: Implement the three screens and wire the routes**

```dart
// lib/ui/sleep/sleep_tab_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../application/audio_controller.dart';
import '../temple/slim_nav_bar.dart';
import '../theme.dart';
import 'pre_sleep_sheet.dart';

class SleepTabScreen extends ConsumerWidget {
  const SleepTabScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final audio = ref.watch(audioControllerProvider);
    final controller = ref.read(audioControllerProvider.notifier);
    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: SafeArea(
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  const Text('Sleep',
                      style: TextStyle(
                          fontSize: 28, color: Palette.textPrimary)),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    icon: const Icon(Icons.nightlight_round),
                    label: const Text('Begin the Offering'),
                    onPressed: () => showPreSleepSheet(context),
                  ),
                  const SizedBox(height: 28),
                  const Text('Sounds of the Deep',
                      style: TextStyle(
                          fontSize: 18, color: Palette.lavender)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('None'),
                        selected: audio.playingId == null,
                        onSelected: (_) => controller.stop(),
                      ),
                      for (final sound in ambientSounds)
                        ChoiceChip(
                          label: Text(sound.name),
                          selected: audio.playingId == sound.id,
                          onSelected: (_) => controller.play(sound),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(Icons.volume_down,
                          color: Palette.textSecondary),
                      Expanded(
                        child: Slider(
                          value: audio.volume,
                          onChanged: controller.setVolume,
                        ),
                      ),
                      const Icon(Icons.volume_up,
                          color: Palette.textSecondary),
                    ],
                  ),
                  // "Log last night" and "Log a nap" buttons land in Task 20.
                ],
              ),
            ),
          ),
          const SlimNavBar(currentRoute: '/sleep'),
        ],
      ),
    );
  }
}
```

```dart
// lib/ui/sleep/pre_sleep_sheet.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../application/audio_controller.dart';
import '../../application/providers.dart';
import '../../application/session_service.dart';
import '../../data/repositories/settings_repository.dart';
import '../common/time_format.dart';
import '../theme.dart';

Future<void> showPreSleepSheet(BuildContext context) => showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Palette.night700,
      builder: (_) => const PreSleepSheet(),
    );

class PreSleepSheet extends ConsumerStatefulWidget {
  const PreSleepSheet({super.key});

  @override
  ConsumerState<PreSleepSheet> createState() => _PreSleepSheetState();
}

class _PreSleepSheetState extends ConsumerState<PreSleepSheet> {
  AlarmConfig? _alarm;
  String? _soundId;
  Duration? _fade; // null = all night

  @override
  void initState() {
    super.initState();
    ref.read(settingsRepositoryProvider).alarmConfig().then((config) {
      if (mounted) setState(() => _alarm = config);
    });
  }

  Future<void> _save(AlarmConfig config) async {
    await ref.read(settingsRepositoryProvider).setAlarmConfig(config);
    setState(() => _alarm = config);
  }

  Future<void> _begin() async {
    await ref.read(sessionServiceProvider).beginNight();
    // Task 17 adds: schedule the native alarm here when _alarm!.enabled.
    if (_soundId != null) {
      final sound = ambientSounds.firstWhere((s) => s.id == _soundId);
      final audio = ref.read(audioControllerProvider.notifier);
      audio.setFade(_fade);
      await audio.play(sound);
    }
    if (mounted) {
      Navigator.of(context).pop();
      context.go('/sleeping');
    }
  }

  @override
  Widget build(BuildContext context) {
    final alarm = _alarm;
    return Padding(
      padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: 20 + MediaQuery.of(context).viewInsets.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('The Offering',
              style: TextStyle(fontSize: 22, color: Palette.candleGold)),
          const SizedBox(height: 12),
          if (alarm != null)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Rite of Awakening',
                  style: TextStyle(color: Palette.textPrimary)),
              subtitle: Text(
                  'at ${minuteOfDayLabel(alarm.hour * 60 + alarm.minute)}',
                  style: const TextStyle(color: Palette.textSecondary)),
              value: alarm.enabled,
              onChanged: (v) => _save(alarm.copyWith(enabled: v)),
              secondary: TextButton(
                onPressed: () async {
                  final picked = await showTimePicker(
                      context: context,
                      initialTime: TimeOfDay(
                          hour: alarm.hour, minute: alarm.minute));
                  if (picked != null) {
                    await _save(alarm.copyWith(
                        hour: picked.hour, minute: picked.minute));
                  }
                },
                child: const Text('Change'),
              ),
            ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: const Text('Silence'),
                selected: _soundId == null,
                onSelected: (_) => setState(() => _soundId = null),
              ),
              for (final sound in ambientSounds)
                ChoiceChip(
                  label: Text(sound.name),
                  selected: _soundId == sound.id,
                  onSelected: (_) => setState(() => _soundId = sound.id),
                ),
            ],
          ),
          const SizedBox(height: 12),
          SegmentedButton<Duration?>(
            segments: const [
              ButtonSegment(
                  value: Duration(minutes: 15), label: Text('15m')),
              ButtonSegment(
                  value: Duration(minutes: 30), label: Text('30m')),
              ButtonSegment(
                  value: Duration(minutes: 60), label: Text('60m')),
              ButtonSegment(value: null, label: Text('All night')),
            ],
            selected: {_fade},
            onSelectionChanged: (s) => setState(() => _fade = s.first),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _begin,
              child: const Text('Sleep now'),
            ),
          ),
        ],
      ),
    );
  }
}
```

```dart
// lib/ui/sleep/sleeping_screen.dart
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../application/audio_controller.dart';
import '../../application/session_service.dart';
import '../common/motion.dart';
import '../common/time_format.dart';
import '../theme.dart';

class SleepingScreen extends ConsumerStatefulWidget {
  const SleepingScreen({super.key});

  @override
  ConsumerState<SleepingScreen> createState() => _SleepingScreenState();
}

class _SleepingScreenState extends ConsumerState<SleepingScreen> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(
        const Duration(seconds: 10), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  Future<void> _wake({DateTime? endUtcOverride}) async {
    await ref.read(audioControllerProvider.notifier).stop();
    final result = await ref
        .read(sessionServiceProvider)
        .endNight(endUtcOverride: endUtcOverride);
    if (!mounted) return;
    switch (result) {
      case EndDiscardedFalseStart():
        await showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('A false start'),
            content: const Text(
                'That rest was too brief to count. The Old One drowses on — '
                'settle back in whenever you are ready.'),
            actions: [
              TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('OK')),
            ],
          ),
        );
        if (mounted) context.go('/');
      case EndNeedsTrim(:final suggestedEndUtc):
        await _resolveTrim(suggestedEndUtc);
      case EndCompleted(:final result):
        context.go('/summary', extra: result);
    }
  }

  Future<void> _resolveTrim(DateTime suggestedEndUtc) async {
    final suggestedLocal = suggestedEndUtc.toLocal();
    final choice = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('A long slumber'),
        content: Text(
            'This offering ran past 14 hours. When did you really wake? '
            'Suggested: ${hhmm(suggestedLocal)}.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop('pick'),
              child: const Text('Pick a time')),
          FilledButton(
              onPressed: () => Navigator.of(ctx).pop('suggested'),
              child: const Text('Use suggested')),
        ],
      ),
    );
    if (!mounted || choice == null) return;
    var endUtc = suggestedEndUtc;
    if (choice == 'pick') {
      final picked = await showTimePicker(
          context: context,
          initialTime: TimeOfDay.fromDateTime(suggestedLocal));
      if (picked == null || !mounted) return;
      endUtc = DateTime(suggestedLocal.year, suggestedLocal.month,
              suggestedLocal.day, picked.hour, picked.minute)
          .toUtc();
    }
    await _wake(endUtcOverride: endUtc);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            Text(hhmm(DateTime.now()),
                style: const TextStyle(
                    fontSize: 64, color: Palette.lavenderDim)),
            const BreathingVoid(),
            TextButton(
              onPressed: _wake,
              child: const Text('I have awakened',
                  style:
                      TextStyle(fontSize: 18, color: Palette.textSecondary)),
            ),
          ],
        ),
      ),
    );
  }
}

/// Slow-breathing void: a dim pulsing circle (spec §3.3 step 2).
class BreathingVoid extends StatefulWidget {
  const BreathingVoid({super.key});

  @override
  State<BreathingVoid> createState() => _BreathingVoidState();
}

class _BreathingVoidState extends State<BreathingVoid>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
      vsync: this, duration: const Duration(seconds: 5));

  @override
  void initState() {
    super.initState();
    if (uiAnimationsEnabled) _controller.repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: Tween(begin: 0.92, end: 1.08).animate(
          CurvedAnimation(parent: _controller, curve: Curves.easeInOut)),
      child: Container(
        width: 140,
        height: 140,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(colors: [
            Palette.night300.withValues(alpha: 0.55),
            Colors.transparent,
          ]),
        ),
      ),
    );
  }
}
```

In `lib/ui/router.dart`: add imports

```dart
import 'sleep/sleep_tab_screen.dart';
import 'sleep/sleeping_screen.dart';
```

replace the `/sleep` stub and add `/sleeping`:

```dart
        GoRoute(path: '/sleep', builder: (_, __) => const SleepTabScreen()),
        GoRoute(
            path: '/sleeping', builder: (_, __) => const SleepingScreen()),
```

- [ ] **Step 4: Run tests to verify they pass**

Run: `flutter test test/ui/session_flow_test.dart`
Expected: `All tests passed!`
Note: the false-start test exercises `_wake` ending the session milliseconds after it began — under 30 minutes, so `EndDiscardedFalseStart` fires.

- [ ] **Step 5: Commit**

```powershell
git add lib/ui/sleep lib/ui/router.dart test/ui/session_flow_test.dart
git commit -m "feat: add session flow UI (sleep tab, pre-sleep sheet, sleeping screen)"
```

---

### Task 16: Morning summary — "Rite of Dawn"

**Files:**
- Create: `lib/ui/sleep/morning_summary_screen.dart`
- Modify: `lib/ui/router.dart` (add `/summary`)
- Test: `test/ui/morning_summary_test.dart`

Spec §3.3 step 4: duration, score with breakdown, vitality change, creature reactions (arrivals/returns announced here), one-line sleep tip. Cold-start nights show the "still learning your rhythm" copy instead of a consistency row; duplicate nights (decision #8) show the unscored explanation.

- [ ] **Step 1: Write the failing widget tests**

```dart
// test/ui/morning_summary_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slumber_cult/application/session_service.dart';
import 'package:slumber_cult/domain/colony_rules.dart';
import 'package:slumber_cult/domain/entities/creature.dart';
import 'package:slumber_cult/domain/entities/score_breakdown.dart';
import 'package:slumber_cult/domain/entities/sleep_session.dart';
import 'package:slumber_cult/ui/sleep/morning_summary_screen.dart';
import 'package:slumber_cult/ui/theme.dart';

SleepSession session() => SleepSession(
      id: 1,
      startUtc: DateTime.utc(2026, 6, 10, 22),
      endUtc: DateTime.utc(2026, 6, 11, 6),
      localOffsetMin: 0,
      type: SessionType.night,
      goalMinutes: 480,
    );

Future<void> pump(WidgetTester tester, MorningResult result) =>
    tester.pumpWidget(MaterialApp(
        theme: buildTheme(),
        home: MorningSummaryScreen(result: result)));

void main() {
  testWidgets('shows score, breakdown, vitality, and event flavor',
      (tester) async {
    await pump(
        tester,
        MorningResult(
          session: session(),
          breakdown: const ScoreBreakdown(
              durationPoints: 60, consistencyPoints: 40),
          vitalityBefore: 70,
          vitalityAfter: 79,
          events: const [
            BlessingEarned(),
            CreatureArrived(Species.mosskin),
          ],
        ));
    expect(find.text('Rite of Dawn'), findsOneWidget);
    expect(find.text('100'), findsOneWidget); // the score
    expect(find.textContaining('8h 00m'), findsOneWidget);
    expect(find.textContaining('70 → 79'), findsOneWidget);
    expect(find.text('A blessing settles over the temple.'), findsOneWidget);
    expect(find.textContaining('mosskin'), findsOneWidget);
    expect(find.textContaining('Tip:'), findsOneWidget);
  });

  testWidgets('cold start swaps the consistency row for learning copy',
      (tester) async {
    await pump(
        tester,
        MorningResult(
          session: session(),
          breakdown: const ScoreBreakdown(
              durationPoints: 100, consistencyPoints: 0, coldStart: true),
          vitalityBefore: 70,
          vitalityAfter: 79,
          events: const [],
        ));
    expect(find.textContaining('still learning your rhythm'), findsOneWidget);
    expect(find.textContaining('Consistency'), findsNothing);
  });

  testWidgets('duplicate night explains the unscored rest', (tester) async {
    await pump(
        tester,
        MorningResult(
          session: session(),
          breakdown: null,
          vitalityBefore: 70,
          vitalityAfter: 70,
          events: const [],
          alreadyScoredTonight: true,
        ));
    expect(find.textContaining('already received'), findsOneWidget);
  });
}
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `flutter test test/ui/morning_summary_test.dart`
Expected: FAIL — `MorningSummaryScreen` doesn't exist.

- [ ] **Step 3: Implement the screen and wire the route**

```dart
// lib/ui/sleep/morning_summary_screen.dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../application/session_service.dart';
import '../../domain/colony_rules.dart';
import '../../domain/vitality_calculator.dart';
import '../common/time_format.dart';
import '../theme.dart';

const sleepTips = [
  'Keep your bedtime within the same hour each night — rhythm beats '
      'duration.',
  'Dim screens an hour before the Offering; bright light delays sleep.',
  'A cool, dark room helps the body drift deeper.',
  'Caffeine lingers for about six hours. Guard the afternoon.',
  'If you cannot sleep after 20 minutes, rise briefly and return calm.',
];

String flavorFor(ColonyEvent event) => switch (event) {
      BlessingEarned() => 'A blessing settles over the temple.',
      CreatureArrived(:final species) =>
        'A new Somnling — the ${species.name} — has crept from the void!',
      CreatureReturned() => 'A wanderer has come home.',
      CreatureWandered() =>
        'One of your flock has wandered into the void… rest well and they '
            'will return.',
      TempleLevelUp(:final newLevel) => 'The temple grows (level $newLevel)!',
    };

class MorningSummaryScreen extends StatelessWidget {
  final MorningResult result;
  const MorningSummaryScreen({super.key, required this.result});

  @override
  Widget build(BuildContext context) {
    final breakdown = result.breakdown;
    final session = result.session;
    final tip = sleepTips[session.endUtc!.day % sleepTips.length];
    final bandAfter = VitalityBand.of(result.vitalityAfter);
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const Text('Rite of Dawn',
                style: TextStyle(fontSize: 26, color: Palette.candleGold)),
            const SizedBox(height: 16),
            Text('You rested ${durationLabel(session.durationMinutes!)}',
                style:
                    const TextStyle(fontSize: 18, color: Palette.textPrimary)),
            const SizedBox(height: 16),
            if (result.alreadyScoredTonight)
              const Text(
                  "The Old One has already received tonight's offering — "
                  'this rest is logged, unscored.',
                  style: TextStyle(color: Palette.textSecondary))
            else if (breakdown != null) ...[
              Center(
                child: Text('${breakdown.total}',
                    style: const TextStyle(
                        fontSize: 72, color: Palette.lavender)),
              ),
              const Center(
                child: Text('sleep score',
                    style: TextStyle(color: Palette.textSecondary)),
              ),
              const SizedBox(height: 12),
              _row('Duration', '${breakdown.durationPoints} pts'),
              if (breakdown.coldStart)
                const Text(
                    'The Old One is still learning your rhythm — scores use '
                    'duration only for the first three nights.',
                    style: TextStyle(color: Palette.textSecondary))
              else
                _row('Consistency', '${breakdown.consistencyPoints} pts'),
              const SizedBox(height: 12),
              _row(
                  'Colony vitality',
                  '${result.vitalityBefore.round()} → '
                      '${result.vitalityAfter.round()} (${bandAfter.name})'),
            ],
            const SizedBox(height: 16),
            for (final event in result.events)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(flavorFor(event),
                    style: const TextStyle(color: Palette.mint)),
              ),
            const SizedBox(height: 16),
            Text('Tip: $tip',
                style: const TextStyle(color: Palette.textSecondary)),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () => context.go('/'),
              child: const Text('Return to the Temple'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(color: Palette.textPrimary)),
            Text(value, style: const TextStyle(color: Palette.candleGold)),
          ],
        ),
      );
}
```

In `lib/ui/router.dart`: add imports

```dart
import '../application/session_service.dart';
import 'sleep/morning_summary_screen.dart';
```

and the route:

```dart
        GoRoute(
            path: '/summary',
            builder: (_, state) => MorningSummaryScreen(
                result: state.extra! as MorningResult)),
```

- [ ] **Step 4: Run tests to verify they pass**

Run: `flutter test test/ui/morning_summary_test.dart`
Expected: `All tests passed!`

- [ ] **Step 5: Commit**

```powershell
git add lib/ui/sleep/morning_summary_screen.dart lib/ui/router.dart test/ui/morning_summary_test.dart
git commit -m "feat: add Rite of Dawn morning summary"
```

---

### Task 17: Alarm — "Rite of Awakening"

**Files:**
- Create: `lib/domain/alarm_schedule.dart`
- Create: `lib/application/alarm_service.dart`
- Create: `lib/ui/alarm/wake_screen.dart`
- Modify: `lib/main.dart` (Alarm.init + ring-stream navigation)
- Modify: `lib/ui/router.dart` (add `/wake`)
- Modify: `lib/ui/sleep/pre_sleep_sheet.dart` (schedule on begin, permission fallback)
- Modify: `android/app/src/main/AndroidManifest.xml`, `android/app/build.gradle.kts`, `ios/Runner/Info.plist`
- Modify: `test/ui/session_flow_test.dart` (fake alarm service override)
- Test: `test/domain/alarm_schedule_test.dart`

Spec §3.5: weekday repeat, gentle bundled sounds, snooze, **native scheduling** via the `alarm` package, full-screen wake UI, permission-denial degradation (§6). The next-fire computation is pure and TDD'd; plugin calls go on the manual device checklist (Task 23).

**API-drift note:** the `AlarmSettings` fields below match `alarm` 5.x (`volumeSettings`, `notificationSettings`). If the resolved major differs, keep the behavior — loop audio, vibrate, ~30s volume fade-in, full-screen intent, the notification title/body — and rename fields per the package changelog.

- [ ] **Step 1: Write the failing tests for next-fire math**

```dart
// test/domain/alarm_schedule_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:slumber_cult/domain/alarm_schedule.dart';

void main() {
  // 2026-06-10 is a Wednesday.
  test('fires later today when the time has not passed', () {
    final fire = nextAlarmFire(
        now: DateTime(2026, 6, 10, 6, 0),
        hour: 7,
        minute: 0,
        weekdays: {});
    expect(fire, DateTime(2026, 6, 10, 7, 0));
  });

  test('fires tomorrow when the time has passed', () {
    final fire = nextAlarmFire(
        now: DateTime(2026, 6, 10, 8, 0),
        hour: 7,
        minute: 0,
        weekdays: {});
    expect(fire, DateTime(2026, 6, 11, 7, 0));
  });

  test('exactly now is not "after" — rolls to the next day', () {
    final fire = nextAlarmFire(
        now: DateTime(2026, 6, 10, 7, 0),
        hour: 7,
        minute: 0,
        weekdays: {});
    expect(fire, DateTime(2026, 6, 11, 7, 0));
  });

  test('respects a weekday repeat set', () {
    final fire = nextAlarmFire(
        now: DateTime(2026, 6, 10, 6, 0), // Wednesday
        hour: 7,
        minute: 0,
        weekdays: {DateTime.monday});
    expect(fire, DateTime(2026, 6, 15, 7, 0)); // next Monday
  });

  test('same weekday with a future time fires today', () {
    final fire = nextAlarmFire(
        now: DateTime(2026, 6, 10, 6, 0),
        hour: 7,
        minute: 0,
        weekdays: {DateTime.wednesday});
    expect(fire, DateTime(2026, 6, 10, 7, 0));
  });
}
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `flutter test test/domain/alarm_schedule_test.dart`
Expected: FAIL — `nextAlarmFire` not defined.

- [ ] **Step 3: Implement the pure scheduling function**

```dart
// lib/domain/alarm_schedule.dart

/// Next local fire time for an alarm at [hour]:[minute].
/// [weekdays] uses DateTime.monday..sunday; empty means "next occurrence".
DateTime nextAlarmFire({
  required DateTime now,
  required int hour,
  required int minute,
  required Set<int> weekdays,
}) {
  var candidate = DateTime(now.year, now.month, now.day, hour, minute);
  for (var i = 0; i <= 7; i++) {
    final valid = candidate.isAfter(now) &&
        (weekdays.isEmpty || weekdays.contains(candidate.weekday));
    if (valid) return candidate;
    // Re-derive from components so the wall-clock time survives DST shifts.
    candidate = DateTime(
        candidate.year, candidate.month, candidate.day + 1, hour, minute);
  }
  throw StateError('unreachable: an alarm always fires within 8 days');
}
```

- [ ] **Step 4: Run tests to verify they pass**

Run: `flutter test test/domain/alarm_schedule_test.dart`
Expected: `All tests passed!`

- [ ] **Step 5: Implement AlarmService, wake screen, and platform config**

```dart
// lib/application/alarm_service.dart
import 'package:alarm/alarm.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

import '../data/repositories/settings_repository.dart';
import '../domain/alarm_schedule.dart';

class AlarmService {
  static const alarmId = 1;

  /// Requests notification + exact-alarm permissions. False means the alarm
  /// cannot reliably fire; callers must surface the degradation UI (spec §6).
  Future<bool> ensurePermissions() async {
    final notification = await Permission.notification.request();
    final exact = await Permission.scheduleExactAlarm.request();
    return notification.isGranted &&
        exact != PermissionStatus.denied &&
        exact != PermissionStatus.permanentlyDenied;
  }

  Future<DateTime> scheduleAt(DateTime fireLocal, AlarmConfig config) async {
    await Alarm.set(
      alarmSettings: AlarmSettings(
        id: alarmId,
        dateTime: fireLocal,
        assetAudioPath: config.soundAsset,
        loopAudio: true,
        vibrate: true,
        androidFullScreenIntent: true,
        volumeSettings:
            VolumeSettings.fade(fadeDuration: const Duration(seconds: 30)),
        notificationSettings: const NotificationSettings(
          title: 'Rite of Awakening',
          body: 'The Old One stirs. Rise.',
          stopButton: 'I have awakened',
        ),
      ),
    );
    return fireLocal;
  }

  Future<DateTime> scheduleNext(AlarmConfig config, {DateTime? now}) {
    final fire = nextAlarmFire(
      now: now ?? DateTime.now(),
      hour: config.hour,
      minute: config.minute,
      weekdays: config.weekdays,
    );
    return scheduleAt(fire, config);
  }

  Future<void> stop() async {
    await Alarm.stop(alarmId);
  }

  Future<void> snooze(AlarmConfig config) async {
    await stop();
    await scheduleAt(
        DateTime.now().add(Duration(minutes: config.snoozeMinutes)), config);
  }
}

final alarmServiceProvider = Provider((ref) => AlarmService());
```

```dart
// lib/ui/alarm/wake_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../application/alarm_service.dart';
import '../../application/providers.dart';
import '../../application/session_service.dart';
import '../common/time_format.dart';
import '../theme.dart';

class WakeScreen extends ConsumerWidget {
  const WakeScreen({super.key});

  Future<void> _dismiss(BuildContext context, WidgetRef ref) async {
    await ref.read(alarmServiceProvider).stop();
    final service = ref.read(sessionServiceProvider);
    if (await service.openSession() == null) {
      if (context.mounted) context.go('/');
      return;
    }
    var result = await service.endNight();
    // Alarm-driven wake: if the session somehow ran past 14h, accept the
    // suggested cap (the dialog-based trim lives in the sleeping screen).
    if (result is EndNeedsTrim) {
      result = await service.endNight(
          endUtcOverride: result.suggestedEndUtc);
    }
    if (!context.mounted) return;
    switch (result) {
      case EndCompleted(:final result):
        context.go('/summary', extra: result);
      default:
        context.go('/');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: Palette.night900,
      body: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            const Text('Rite of Awakening',
                style: TextStyle(fontSize: 26, color: Palette.candleGold)),
            Text(hhmm(DateTime.now()),
                style:
                    const TextStyle(fontSize: 64, color: Palette.lavender)),
            FilledButton(
              style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 48, vertical: 24)),
              onPressed: () => _dismiss(context, ref),
              child: const Text('I HAVE AWAKENED',
                  style: TextStyle(fontSize: 20)),
            ),
            TextButton(
              onPressed: () async {
                final config = await ref
                    .read(settingsRepositoryProvider)
                    .alarmConfig();
                await ref.read(alarmServiceProvider).snooze(config);
                if (context.mounted) context.go('/sleeping');
              },
              child: const Text('Snooze',
                  style: TextStyle(color: Palette.textSecondary)),
            ),
          ],
        ),
      ),
    );
  }
}
```

In `lib/ui/router.dart`: add `import 'alarm/wake_screen.dart';` and the route:

```dart
        GoRoute(path: '/wake', builder: (_, __) => const WakeScreen()),
```

In `lib/main.dart`: initialize the alarm plugin and navigate on ring. Replace the existing `main()` and state class with:

```dart
import 'dart:async';

import 'package:alarm/alarm.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'application/providers.dart';
import 'data/database.dart';
import 'data/repositories/settings_repository.dart';
import 'ui/router.dart';
import 'ui/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Alarm.init();
  final db = AppDatabase();
  final onboarded = await SettingsRepository(db).onboardingComplete();
  runApp(ProviderScope(
    overrides: [databaseProvider.overrideWithValue(db)],
    child: SlumberCultApp(onboarded: onboarded),
  ));
}

class SlumberCultApp extends StatefulWidget {
  final bool onboarded;
  const SlumberCultApp({super.key, required this.onboarded});

  @override
  State<SlumberCultApp> createState() => _SlumberCultAppState();
}

class _SlumberCultAppState extends State<SlumberCultApp> {
  late final GoRouter _router = buildRouter(onboarded: widget.onboarded);
  StreamSubscription<AlarmSettings>? _ringSub;

  @override
  void initState() {
    super.initState();
    _ringSub = Alarm.ringStream.stream.listen((_) => _router.go('/wake'));
  }

  @override
  void dispose() {
    _ringSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Slumber Cult',
      theme: buildTheme(),
      routerConfig: _router,
    );
  }
}
```

In `lib/ui/sleep/pre_sleep_sheet.dart`: add imports

```dart
import 'package:permission_handler/permission_handler.dart';
import '../../application/alarm_service.dart';
```

and inside `_begin()`, directly after `beginNight()` (replacing the Task-15 comment line):

```dart
    final alarm = _alarm;
    if (alarm != null && alarm.enabled) {
      final service = ref.read(alarmServiceProvider);
      if (await service.ensurePermissions()) {
        await service.scheduleNext(alarm);
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: const Text(
              'Alarm permissions are missing — the Rite of Awakening '
              'cannot sound.'),
          action:
              SnackBarAction(label: 'Settings', onPressed: openAppSettings),
        ));
      }
    }
```

**Platform config.** In `android/app/src/main/AndroidManifest.xml`, inside `<manifest>` before `<application>`:

```xml
    <uses-permission android:name="android.permission.POST_NOTIFICATIONS" />
    <uses-permission android:name="android.permission.SCHEDULE_EXACT_ALARM" />
    <uses-permission android:name="android.permission.USE_EXACT_ALARM" />
    <uses-permission android:name="android.permission.WAKE_LOCK" />
    <uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED" />
    <uses-permission android:name="android.permission.USE_FULL_SCREEN_INTENT" />
    <uses-permission android:name="android.permission.FOREGROUND_SERVICE" />
```

In `android/app/build.gradle.kts`, inside `defaultConfig { ... }`, set `minSdk = 23` (replace the `flutter.minSdkVersion` line; the `alarm` package needs 23+). If the project generated a Groovy `build.gradle` instead, the line is `minSdkVersion 23`.

In `ios/Runner/Info.plist`, inside the top-level `<dict>`:

```xml
    <key>UIBackgroundModes</key>
    <array>
        <string>audio</string>
    </array>
```

- [ ] **Step 6: Keep the session-flow widget tests green with a fake alarm service**

The pre-sleep sheet now calls plugin-backed code, which is missing in widget tests. In `test/ui/session_flow_test.dart`, add imports

```dart
import 'package:slumber_cult/application/alarm_service.dart';
import 'package:slumber_cult/data/repositories/settings_repository.dart';
```

add this fake at the bottom of the file:

```dart
class FakeAlarmService extends AlarmService {
  @override
  Future<bool> ensurePermissions() async => true;

  @override
  Future<DateTime> scheduleAt(DateTime fireLocal, AlarmConfig config) async =>
      fireLocal;

  @override
  Future<void> stop() async {}
}
```

and extend the overrides inside `pumpAt`:

```dart
    overrides: [
      databaseProvider.overrideWithValue(db),
      alarmServiceProvider.overrideWithValue(FakeAlarmService()),
    ],
```

- [ ] **Step 7: Run the full test suite and analyzer**

Run: `flutter test`
Expected: `All tests passed!`
Run: `flutter analyze`
Expected: `No issues found!`

- [ ] **Step 8: Commit**

```powershell
git add lib/domain/alarm_schedule.dart lib/application/alarm_service.dart lib/ui/alarm lib/ui/router.dart lib/ui/sleep/pre_sleep_sheet.dart lib/main.dart android/app/src/main/AndroidManifest.xml android/app/build.gradle.kts ios/Runner/Info.plist test/domain/alarm_schedule_test.dart test/ui/session_flow_test.dart
git commit -m "feat: add Rite of Awakening alarm (native scheduling, wake screen, snooze)"
```

---

### Task 18: Stats — "The Obelisk"

**Files:**
- Create: `lib/application/stats_data.dart`
- Create: `lib/ui/stats/charts.dart`
- Create: `lib/ui/stats/stats_screen.dart`
- Modify: `lib/application/providers.dart` (add `completedSessionsProvider`)
- Modify: `lib/ui/router.dart` (replace `/stats` stub)
- Test: `test/application/stats_data_test.dart`
- Test: `test/ui/stats_screen_test.dart`

Spec §3.6: four charts (score history, duration vs goal, bed/wake scatter, vitality trend) with week/month/all ranges; §3.7: naps visible but never charted into scores; §6: friendly empty states. The vitality trend replays the EMA over the **full** history (Task 5's `series`) so a short visible range still shows correct values.

- [ ] **Step 1: Write the failing tests**

```dart
// test/application/stats_data_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:slumber_cult/application/stats_data.dart';
import 'package:slumber_cult/domain/entities/score_breakdown.dart';
import 'package:slumber_cult/domain/entities/sleep_session.dart';

SleepSession night(DateTime startUtc, {int? score = 80}) => SleepSession(
      id: startUtc.day,
      startUtc: startUtc,
      endUtc: startUtc.add(const Duration(hours: 8)),
      localOffsetMin: 0,
      type: SessionType.night,
      goalMinutes: 480,
      score: score,
      breakdown: score == null
          ? null
          : const ScoreBreakdown(durationPoints: 60, consistencyPoints: 20),
    );

void main() {
  final now = DateTime.utc(2026, 6, 30, 12);

  test('empty history produces empty data', () {
    final data = StatsData.build(
        sessions: [], range: StatsRange.week, now: now, goalMinutes: 480);
    expect(data.nights, isEmpty);
    expect(data.vitalitySeries, isEmpty);
  });

  test('week range keeps only the last 7 days', () {
    final sessions = [
      for (var day = 1; day <= 29; day++)
        night(DateTime.utc(2026, 6, day, 22)),
    ];
    final data = StatsData.build(
        sessions: sessions,
        range: StatsRange.week,
        now: now,
        goalMinutes: 480);
    expect(data.nights.length, lessThan(sessions.length));
    expect(data.nights.length, greaterThanOrEqualTo(6));
    expect(data.vitalitySeries.length, data.nights.length);
  });

  test('vitality replays over the full history, not just the range', () {
    final sessions = [
      for (var day = 1; day <= 29; day++)
        night(DateTime.utc(2026, 6, day, 22), score: 100),
    ];
    final data = StatsData.build(
        sessions: sessions,
        range: StatsRange.week,
        now: now,
        goalMinutes: 480);
    // After weeks of perfect nights the EMA is far above the initial 70.
    expect(data.vitalitySeries.first, greaterThan(95));
  });

  test('naps are summarized but never charted as nights', () {
    final sessions = [
      night(DateTime.utc(2026, 6, 29, 22)),
      SleepSession(
        startUtc: DateTime.utc(2026, 6, 29, 13),
        endUtc: DateTime.utc(2026, 6, 29, 14),
        localOffsetMin: 0,
        type: SessionType.nap,
        goalMinutes: 480,
      ),
    ];
    final data = StatsData.build(
        sessions: sessions,
        range: StatsRange.week,
        now: now,
        goalMinutes: 480);
    expect(data.nights, hasLength(1));
    expect(data.napCount, 1);
    expect(data.napMinutes, 60);
  });

  test('unscored nights are excluded from charts', () {
    final data = StatsData.build(
        sessions: [night(DateTime.utc(2026, 6, 29, 22), score: null)],
        range: StatsRange.all,
        now: now,
        goalMinutes: 480);
    expect(data.nights, isEmpty);
  });
}
```

```dart
// test/ui/stats_screen_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slumber_cult/application/providers.dart';
import 'package:slumber_cult/data/database.dart';
import 'package:slumber_cult/data/repositories/session_repository.dart';
import 'package:slumber_cult/domain/entities/score_breakdown.dart';
import 'package:slumber_cult/domain/entities/sleep_session.dart';
import 'package:slumber_cult/ui/common/motion.dart';
import 'package:slumber_cult/ui/router.dart';
import 'package:slumber_cult/ui/stats/charts.dart';
import 'package:slumber_cult/ui/theme.dart';

import '../helpers/test_db.dart';

Future<void> seedNights(AppDatabase db, int count) async {
  final sessions = SessionRepository(db);
  for (var day = 1; day <= count; day++) {
    final start = DateTime.utc(2026, 5, day, 22);
    await sessions.insertCompleted(SleepSession(
      startUtc: start,
      endUtc: start.add(const Duration(hours: 8)),
      localOffsetMin: 0,
      type: SessionType.night,
      goalMinutes: 480,
      score: 60 + day,
      breakdown:
          const ScoreBreakdown(durationPoints: 50, consistencyPoints: 20),
    ));
  }
}

void main() {
  setUp(() => uiAnimationsEnabled = false);

  testWidgets('empty state shows friendly copy', (tester) async {
    final db = openTestDb();
    addTearDown(db.close);
    await tester.pumpWidget(ProviderScope(
      overrides: [databaseProvider.overrideWithValue(db)],
      child: MaterialApp.router(
          theme: buildTheme(),
          routerConfig: buildRouter(onboarded: true)..go('/stats')),
    ));
    await tester.pumpAndSettle();
    expect(find.textContaining('first offering'), findsOneWidget);
  });

  testWidgets('renders the charts with a single night of data',
      (tester) async {
    final db = openTestDb();
    addTearDown(db.close);
    await seedNights(db, 1);
    await tester.pumpWidget(ProviderScope(
      overrides: [databaseProvider.overrideWithValue(db)],
      child: MaterialApp.router(
          theme: buildTheme(),
          routerConfig: buildRouter(onboarded: true)..go('/stats')),
    ));
    await tester.pumpAndSettle();
    expect(find.byType(ScoreHistoryChart), findsOneWidget);
  });

  testWidgets('renders all four charts with 30 nights of data',
      (tester) async {
    final db = openTestDb();
    addTearDown(db.close);
    await seedNights(db, 30);
    await tester.pumpWidget(ProviderScope(
      overrides: [databaseProvider.overrideWithValue(db)],
      child: MaterialApp.router(
          theme: buildTheme(),
          routerConfig: buildRouter(onboarded: true)..go('/stats')),
    ));
    await tester.pumpAndSettle();
    // Default range is "all" so seeded data is always visible.
    expect(find.byType(ScoreHistoryChart), findsOneWidget);
    await tester.scrollUntilVisible(find.byType(VitalityChart), 200);
    expect(find.byType(DurationChart), findsOneWidget);
    expect(find.byType(BedWakeScatter), findsOneWidget);
    expect(find.byType(VitalityChart), findsOneWidget);
  });
}
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `flutter test test/application/stats_data_test.dart test/ui/stats_screen_test.dart`
Expected: FAIL — `StatsData` and chart widgets don't exist.

- [ ] **Step 3: Implement data builder, charts, and screen**

```dart
// lib/application/stats_data.dart
import '../domain/entities/sleep_session.dart';
import '../domain/vitality_calculator.dart';

enum StatsRange { week, month, all }

class NightPoint {
  final DateTime nightOf; // experienced wake date
  final int score;
  final int durationMinutes;
  final int bedMinuteOfDay;
  final int wakeMinuteOfDay;

  const NightPoint({
    required this.nightOf,
    required this.score,
    required this.durationMinutes,
    required this.bedMinuteOfDay,
    required this.wakeMinuteOfDay,
  });
}

class StatsData {
  final List<NightPoint> nights; // scored nights in range, oldest first
  final List<double> vitalitySeries; // aligned 1:1 with [nights]
  final int napCount;
  final int napMinutes;
  final int goalMinutes;

  const StatsData({
    required this.nights,
    required this.vitalitySeries,
    required this.napCount,
    required this.napMinutes,
    required this.goalMinutes,
  });

  static StatsData build({
    required List<SleepSession> sessions, // completed, oldest first
    required StatsRange range,
    required DateTime now,
    required int goalMinutes,
  }) {
    final scoredNights = sessions
        .where((s) => s.type == SessionType.night && s.score != null)
        .toList();
    final fullVitality = const VitalityCalculator()
        .series([for (final s in scoredNights) s.score!]);

    final cutoff = switch (range) {
      StatsRange.week => now.subtract(const Duration(days: 7)),
      StatsRange.month => now.subtract(const Duration(days: 30)),
      StatsRange.all => null,
    };
    bool inRange(SleepSession s) =>
        cutoff == null || s.endUtc!.isAfter(cutoff.toUtc());

    final nights = <NightPoint>[];
    final vitality = <double>[];
    for (var i = 0; i < scoredNights.length; i++) {
      final s = scoredNights[i];
      if (!inRange(s)) continue;
      nights.add(NightPoint(
        nightOf: s.experiencedEnd!,
        score: s.score!,
        durationMinutes: s.durationMinutes!,
        bedMinuteOfDay: s.bedtimeMinuteOfDay,
        wakeMinuteOfDay: s.wakeMinuteOfDay!,
      ));
      vitality.add(fullVitality[i]);
    }

    final naps = sessions
        .where((s) => s.type == SessionType.nap && inRange(s))
        .toList();
    return StatsData(
      nights: nights,
      vitalitySeries: vitality,
      napCount: naps.length,
      napMinutes: naps.fold(0, (sum, s) => sum + (s.durationMinutes ?? 0)),
      goalMinutes: goalMinutes,
    );
  }
}
```

```dart
// lib/ui/stats/charts.dart
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../application/stats_data.dart';
import '../theme.dart';

class ChartCard extends StatelessWidget {
  final String title;
  final Widget child;
  const ChartCard({super.key, required this.title, required this.child});

  @override
  Widget build(BuildContext context) => Card(
        color: Palette.night700,
        margin: const EdgeInsets.only(bottom: 16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(color: Palette.lavender)),
              const SizedBox(height: 12),
              SizedBox(height: 180, child: child),
            ],
          ),
        ),
      );
}

class ScoreHistoryChart extends StatelessWidget {
  final StatsData data;
  const ScoreHistoryChart({super.key, required this.data});

  @override
  Widget build(BuildContext context) => LineChart(LineChartData(
        minY: 0,
        maxY: 100,
        titlesData: const FlTitlesData(show: false),
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          LineChartBarData(
            spots: [
              for (var i = 0; i < data.nights.length; i++)
                FlSpot(i.toDouble(), data.nights[i].score.toDouble()),
            ],
            color: Palette.lavender,
            isCurved: true,
            dotData: const FlDotData(show: true),
          ),
        ],
      ));
}

class DurationChart extends StatelessWidget {
  final StatsData data;
  const DurationChart({super.key, required this.data});

  @override
  Widget build(BuildContext context) => BarChart(BarChartData(
        titlesData: const FlTitlesData(show: false),
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        barGroups: [
          for (var i = 0; i < data.nights.length; i++)
            BarChartGroupData(x: i, barRods: [
              BarChartRodData(
                  toY: data.nights[i].durationMinutes / 60,
                  color: Palette.mint,
                  width: 6),
            ]),
        ],
        extraLinesData: ExtraLinesData(horizontalLines: [
          HorizontalLine(
              y: data.goalMinutes / 60,
              color: Palette.candleGold,
              dashArray: [6, 4]),
        ]),
      ));
}

class BedWakeScatter extends StatelessWidget {
  final StatsData data;
  const BedWakeScatter({super.key, required this.data});

  @override
  Widget build(BuildContext context) => ScatterChart(ScatterChartData(
        minY: 0,
        maxY: 24,
        titlesData: const FlTitlesData(show: false),
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        scatterSpots: [
          for (var i = 0; i < data.nights.length; i++) ...[
            ScatterSpot(
              i.toDouble(),
              data.nights[i].bedMinuteOfDay / 60,
              dotPainter:
                  FlDotCirclePainter(color: Palette.lavender, radius: 4),
            ),
            ScatterSpot(
              i.toDouble(),
              data.nights[i].wakeMinuteOfDay / 60,
              dotPainter:
                  FlDotCirclePainter(color: Palette.candleGold, radius: 4),
            ),
          ],
        ],
      ));
}

class VitalityChart extends StatelessWidget {
  final StatsData data;
  const VitalityChart({super.key, required this.data});

  @override
  Widget build(BuildContext context) => LineChart(LineChartData(
        minY: 0,
        maxY: 100,
        titlesData: const FlTitlesData(show: false),
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          LineChartBarData(
            spots: [
              for (var i = 0; i < data.vitalitySeries.length; i++)
                FlSpot(i.toDouble(), data.vitalitySeries[i]),
            ],
            color: Palette.mint,
            isCurved: true,
            dotData: const FlDotData(show: false),
          ),
        ],
      ));
}
```

```dart
// lib/ui/stats/stats_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../application/providers.dart';
import '../../application/stats_data.dart';
import '../common/time_format.dart';
import '../temple/slim_nav_bar.dart';
import '../theme.dart';
import 'charts.dart';

class StatsScreen extends ConsumerStatefulWidget {
  const StatsScreen({super.key});

  @override
  ConsumerState<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends ConsumerState<StatsScreen> {
  StatsRange _range = StatsRange.all;

  @override
  Widget build(BuildContext context) {
    final sessionsAsync = ref.watch(completedSessionsProvider);
    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: SafeArea(
              child: sessionsAsync.when(
                loading: () =>
                    const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(
                    child: Text('$e',
                        style:
                            const TextStyle(color: Palette.textSecondary))),
                data: (sessions) => FutureBuilder<int>(
                  future: ref.read(settingsRepositoryProvider).goalMinutes(),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) {
                      return const Center(
                          child: CircularProgressIndicator());
                    }
                    final data = StatsData.build(
                      sessions: sessions,
                      range: _range,
                      now: DateTime.now(),
                      goalMinutes: snapshot.data!,
                    );
                    return ListView(
                      padding: const EdgeInsets.all(20),
                      children: [
                        const Text('The Obelisk',
                            style: TextStyle(
                                fontSize: 28, color: Palette.textPrimary)),
                        const SizedBox(height: 12),
                        SegmentedButton<StatsRange>(
                          segments: const [
                            ButtonSegment(
                                value: StatsRange.week,
                                label: Text('Week')),
                            ButtonSegment(
                                value: StatsRange.month,
                                label: Text('Month')),
                            ButtonSegment(
                                value: StatsRange.all, label: Text('All')),
                          ],
                          selected: {_range},
                          onSelectionChanged: (s) =>
                              setState(() => _range = s.first),
                        ),
                        const SizedBox(height: 16),
                        if (data.nights.isEmpty)
                          const Padding(
                            padding: EdgeInsets.only(top: 48),
                            child: Text(
                              'The Obelisk awaits your first offering.\n'
                              'Charts appear after your first scored night.',
                              textAlign: TextAlign.center,
                              style:
                                  TextStyle(color: Palette.textSecondary),
                            ),
                          )
                        else ...[
                          ChartCard(
                              title: 'Sleep score',
                              child: ScoreHistoryChart(data: data)),
                          ChartCard(
                              title: 'Duration vs goal (hours)',
                              child: DurationChart(data: data)),
                          ChartCard(
                              title: 'Bed & wake times',
                              child: BedWakeScatter(data: data)),
                          ChartCard(
                              title: 'Colony vitality',
                              child: VitalityChart(data: data)),
                          if (data.napCount > 0)
                            Text(
                                'Rests this period: ${data.napCount} naps '
                                '(${durationLabel(data.napMinutes)})',
                                style: const TextStyle(
                                    color: Palette.textSecondary)),
                        ],
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
          const SlimNavBar(currentRoute: '/stats'),
        ],
      ),
    );
  }
}
```

In `lib/application/providers.dart`, add at the bottom (with `import '../domain/entities/sleep_session.dart';` at the top):

```dart
final completedSessionsProvider = StreamProvider<List<SleepSession>>(
    (ref) => ref.watch(sessionRepositoryProvider).watchCompleted());
```

In `lib/ui/router.dart`: add `import 'stats/stats_screen.dart';` and replace the stats stub:

```dart
        GoRoute(path: '/stats', builder: (_, __) => const StatsScreen()),
```

- [ ] **Step 4: Run tests to verify they pass**

Run: `flutter test test/application/stats_data_test.dart test/ui/stats_screen_test.dart`
Expected: `All tests passed!`

- [ ] **Step 5: Commit**

```powershell
git add lib/application/stats_data.dart lib/application/providers.dart lib/ui/stats lib/ui/router.dart test/application/stats_data_test.dart test/ui/stats_screen_test.dart
git commit -m "feat: add Obelisk stats (four charts, ranges, empty states)"
```

---

### Task 19: The living temple scene

**Files:**
- Create: `lib/ui/temple/species_painters.dart`
- Create: `lib/ui/temple/creature_widget.dart`
- Create: `lib/ui/temple/moon_phase_icon.dart`
- Create: `lib/ui/temple/temple_structure_painter.dart`
- Create: `lib/ui/temple/temple_scene.dart`
- Modify: `lib/ui/temple/temple_screen.dart` (full replacement of the Task-11 shell)
- Test: `test/ui/temple_scene_test.dart`

Spec §3.1 + §5: a layered Stack — background gradient, temple structure with per-level decorations, tappable altar/obelisk/shrine hotspots (with Semantics labels for tests and accessibility), wandering creatures, moon-phase vitality icon. All animation is deterministic (slot + tick, no `Random`) and disabled with `animate: false` for widget/golden tests.

- [ ] **Step 1: Write the failing widget tests**

```dart
// test/ui/temple_scene_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slumber_cult/domain/entities/colony_state.dart';
import 'package:slumber_cult/domain/entities/creature.dart';
import 'package:slumber_cult/domain/vitality_calculator.dart';
import 'package:slumber_cult/ui/temple/creature_widget.dart';
import 'package:slumber_cult/ui/temple/moon_phase_icon.dart';
import 'package:slumber_cult/ui/temple/temple_scene.dart';
import 'package:slumber_cult/ui/theme.dart';

List<Creature> roster(int present, {int wandered = 0}) => [
      for (var i = 0; i < present; i++)
        Creature(
            id: i + 1,
            species: Species.values[i % Species.values.length],
            arrivedAtUtc: DateTime.utc(2026, 6, 1 + i)),
      for (var i = 0; i < wandered; i++)
        Creature(
            id: 100 + i,
            species: Species.orbling,
            arrivedAtUtc: DateTime.utc(2026, 6, 20 + i),
            status: CreatureStatus.wandered),
    ];

Future<void> pumpScene(
  WidgetTester tester, {
  required ColonyState state,
  required List<Creature> creatures,
  VoidCallback? onAltar,
}) =>
    tester.pumpWidget(MaterialApp(
      theme: buildTheme(),
      home: Scaffold(
        body: TempleScene(
          state: state,
          creatures: creatures,
          animate: false,
          onAltarTap: onAltar ?? () {},
          onObeliskTap: () {},
          onShrineTap: () {},
        ),
      ),
    ));

void main() {
  testWidgets('renders one CreatureWidget per present creature',
      (tester) async {
    await pumpScene(tester,
        state: ColonyState.initial(), creatures: roster(4, wandered: 2));
    expect(find.byType(CreatureWidget), findsNWidgets(4));
  });

  testWidgets('altar hotspot is tappable', (tester) async {
    var tapped = false;
    await pumpScene(tester,
        state: ColonyState.initial(),
        creatures: roster(1),
        onAltar: () => tapped = true);
    await tester.tap(find.bySemanticsLabel('Altar — begin the Offering'));
    expect(tapped, isTrue);
  });

  testWidgets('moon phase reflects the vitality band', (tester) async {
    await tester.pumpWidget(MaterialApp(
        theme: buildTheme(),
        home: const MoonPhaseIcon(band: VitalityBand.ailing)));
    expect(find.bySemanticsLabel('Colony vitality: ailing'), findsOneWidget);
  });

  testWidgets('tapping a creature shows a deterministic flavor line',
      (tester) async {
    await pumpScene(tester,
        state: ColonyState.initial(), creatures: roster(1));
    await tester.tap(find.byType(CreatureWidget));
    await tester.pump();
    // id 1, first tap -> (1 + 1) % 5 = index 2 of the flavor list.
    expect(find.text('…zzz…'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3)); // bubble timer completes
    expect(find.text('…zzz…'), findsNothing);
  });
}
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `flutter test test/ui/temple_scene_test.dart`
Expected: FAIL — temple widgets don't exist.

- [ ] **Step 3: Implement the painters and widgets**

```dart
// lib/ui/temple/species_painters.dart
import 'package:flutter/material.dart';

import '../../domain/entities/creature.dart';
import '../theme.dart';

enum CreatureMood { happy, normal, sick }

const speciesBodyColor = {
  Species.orbling: Color(0xFF4A3A78),
  Species.mosskin: Color(0xFF3E5A4C),
  Species.lanterneye: Color(0xFF564597),
  Species.whisperwing: Color(0xFF3A4A78),
  Species.inkmaw: Color(0xFF2E2547),
  Species.starspawn: Color(0xFF5A4A8F),
};

/// One parameterized painter covers every species × mood combination —
/// a new species is a palette entry plus an accent case (spec §5).
class CreaturePainter extends CustomPainter {
  final Species species;
  final CreatureMood mood;

  const CreaturePainter({required this.species, required this.mood});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final body = Paint()..color = speciesBodyColor[species]!;

    final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(0, h * 0.15, w, h * 0.85), Radius.circular(w * 0.45));
    if (mood == CreatureMood.happy) {
      canvas.drawRRect(
          rect.inflate(2),
          Paint()
            ..color = Palette.candleGold.withValues(alpha: 0.35)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
    }
    canvas.drawRRect(rect, body);

    final accent = Paint()..color = Palette.candleGold;
    switch (species) {
      case Species.orbling:
        break; // the plain round friend
      case Species.mosskin:
        canvas.drawCircle(
            Offset(w * 0.3, h * 0.18), w * 0.07, Paint()..color = Palette.mint);
        canvas.drawCircle(Offset(w * 0.45, h * 0.12), w * 0.05,
            Paint()..color = Palette.mint);
      case Species.lanterneye:
        canvas.drawCircle(Offset(w * 0.5, h * 0.1), w * 0.08, accent);
      case Species.whisperwing:
        final wing = Path()
          ..moveTo(0, h * 0.4)
          ..quadraticBezierTo(-w * 0.25, h * 0.3, -w * 0.05, h * 0.7)
          ..close();
        canvas.drawPath(wing, Paint()..color = Palette.lavenderDim);
      case Species.inkmaw:
        final horn = Path()
          ..moveTo(w * 0.25, h * 0.2)
          ..lineTo(w * 0.18, 0)
          ..lineTo(w * 0.35, h * 0.15)
          ..close();
        canvas.drawPath(horn, Paint()..color = Palette.lavenderDim);
      case Species.starspawn:
        canvas.drawCircle(Offset(w * 0.75, h * 0.25), w * 0.04, accent);
        canvas.drawCircle(Offset(w * 0.2, h * 0.45), w * 0.03, accent);
    }

    // Eyes droop when sick.
    final eye = Paint()..color = Colors.white;
    final eyeY = mood == CreatureMood.sick ? h * 0.58 : h * 0.5;
    final eyeH = mood == CreatureMood.sick ? h * 0.06 : h * 0.11;
    canvas.drawOval(
        Rect.fromCenter(
            center: Offset(w * 0.35, eyeY), width: w * 0.11, height: eyeH),
        eye);
    canvas.drawOval(
        Rect.fromCenter(
            center: Offset(w * 0.65, eyeY), width: w * 0.11, height: eyeH),
        eye);

    if (mood == CreatureMood.sick) {
      // A tiny bandage (spec §2.2 "Ailing" presentation).
      canvas.save();
      canvas.translate(w * 0.72, h * 0.3);
      canvas.rotate(0.6);
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromCenter(
                  center: Offset.zero, width: w * 0.22, height: w * 0.1),
              const Radius.circular(2)),
          Paint()..color = Palette.candleGold.withValues(alpha: 0.8));
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(CreaturePainter old) =>
      old.species != species || old.mood != mood;
}
```

```dart
// lib/ui/temple/creature_widget.dart
import 'dart:async';

import 'package:flutter/material.dart';

import '../../domain/entities/creature.dart';
import '../theme.dart';
import 'species_painters.dart';

const flavorLines = [
  'mrrp.',
  'The void is comfy.',
  '…zzz…',
  'It dreams of you.',
  'Soft. Dark. Good.',
];

class CreatureWidget extends StatefulWidget {
  final Creature creature;
  final CreatureMood mood;
  final bool animate;

  const CreatureWidget({
    super.key,
    required this.creature,
    required this.mood,
    this.animate = true,
  });

  @override
  State<CreatureWidget> createState() => _CreatureWidgetState();
}

class _CreatureWidgetState extends State<CreatureWidget>
    with TickerProviderStateMixin {
  late final AnimationController _bob =
      AnimationController(vsync: this, duration: const Duration(seconds: 2));
  late final AnimationController _wiggle = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 400));
  Timer? _bubbleTimer;
  int _taps = 0;
  String? _bubble;

  @override
  void initState() {
    super.initState();
    if (widget.animate) _bob.repeat(reverse: true);
  }

  @override
  void dispose() {
    _bubbleTimer?.cancel();
    _bob.dispose();
    _wiggle.dispose();
    super.dispose();
  }

  void _onTap() {
    _taps++;
    if (widget.animate) _wiggle.forward(from: 0);
    // Deterministic flavor pick: no Random, fully testable.
    final line = flavorLines[
        ((widget.creature.id ?? 0) + _taps) % flavorLines.length];
    setState(() => _bubble = line);
    _bubbleTimer?.cancel();
    _bubbleTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _bubble = null);
    });
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_bubble != null)
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Palette.night300,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(_bubble!,
                  style: const TextStyle(
                      fontSize: 10, color: Palette.textPrimary)),
            ),
          AnimatedBuilder(
            animation: Listenable.merge([_bob, _wiggle]),
            builder: (context, child) => Transform.translate(
              offset: Offset(0, -3 * _bob.value),
              child: Transform.rotate(
                angle: 0.25 *
                    _wiggle.value *
                    (1 - _wiggle.value) *
                    4 *
                    ((widget.creature.id ?? 0).isEven ? 1 : -1),
                child: child,
              ),
            ),
            child: CustomPaint(
              size: const Size(40, 36),
              painter: CreaturePainter(
                  species: widget.creature.species, mood: widget.mood),
            ),
          ),
        ],
      ),
    );
  }
}
```

```dart
// lib/ui/temple/moon_phase_icon.dart
import 'package:flutter/material.dart';

import '../../domain/vitality_calculator.dart';
import '../theme.dart';

/// Vitality at a glance: full moon (thriving) → dark moon (fading).
class MoonPhaseIcon extends StatelessWidget {
  final VitalityBand band;
  const MoonPhaseIcon({super.key, required this.band});

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'Colony vitality: ${band.name}',
        child: CustomPaint(
            size: const Size(28, 28), painter: _MoonPainter(band)),
      );
}

class _MoonPainter extends CustomPainter {
  final VitalityBand band;
  const _MoonPainter(this.band);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2;
    final gold = Paint()..color = Palette.candleGold;
    final dark = Paint()..color = Palette.night700;
    final outline = Paint()
      ..color = Palette.candleGold
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    switch (band) {
      case VitalityBand.thriving:
        canvas.drawCircle(center, r, gold);
      case VitalityBand.content:
        canvas.drawCircle(center, r, gold);
        canvas.drawCircle(center.translate(-r * 0.5, 0), r * 0.8, dark);
      case VitalityBand.ailing:
        canvas.drawCircle(center, r, gold);
        canvas.drawCircle(center.translate(-r * 0.3, 0), r * 0.95, dark);
      case VitalityBand.fading:
        canvas.drawCircle(center, r, dark);
        canvas.drawCircle(center, r, outline);
    }
  }

  @override
  bool shouldRepaint(_MoonPainter old) => old.band != band;
}
```

```dart
// lib/ui/temple/temple_structure_painter.dart
import 'package:flutter/material.dart';

import '../theme.dart';

/// The hall and its per-level decorations (spec §2.4):
/// 1 bare stone · 2 candles + banners · 3 moon-glass window ·
/// 4 night garden · 5 the Old One's eye half-opens.
class TempleStructurePainter extends CustomPainter {
  final int templeLevel;
  const TempleStructurePainter({required this.templeLevel});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Hall: a rounded arch.
    final hall = Path()
      ..moveTo(w * 0.2, h)
      ..lineTo(w * 0.2, h * 0.35)
      ..quadraticBezierTo(w * 0.5, h * 0.05, w * 0.8, h * 0.35)
      ..lineTo(w * 0.8, h)
      ..close();
    canvas.drawPath(hall, Paint()..color = Palette.night300);
    canvas.drawPath(
        hall,
        Paint()
          ..color = Palette.lavenderDim
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3);

    // Altar slab (always present).
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromCenter(
                center: Offset(w * 0.5, h * 0.82),
                width: w * 0.2,
                height: h * 0.07),
            const Radius.circular(6)),
        Paint()..color = Palette.lavenderDim);

    // Obelisk (right) and shrine (left).
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromCenter(
                center: Offset(w * 0.88, h * 0.75),
                width: w * 0.07,
                height: h * 0.3),
            const Radius.circular(4)),
        Paint()..color = Palette.night300);
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromCenter(
                center: Offset(w * 0.12, h * 0.78),
                width: w * 0.12,
                height: h * 0.18),
            const Radius.circular(6)),
        Paint()..color = Palette.night300);

    if (templeLevel >= 2) {
      final flame = Paint()..color = Palette.candleGold;
      for (final x in [0.3, 0.7]) {
        canvas.drawRect(
            Rect.fromCenter(
                center: Offset(w * x, h * 0.78),
                width: w * 0.02,
                height: h * 0.06),
            Paint()..color = Palette.textPrimary);
        canvas.drawCircle(Offset(w * x, h * 0.73), w * 0.015, flame);
      }
      for (final x in [0.28, 0.72]) {
        final banner = Path()
          ..moveTo(w * (x - 0.03), h * 0.35)
          ..lineTo(w * (x + 0.03), h * 0.35)
          ..lineTo(w * x, h * 0.48)
          ..close();
        canvas.drawPath(banner, Paint()..color = Palette.lavenderDim);
      }
    }
    if (templeLevel >= 3) {
      canvas.drawCircle(Offset(w * 0.5, h * 0.3), w * 0.07,
          Paint()..color = Palette.lavender.withValues(alpha: 0.7));
      canvas.drawCircle(
          Offset(w * 0.5, h * 0.3),
          w * 0.07,
          Paint()
            ..color = Palette.candleGold
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2);
    }
    if (templeLevel >= 4) {
      final leaf = Paint()..color = Palette.mint;
      for (final x in [0.24, 0.32, 0.68, 0.76]) {
        canvas.drawOval(
            Rect.fromCenter(
                center: Offset(w * x, h * 0.95),
                width: w * 0.03,
                height: h * 0.05),
            leaf);
      }
    }
    if (templeLevel >= 5) {
      final eyeCenter = Offset(w * 0.5, h * 0.18);
      canvas.drawOval(
          Rect.fromCenter(
              center: eyeCenter, width: w * 0.16, height: h * 0.05),
          Paint()..color = Palette.night900);
      canvas.drawCircle(
          eyeCenter, w * 0.025, Paint()..color = Palette.candleGold);
    }
  }

  @override
  bool shouldRepaint(TempleStructurePainter old) =>
      old.templeLevel != templeLevel;
}
```

```dart
// lib/ui/temple/temple_scene.dart
import 'dart:async';

import 'package:flutter/material.dart';

import '../../domain/entities/colony_state.dart';
import '../../domain/entities/creature.dart';
import '../../domain/vitality_calculator.dart';
import '../theme.dart';
import 'creature_widget.dart';
import 'species_painters.dart';
import 'temple_structure_painter.dart';

/// Where creatures may stand, as alignments within the scene (12 = pop cap).
const creatureWaypoints = [
  Alignment(-0.7, 0.75),
  Alignment(-0.4, 0.85),
  Alignment(-0.15, 0.7),
  Alignment(0.15, 0.85),
  Alignment(0.45, 0.72),
  Alignment(0.7, 0.85),
  Alignment(-0.55, 0.6),
  Alignment(0.55, 0.6),
  Alignment(-0.25, 0.92),
  Alignment(0.3, 0.92),
  Alignment(0.0, 0.6),
  Alignment(-0.85, 0.9),
];

CreatureMood moodFor(VitalityBand band) => switch (band) {
      VitalityBand.thriving => CreatureMood.happy,
      VitalityBand.content => CreatureMood.normal,
      VitalityBand.ailing || VitalityBand.fading => CreatureMood.sick,
    };

class TempleScene extends StatelessWidget {
  final ColonyState state;
  final List<Creature> creatures;
  final bool animate;
  final VoidCallback onAltarTap;
  final VoidCallback onObeliskTap;
  final VoidCallback onShrineTap;

  const TempleScene({
    super.key,
    required this.state,
    required this.creatures,
    required this.onAltarTap,
    required this.onObeliskTap,
    required this.onShrineTap,
    this.animate = true,
  });

  @override
  Widget build(BuildContext context) {
    final present =
        creatures.where((c) => c.status == CreatureStatus.present).toList();
    final mood = moodFor(VitalityBand.of(state.vitality));
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Palette.night900, Palette.night500],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(
              painter:
                  TempleStructurePainter(templeLevel: state.templeLevel)),
          Align(
            alignment: const Alignment(0, 0.62),
            child: _hotspot('Altar — begin the Offering', onAltarTap,
                width: 120, height: 60),
          ),
          Align(
            alignment: const Alignment(0.78, 0.55),
            child: _hotspot('Obelisk — view your stats', onObeliskTap,
                width: 60, height: 140),
          ),
          Align(
            alignment: const Alignment(-0.78, 0.6),
            child: _hotspot('Shrine — open the library', onShrineTap,
                width: 70, height: 90),
          ),
          for (var i = 0; i < present.length; i++)
            _WanderingCreature(
              key: ValueKey(present[i].id),
              creature: present[i],
              mood: mood,
              slot: i,
              animate: animate,
            ),
        ],
      ),
    );
  }

  Widget _hotspot(String label, VoidCallback onTap,
          {required double width, required double height}) =>
      Semantics(
        label: label,
        button: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: SizedBox(width: width, height: height),
        ),
      );
}

/// Drifts between waypoints on a timer; deterministic (slot + tick), no RNG.
class _WanderingCreature extends StatefulWidget {
  final Creature creature;
  final CreatureMood mood;
  final int slot;
  final bool animate;

  const _WanderingCreature({
    super.key,
    required this.creature,
    required this.mood,
    required this.slot,
    required this.animate,
  });

  @override
  State<_WanderingCreature> createState() => _WanderingCreatureState();
}

class _WanderingCreatureState extends State<_WanderingCreature> {
  Timer? _timer;
  int _tick = 0;

  @override
  void initState() {
    super.initState();
    if (widget.animate) {
      _timer = Timer.periodic(Duration(seconds: 6 + widget.slot % 3),
          (_) => setState(() => _tick++));
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final waypoint = creatureWaypoints[
        (widget.slot * 5 + _tick) % creatureWaypoints.length];
    return AnimatedAlign(
      duration: const Duration(seconds: 3),
      curve: Curves.easeInOut,
      alignment: waypoint,
      child: CreatureWidget(
          creature: widget.creature,
          mood: widget.mood,
          animate: widget.animate),
    );
  }
}
```

Replace `lib/ui/temple/temple_screen.dart` entirely:

```dart
// lib/ui/temple/temple_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../application/providers.dart';
import '../../domain/entities/colony_state.dart';
import '../../domain/vitality_calculator.dart';
import '../common/motion.dart';
import '../sleep/pre_sleep_sheet.dart';
import '../theme.dart';
import 'moon_phase_icon.dart';
import 'slim_nav_bar.dart';
import 'temple_scene.dart';

class TempleScreen extends ConsumerWidget {
  const TempleScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state =
        ref.watch(colonyStateProvider).value ?? ColonyState.initial();
    final creatures = ref.watch(creaturesProvider).value ?? const [];
    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                TempleScene(
                  state: state,
                  creatures: creatures,
                  animate: uiAnimationsEnabled,
                  onAltarTap: () => showPreSleepSheet(context),
                  onObeliskTap: () => context.go('/stats'),
                  onShrineTap: () => context.go('/library'),
                ),
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        FutureBuilder<String>(
                          future: ref
                              .read(settingsRepositoryProvider)
                              .cultName(),
                          builder: (context, snapshot) => Text(
                              snapshot.data ?? '',
                              style: const TextStyle(
                                  fontSize: 18,
                                  color: Palette.textPrimary)),
                        ),
                        MoonPhaseIcon(
                            band: VitalityBand.of(state.vitality)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SlimNavBar(currentRoute: '/'),
        ],
      ),
    );
  }
}
```

- [ ] **Step 4: Run tests to verify they pass**

Run: `flutter test test/ui/temple_scene_test.dart test/ui/app_shell_test.dart`
Expected: `All tests passed!` (the app-shell test still passes — the slim nav and icons are unchanged).

- [ ] **Step 5: Commit**

```powershell
git add lib/ui/temple test/ui/temple_scene_test.dart
git commit -m "feat: add living temple scene (creatures, decorations, hotspots, moon icon)"
```

---

### Task 20: Orphaned-session recovery, "Log last night", and naps UI

**Files:**
- Create: `lib/ui/sleep/end_session_handler.dart` (shared end-of-night handling)
- Create: `lib/ui/sleep/manual_log_sheets.dart`
- Modify: `lib/domain/session_validation.dart` (add `orphanActionFor`)
- Modify: `lib/ui/sleep/sleeping_screen.dart` (use the shared handler)
- Modify: `lib/ui/sleep/sleep_tab_screen.dart` (add the two log buttons)
- Modify: `lib/ui/temple/temple_screen.dart` (orphan check on entry)
- Test: `test/domain/session_validation_test.dart` (extend)
- Test: `test/ui/manual_log_test.dart`

Spec §6: app killed mid-session → resume or close with a sensible end time; "Log last night" manual entry; naps logged from the Sleep tab. The end-of-night UI logic (false start / trim / summary) currently lives inline in the sleeping screen — this task extracts it into `handleEndResult` so the sleeping screen, orphan recovery, and manual log all share one implementation.

- [ ] **Step 1: Write the failing tests**

Append to `test/domain/session_validation_test.dart` (inside `main()`):

```dart
  group('orphanActionFor', () {
    test('within the 14h cap resumes the session', () {
      expect(
          orphanActionFor(
              startUtc: DateTime.utc(2026, 6, 10, 22),
              nowUtc: DateTime.utc(2026, 6, 11, 6)),
          OrphanAction.resume);
    });

    test('past the cap prompts for a trim', () {
      expect(
          orphanActionFor(
              startUtc: DateTime.utc(2026, 6, 10, 22),
              nowUtc: DateTime.utc(2026, 6, 11, 18)),
          OrphanAction.promptTrim);
    });
  });
```

```dart
// test/ui/manual_log_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slumber_cult/application/providers.dart';
import 'package:slumber_cult/data/repositories/colony_repository.dart';
import 'package:slumber_cult/data/repositories/session_repository.dart';
import 'package:slumber_cult/domain/entities/colony_state.dart';
import 'package:slumber_cult/domain/entities/creature.dart';
import 'package:slumber_cult/domain/entities/sleep_session.dart';
import 'package:slumber_cult/ui/common/motion.dart';
import 'package:slumber_cult/ui/router.dart';
import 'package:slumber_cult/ui/sleep/manual_log_sheets.dart';
import 'package:slumber_cult/ui/theme.dart';

import '../helpers/test_db.dart';

void main() {
  setUp(() => uiAnimationsEnabled = false);

  test('resolveManualNightTimes anchors wake today, bed yesterday', () {
    final today = DateTime(2026, 6, 11, 9, 30);
    final times = resolveManualNightTimes(
        bed: const TimeOfDay(hour: 23, minute: 0),
        wake: const TimeOfDay(hour: 7, minute: 0),
        today: today);
    expect(times.wake, DateTime(2026, 6, 11, 7, 0));
    expect(times.bed, DateTime(2026, 6, 10, 23, 0));
  });

  test('resolveManualNightTimes keeps a post-midnight bed on the same day',
      () {
    final times = resolveManualNightTimes(
        bed: const TimeOfDay(hour: 1, minute: 0),
        wake: const TimeOfDay(hour: 8, minute: 0),
        today: DateTime(2026, 6, 11, 9, 0));
    expect(times.bed, DateTime(2026, 6, 11, 1, 0));
  });

  testWidgets('logging last night scores it and shows the Rite of Dawn',
      (tester) async {
    final db = openTestDb();
    addTearDown(db.close);
    await ColonyRepository(db).saveState(ColonyState.initial());
    await ColonyRepository(db)
        .addCreature(Species.orbling, DateTime.utc(2026, 6, 1));
    await tester.pumpWidget(ProviderScope(
      overrides: [databaseProvider.overrideWithValue(db)],
      child: MaterialApp.router(
          theme: buildTheme(),
          routerConfig: buildRouter(onboarded: true)..go('/sleep')),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Log last night'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Offer it up')); // defaults 23:00 -> 07:00
    await tester.pumpAndSettle();

    expect(find.text('Rite of Dawn'), findsOneWidget);
    final saved = await SessionRepository(db).allCompleted();
    expect(saved.single.score, isNotNull);
  });

  testWidgets('logging a nap stores an unscored nap', (tester) async {
    final db = openTestDb();
    addTearDown(db.close);
    await tester.pumpWidget(ProviderScope(
      overrides: [databaseProvider.overrideWithValue(db)],
      child: MaterialApp.router(
          theme: buildTheme(),
          routerConfig: buildRouter(onboarded: true)..go('/sleep')),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Log a nap'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Log the nap')); // defaults 14:00 -> 15:00
    await tester.pumpAndSettle();

    final saved = await SessionRepository(db).allCompleted();
    expect(saved.single.type, SessionType.nap);
    expect(saved.single.score, isNull);
  });
}
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `flutter test test/domain/session_validation_test.dart test/ui/manual_log_test.dart`
Expected: FAIL — `orphanActionFor`, `resolveManualNightTimes`, and the sheets don't exist.

- [ ] **Step 3: Implement**

Append to `lib/domain/session_validation.dart`:

```dart
enum OrphanAction { resume, promptTrim }

/// App relaunched with an open session (spec §6): resume if within the cap,
/// otherwise go straight to the trim conversation.
OrphanAction orphanActionFor({
  required DateTime startUtc,
  required DateTime nowUtc,
}) =>
    nowUtc.difference(startUtc).inMinutes > sessionCapMinutes
        ? OrphanAction.promptTrim
        : OrphanAction.resume;
```

```dart
// lib/ui/sleep/end_session_handler.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../application/session_service.dart';
import '../common/time_format.dart';

/// Shared terminal handling for ending a night: false-start notice,
/// trim confirmation, or navigation to the Rite of Dawn. Used by the
/// sleeping screen, orphan recovery, and "Log last night".
Future<void> handleEndResult(
  BuildContext context,
  WidgetRef ref,
  EndSessionResult result,
) async {
  switch (result) {
    case EndDiscardedFalseStart():
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('A false start'),
          content: const Text(
              'That rest was too brief to count. The Old One drowses on — '
              'settle back in whenever you are ready.'),
          actions: [
            TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('OK')),
          ],
        ),
      );
      if (context.mounted) context.go('/');
    case EndNeedsTrim(:final suggestedEndUtc):
      final endUtc = await _pickTrimmedEnd(context, suggestedEndUtc);
      if (endUtc == null || !context.mounted) return;
      final retried = await ref
          .read(sessionServiceProvider)
          .endNight(endUtcOverride: endUtc);
      if (context.mounted) await handleEndResult(context, ref, retried);
    case EndCompleted(:final result):
      context.go('/summary', extra: result);
  }
}

Future<DateTime?> _pickTrimmedEnd(
    BuildContext context, DateTime suggestedEndUtc) async {
  final suggestedLocal = suggestedEndUtc.toLocal();
  final choice = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('A long slumber'),
      content: Text(
          'This offering ran past 14 hours. When did you really wake? '
          'Suggested: ${hhmm(suggestedLocal)}.'),
      actions: [
        TextButton(
            onPressed: () => Navigator.of(ctx).pop('pick'),
            child: const Text('Pick a time')),
        FilledButton(
            onPressed: () => Navigator.of(ctx).pop('suggested'),
            child: const Text('Use suggested')),
      ],
    ),
  );
  if (choice == null || !context.mounted) return null;
  if (choice == 'suggested') return suggestedEndUtc;
  final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(suggestedLocal));
  if (picked == null) return null;
  return DateTime(suggestedLocal.year, suggestedLocal.month,
          suggestedLocal.day, picked.hour, picked.minute)
      .toUtc();
}
```

In `lib/ui/sleep/sleeping_screen.dart`: delete `_resolveTrim` and the `switch` inside `_wake`, add `import 'end_session_handler.dart';`, and replace `_wake` with:

```dart
  Future<void> _wake() async {
    await ref.read(audioControllerProvider.notifier).stop();
    final result = await ref.read(sessionServiceProvider).endNight();
    if (!mounted) return;
    await handleEndResult(context, ref, result);
  }
```

```dart
// lib/ui/sleep/manual_log_sheets.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../application/session_service.dart';
import '../theme.dart';
import 'end_session_handler.dart';

/// Wake anchors to [today]; bed lands yesterday whenever bed >= wake.
({DateTime bed, DateTime wake}) resolveManualNightTimes({
  required TimeOfDay bed,
  required TimeOfDay wake,
  required DateTime today,
}) {
  final wakeDt =
      DateTime(today.year, today.month, today.day, wake.hour, wake.minute);
  var bedDt =
      DateTime(today.year, today.month, today.day, bed.hour, bed.minute);
  if (!bedDt.isBefore(wakeDt)) {
    bedDt = bedDt.subtract(const Duration(days: 1));
  }
  return (bed: bedDt, wake: wakeDt);
}

Future<void> showLogLastNightSheet(
    BuildContext context, WidgetRef ref) async {
  final result = await showModalBottomSheet<EndSessionResult>(
    context: context,
    backgroundColor: Palette.night700,
    builder: (_) => const LogLastNightSheet(),
  );
  if (result != null && context.mounted) {
    await handleEndResult(context, ref, result);
  }
}

Future<bool?> showLogNapSheet(BuildContext context) =>
    showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Palette.night700,
      builder: (_) => const LogNapSheet(),
    );

class LogLastNightSheet extends ConsumerStatefulWidget {
  const LogLastNightSheet({super.key});

  @override
  ConsumerState<LogLastNightSheet> createState() =>
      _LogLastNightSheetState();
}

class _LogLastNightSheetState extends ConsumerState<LogLastNightSheet> {
  TimeOfDay _bed = const TimeOfDay(hour: 23, minute: 0);
  TimeOfDay _wake = const TimeOfDay(hour: 7, minute: 0);

  Future<void> _save() async {
    final times = resolveManualNightTimes(
        bed: _bed, wake: _wake, today: DateTime.now());
    final result = await ref
        .read(sessionServiceProvider)
        .logLastNight(bedLocal: times.bed, wakeLocal: times.wake);
    if (mounted) Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Log last night',
              style: TextStyle(fontSize: 20, color: Palette.candleGold)),
          const SizedBox(height: 12),
          TimePickRow(
              label: 'Bed time',
              value: _bed,
              onPicked: (t) => setState(() => _bed = t)),
          TimePickRow(
              label: 'Wake time',
              value: _wake,
              onPicked: (t) => setState(() => _wake = t)),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
                onPressed: _save, child: const Text('Offer it up')),
          ),
        ],
      ),
    );
  }
}

class LogNapSheet extends ConsumerStatefulWidget {
  const LogNapSheet({super.key});

  @override
  ConsumerState<LogNapSheet> createState() => _LogNapSheetState();
}

class _LogNapSheetState extends ConsumerState<LogNapSheet> {
  TimeOfDay _start = const TimeOfDay(hour: 14, minute: 0);
  TimeOfDay _end = const TimeOfDay(hour: 15, minute: 0);

  Future<void> _save() async {
    final now = DateTime.now();
    final start = DateTime(
        now.year, now.month, now.day, _start.hour, _start.minute);
    final end =
        DateTime(now.year, now.month, now.day, _end.hour, _end.minute);
    if (!start.isBefore(end)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('The nap must end after it begins.')));
      return;
    }
    await ref
        .read(sessionServiceProvider)
        .logNap(startLocal: start, endLocal: end);
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Log a nap',
              style: TextStyle(fontSize: 20, color: Palette.candleGold)),
          const Text('Naps are logged for your records — never scored.',
              style: TextStyle(color: Palette.textSecondary)),
          const SizedBox(height: 12),
          TimePickRow(
              label: 'Start',
              value: _start,
              onPicked: (t) => setState(() => _start = t)),
          TimePickRow(
              label: 'End',
              value: _end,
              onPicked: (t) => setState(() => _end = t)),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
                onPressed: _save, child: const Text('Log the nap')),
          ),
        ],
      ),
    );
  }
}

class TimePickRow extends StatelessWidget {
  final String label;
  final TimeOfDay value;
  final ValueChanged<TimeOfDay> onPicked;

  const TimePickRow({
    super.key,
    required this.label,
    required this.value,
    required this.onPicked,
  });

  @override
  Widget build(BuildContext context) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Palette.textPrimary)),
          TextButton(
            onPressed: () async {
              final picked = await showTimePicker(
                  context: context, initialTime: value);
              if (picked != null) onPicked(picked);
            },
            child: Text(value.format(context)),
          ),
        ],
      );
}
```

In `lib/ui/sleep/sleep_tab_screen.dart`: add `import 'manual_log_sheets.dart';` and, replacing the Task-15 comment line at the end of the `ListView` children:

```dart
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: () => showLogLastNightSheet(context, ref),
                    child: const Text('Log last night'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    onPressed: () async {
                      final logged = await showLogNapSheet(context);
                      if (logged == true && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content:
                                    Text('Nap logged. Soft dreams.')));
                      }
                    },
                    child: const Text('Log a nap'),
                  ),
```

Replace `lib/ui/temple/temple_screen.dart` entirely (same UI, now a `ConsumerStatefulWidget` with the orphan check):

```dart
// lib/ui/temple/temple_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../application/providers.dart';
import '../../application/session_service.dart';
import '../../domain/entities/colony_state.dart';
import '../../domain/session_validation.dart';
import '../../domain/vitality_calculator.dart';
import '../common/motion.dart';
import '../sleep/end_session_handler.dart';
import '../sleep/pre_sleep_sheet.dart';
import '../theme.dart';
import 'moon_phase_icon.dart';
import 'slim_nav_bar.dart';
import 'temple_scene.dart';

class TempleScreen extends ConsumerStatefulWidget {
  const TempleScreen({super.key});

  @override
  ConsumerState<TempleScreen> createState() => _TempleScreenState();
}

class _TempleScreenState extends ConsumerState<TempleScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkOrphan());
  }

  Future<void> _checkOrphan() async {
    final service = ref.read(sessionServiceProvider);
    final open = await service.openSession();
    if (open == null || !mounted) return;
    final action = orphanActionFor(
        startUtc: open.startUtc, nowUtc: DateTime.now().toUtc());
    if (action == OrphanAction.resume) {
      final resume = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('An Offering is still in progress'),
          content: const Text(
              'You left a sleep session running. Return to slumber, '
              'or end it now?'),
          actions: [
            TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text('End it now')),
            FilledButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                child: const Text('Return to slumber')),
          ],
        ),
      );
      if (!mounted) return;
      if (resume == true) {
        context.go('/sleeping');
      } else if (resume == false) {
        final EndSessionResult result = await service.endNight();
        if (mounted) await handleEndResult(context, ref, result);
      }
    } else {
      // Ran past the 14h cap: go straight to the trim conversation.
      final EndSessionResult result = await service.endNight();
      if (mounted) await handleEndResult(context, ref, result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state =
        ref.watch(colonyStateProvider).value ?? ColonyState.initial();
    final creatures = ref.watch(creaturesProvider).value ?? const [];
    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                TempleScene(
                  state: state,
                  creatures: creatures,
                  animate: uiAnimationsEnabled,
                  onAltarTap: () => showPreSleepSheet(context),
                  onObeliskTap: () => context.go('/stats'),
                  onShrineTap: () => context.go('/library'),
                ),
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        FutureBuilder<String>(
                          future: ref
                              .read(settingsRepositoryProvider)
                              .cultName(),
                          builder: (context, snapshot) => Text(
                              snapshot.data ?? '',
                              style: const TextStyle(
                                  fontSize: 18,
                                  color: Palette.textPrimary)),
                        ),
                        MoonPhaseIcon(
                            band: VitalityBand.of(state.vitality)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SlimNavBar(currentRoute: '/'),
        ],
      ),
    );
  }
}
```

- [ ] **Step 4: Run the full test suite**

Run: `flutter test`
Expected: `All tests passed!` (existing session-flow tests still pass — the false-start dialog text is unchanged inside the shared handler).

- [ ] **Step 5: Commit**

```powershell
git add lib/domain/session_validation.dart lib/ui/sleep lib/ui/temple/temple_screen.dart test/domain/session_validation_test.dart test/ui/manual_log_test.dart
git commit -m "feat: add orphan recovery, manual night log, and nap logging"
```

---

### Task 21: Settings screen and Library placeholder

**Files:**
- Create: `lib/ui/settings/settings_screen.dart`
- Create: `lib/ui/library/library_screen.dart`
- Modify: `lib/ui/router.dart` (replace the last two stubs; delete `_StubScreen`)
- Test: `test/ui/settings_screen_test.dart`

Settings: sleep goal, typical bedtime, cult name, alarm defaults (time, weekday repeat, sound, snooze) — plain language per the copy-tone decision. Library: a cozy Phase-1 placeholder (the Codex ships in Phase 2).

- [ ] **Step 1: Write the failing widget tests**

```dart
// test/ui/settings_screen_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slumber_cult/application/providers.dart';
import 'package:slumber_cult/data/repositories/settings_repository.dart';
import 'package:slumber_cult/ui/common/motion.dart';
import 'package:slumber_cult/ui/router.dart';
import 'package:slumber_cult/ui/theme.dart';

import '../helpers/test_db.dart';

void main() {
  setUp(() => uiAnimationsEnabled = false);

  testWidgets('shows current settings and edits the cult name',
      (tester) async {
    final db = openTestDb();
    addTearDown(db.close);
    await tester.pumpWidget(ProviderScope(
      overrides: [databaseProvider.overrideWithValue(db)],
      child: MaterialApp.router(
          theme: buildTheme(),
          routerConfig: buildRouter(onboarded: true)..go('/settings')),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Sleep goal'), findsOneWidget);
    expect(find.text('8h 00m'), findsOneWidget); // default goal

    await tester.tap(find.text('Cult name'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Moon Club');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(await SettingsRepository(db).cultName(), 'Moon Club');
    expect(find.text('Moon Club'), findsOneWidget);
  });

  testWidgets('library shows the Codex placeholder', (tester) async {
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
    expect(find.textContaining('Phase 2'), findsOneWidget);
  });
}
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `flutter test test/ui/settings_screen_test.dart`
Expected: FAIL — the screens are still stubs (no 'Sleep goal' text).

- [ ] **Step 3: Implement both screens and finish the router**

```dart
// lib/ui/library/library_screen.dart
import 'package:flutter/material.dart';

import '../temple/slim_nav_bar.dart';
import '../theme.dart';

class LibraryScreen extends StatelessWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          const Expanded(
            child: SafeArea(
              child: Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.menu_book,
                          size: 56, color: Palette.lavenderDim),
                      SizedBox(height: 16),
                      Text('The Codex',
                          style: TextStyle(
                              fontSize: 24, color: Palette.candleGold)),
                      SizedBox(height: 8),
                      Text(
                        'The shrine keeps its silence — for now.\n'
                        'The writings arrive with Phase 2.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Palette.textSecondary),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SlimNavBar(currentRoute: '/library'),
        ],
      ),
    );
  }
}
```

```dart
// lib/ui/settings/settings_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../application/providers.dart';
import '../../data/repositories/settings_repository.dart';
import '../common/time_format.dart';
import '../temple/slim_nav_bar.dart';
import '../theme.dart';

const alarmSoundNames = {
  'assets/audio/alarm/soft_bells.wav': 'Soft Bells',
  'assets/audio/alarm/low_chant.wav': 'Low Chant',
  'assets/audio/alarm/chimes.wav': 'Chimes',
};

const _weekdayLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  int? _goalMinutes;
  int? _bedtimeMinute;
  String? _cultName;
  AlarmConfig? _alarm;

  SettingsRepository get _repo => ref.read(settingsRepositoryProvider);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final goal = await _repo.goalMinutes();
    final bedtime = await _repo.typicalBedtimeMinute();
    final name = await _repo.cultName();
    final alarm = await _repo.alarmConfig();
    if (!mounted) return;
    setState(() {
      _goalMinutes = goal;
      _bedtimeMinute = bedtime;
      _cultName = name;
      _alarm = alarm;
    });
  }

  Future<void> _saveAlarm(AlarmConfig config) async {
    await _repo.setAlarmConfig(config);
    setState(() => _alarm = config);
  }

  @override
  Widget build(BuildContext context) {
    final alarm = _alarm;
    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: SafeArea(
              child: _goalMinutes == null || alarm == null
                  ? const Center(child: CircularProgressIndicator())
                  : ListView(
                      padding: const EdgeInsets.all(12),
                      children: [
                        const Padding(
                          padding: EdgeInsets.all(8),
                          child: Text('Settings',
                              style: TextStyle(
                                  fontSize: 28,
                                  color: Palette.textPrimary)),
                        ),
                        ListTile(
                          title: const Text('Sleep goal'),
                          subtitle: Text(durationLabel(_goalMinutes!)),
                          onTap: _editGoal,
                        ),
                        ListTile(
                          title: const Text('Typical bedtime'),
                          subtitle:
                              Text(minuteOfDayLabel(_bedtimeMinute!)),
                          onTap: _editBedtime,
                        ),
                        ListTile(
                          title: const Text('Cult name'),
                          subtitle: Text(_cultName!),
                          onTap: _editCultName,
                        ),
                        const Divider(),
                        const Padding(
                          padding: EdgeInsets.all(8),
                          child: Text('Rite of Awakening (alarm)',
                              style:
                                  TextStyle(color: Palette.lavender)),
                        ),
                        SwitchListTile(
                          title: const Text('Enabled'),
                          value: alarm.enabled,
                          onChanged: (v) =>
                              _saveAlarm(alarm.copyWith(enabled: v)),
                        ),
                        ListTile(
                          title: const Text('Wake time'),
                          subtitle: Text(minuteOfDayLabel(
                              alarm.hour * 60 + alarm.minute)),
                          onTap: () async {
                            final picked = await showTimePicker(
                                context: context,
                                initialTime: TimeOfDay(
                                    hour: alarm.hour,
                                    minute: alarm.minute));
                            if (picked != null) {
                              await _saveAlarm(alarm.copyWith(
                                  hour: picked.hour,
                                  minute: picked.minute));
                            }
                          },
                        ),
                        Padding(
                          padding:
                              const EdgeInsets.symmetric(horizontal: 16),
                          child: Wrap(
                            spacing: 6,
                            children: [
                              for (var d = 1; d <= 7; d++)
                                FilterChip(
                                  label: Text(_weekdayLabels[d - 1]),
                                  selected: alarm.weekdays.contains(d),
                                  onSelected: (on) {
                                    final days = {...alarm.weekdays};
                                    on ? days.add(d) : days.remove(d);
                                    _saveAlarm(
                                        alarm.copyWith(weekdays: days));
                                  },
                                ),
                            ],
                          ),
                        ),
                        ListTile(
                          title: const Text('Alarm sound'),
                          trailing: DropdownButton<String>(
                            value: alarm.soundAsset,
                            items: [
                              for (final entry in alarmSoundNames.entries)
                                DropdownMenuItem(
                                    value: entry.key,
                                    child: Text(entry.value)),
                            ],
                            onChanged: (asset) {
                              if (asset != null) {
                                _saveAlarm(
                                    alarm.copyWith(soundAsset: asset));
                              }
                            },
                          ),
                        ),
                        ListTile(
                          title: const Text('Snooze'),
                          subtitle: Text('${alarm.snoozeMinutes} minutes'),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.remove),
                                onPressed: alarm.snoozeMinutes > 5
                                    ? () => _saveAlarm(alarm.copyWith(
                                        snoozeMinutes:
                                            alarm.snoozeMinutes - 1))
                                    : null,
                              ),
                              IconButton(
                                icon: const Icon(Icons.add),
                                onPressed: alarm.snoozeMinutes < 30
                                    ? () => _saveAlarm(alarm.copyWith(
                                        snoozeMinutes:
                                            alarm.snoozeMinutes + 1))
                                    : null,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
            ),
          ),
          const SlimNavBar(currentRoute: '/settings'),
        ],
      ),
    );
  }

  Future<void> _editGoal() async {
    var hours = _goalMinutes! / 60;
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Sleep goal'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('${hours.toStringAsFixed(1)} hours'),
              Slider(
                value: hours,
                min: 4,
                max: 12,
                divisions: 16,
                onChanged: (v) => setDialogState(() => hours = v),
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text('Cancel')),
            FilledButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                child: const Text('Save')),
          ],
        ),
      ),
    );
    if (saved == true) {
      final minutes = (hours * 60).round();
      await _repo.setGoalMinutes(minutes);
      setState(() => _goalMinutes = minutes);
    }
  }

  Future<void> _editBedtime() async {
    final picked = await showTimePicker(
        context: context,
        initialTime: TimeOfDay(
            hour: _bedtimeMinute! ~/ 60, minute: _bedtimeMinute! % 60));
    if (picked != null) {
      final minute = picked.hour * 60 + picked.minute;
      await _repo.setTypicalBedtimeMinute(minute);
      setState(() => _bedtimeMinute = minute);
    }
  }

  Future<void> _editCultName() async {
    final controller = TextEditingController(text: _cultName);
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cult name'),
        content: TextField(controller: controller, autofocus: true),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Save')),
        ],
      ),
    );
    if (saved == true && controller.text.trim().isNotEmpty) {
      await _repo.setCultName(controller.text.trim());
      setState(() => _cultName = controller.text.trim());
    }
  }
}
```

In `lib/ui/router.dart`: add imports

```dart
import 'library/library_screen.dart';
import 'settings/settings_screen.dart';
```

replace the last two stub routes:

```dart
        GoRoute(
            path: '/library', builder: (_, __) => const LibraryScreen()),
        GoRoute(
            path: '/settings', builder: (_, __) => const SettingsScreen()),
```

then delete the `_StubScreen` class and its now-unused imports (`package:flutter/material.dart`, `slim_nav_bar.dart`, `theme.dart`) from `router.dart`.

- [ ] **Step 4: Run the full test suite and analyzer**

Run: `flutter test`
Expected: `All tests passed!`
Run: `flutter analyze`
Expected: `No issues found!`

- [ ] **Step 5: Commit**

```powershell
git add lib/ui/settings lib/ui/library lib/ui/router.dart test/ui/settings_screen_test.dart
git commit -m "feat: add settings screen and Codex placeholder library"
```

---

### Task 22: Golden tests for the temple scene

**Files:**
- Test: `test/ui/temple_golden_test.dart`
- Generated: `test/ui/goldens/*.png` (20 images, committed)

Spec §7: temple scene per level × vitality state — regression safety plus portfolio screenshots. `animate: false` keeps frames deterministic; the scene contains no text, so the test-environment font substitution doesn't matter.

- [ ] **Step 1: Write the golden test matrix**

```dart
// test/ui/temple_golden_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slumber_cult/domain/entities/colony_state.dart';
import 'package:slumber_cult/domain/entities/creature.dart';
import 'package:slumber_cult/ui/temple/temple_scene.dart';
import 'package:slumber_cult/ui/theme.dart';

const bandVitality = {
  'thriving': 90.0,
  'content': 65.0,
  'ailing': 40.0,
  'fading': 20.0,
};

void main() {
  for (final level in [1, 2, 3, 4, 5]) {
    for (final entry in bandVitality.entries) {
      testWidgets('temple level $level, ${entry.key}', (tester) async {
        await tester.binding.setSurfaceSize(const Size(400, 700));
        await tester.pumpWidget(MaterialApp(
          theme: buildTheme(),
          home: Scaffold(
            body: TempleScene(
              state: ColonyState.initial()
                  .copyWith(templeLevel: level, vitality: entry.value),
              creatures: [
                for (var i = 0; i < 4; i++)
                  Creature(
                      id: i + 1,
                      species: Species.values[i % Species.values.length],
                      arrivedAtUtc: DateTime.utc(2026, 6, 1 + i)),
              ],
              animate: false,
              onAltarTap: () {},
              onObeliskTap: () {},
              onShrineTap: () {},
            ),
          ),
        ));
        await expectLater(
            find.byType(TempleScene),
            matchesGoldenFile('goldens/temple_l${level}_${entry.key}.png'));
      });
    }
  }
}
```

- [ ] **Step 2: Generate the goldens**

Run:
```powershell
flutter test test/ui/temple_golden_test.dart --update-goldens
```
Expected: `All tests passed!` and 20 PNGs under `test/ui/goldens/`.

- [ ] **Step 3: Eyeball the images**

Open `test/ui/goldens/` and verify by eye: level 1 is bare; candles appear at 2; the window at 3; garden at 4; the eye at 5; creatures glow at `thriving` and droop with bandages at `ailing`/`fading`. If anything looks broken, fix the painter and regenerate.

- [ ] **Step 4: Run without the flag to verify they match**

Run: `flutter test test/ui/temple_golden_test.dart`
Expected: `All tests passed!`

- [ ] **Step 5: Commit**

```powershell
git add test/ui/temple_golden_test.dart test/ui/goldens
git commit -m "test: add temple scene golden matrix (5 levels x 4 vitality bands)"
```

---

### Task 23: Manual alarm checklist, README, and final verification

**Files:**
- Create: `docs/manual-testing/alarm-checklist.md`
- Modify: `README.md` (replace the `flutter create` boilerplate)

- [ ] **Step 1: Write the manual device checklist**

```markdown
# Alarm reliability — manual device checklist

The Rite of Awakening must fire under conditions CI cannot simulate
(spec §7). Run on a physical device before calling Phase 1 done.
Repeat on Android and iOS.

Setup: onboard, open the pre-sleep sheet, set the alarm 2–3 minutes
ahead, begin the Offering.

- [ ] App in foreground (sleeping screen): alarm rings, wake UI appears.
- [ ] App backgrounded: alarm rings with a notification; tapping it opens
      the wake screen.
- [ ] App killed (swiped away): alarm still rings (native scheduling).
- [ ] Phone rebooted between scheduling and fire time: alarm still rings.
- [ ] Do Not Disturb on: alarm still audible (or document the OS
      limitation in the README).
- [ ] Snooze: sound stops, re-rings after the configured minutes.
- [ ] Dismissing from the wake screen ends the session and shows the
      Rite of Dawn.
- [ ] Notification permission denied: pre-sleep sheet shows the
      degradation snackbar and its Settings link works.
- [ ] Exact-alarm permission denied (Android 12+): same degradation path.
- [ ] Ambient sound + alarm together: the sound fades on its timer; the
      alarm still fires.
- [ ] Battery saver / Doze: alarm fires within an acceptable window.

One-time hand checks:
- [ ] All 6 ambient loops play, loop, and respect the volume slider.
- [ ] The sleeping screen is genuinely dim in a dark room (OLED check).
- [ ] Orphan recovery: begin a session, kill the app, relaunch — the
      recovery dialog appears and both paths work.
```

- [ ] **Step 2: Replace the README boilerplate**

```markdown
# Slumber Cult

A cozy-dark "sleepmaxxing" app where good sleep is worship. Each night's
rest is an offering to a slumbering cosmic entity: better sleep grows your
temple and your congregation of adorable void-creatures (Somnlings);
poor sleep makes them droop and wander — but they always come back.

Built with Flutter. 100% code-drawn vector art, local-first, no accounts.

## Run

    flutter pub get
    flutter run

## Develop

- Regenerate Drift code: `dart run build_runner build --delete-conflicting-outputs`
- Regenerate audio assets: `dart run tool/generate_audio.dart`
- Tests: `flutter test` (on Windows, drop a `sqlite3.dll` from sqlite.org
  in the repo root first)
- Golden refresh: `flutter test test/ui/temple_golden_test.dart --update-goldens`

## Design docs

- Spec: `docs/superpowers/specs/2026-06-11-slumber-cult-design.md`
- Phase 1 plan: `docs/superpowers/plans/2026-06-11-slumber-cult-phase-1.md`
- Alarm manual checklist: `docs/manual-testing/alarm-checklist.md`
```

- [ ] **Step 3: Full verification pass**

Run:
```powershell
flutter analyze
flutter test
```
Expected: `No issues found!` and `All tests passed!`

Optionally verify a device build compiles:
```powershell
flutter build apk --debug
```
Expected: `√ Built build\app\outputs\flutter-apk\app-debug.apk`

- [ ] **Step 4: Commit**

```powershell
git add docs/manual-testing/alarm-checklist.md README.md
git commit -m "docs: add alarm manual checklist and project README"
```

- [ ] **Step 5: Run the manual checklist on a real device**

This step cannot be automated. Schedule a device session, walk
`docs/manual-testing/alarm-checklist.md` top to bottom, and check the boxes
in that file as you go. Alarm reliability is non-negotiable (spec §3.5).

---

## Done criteria

Phase 1 is complete when:

1. Every task above is checked off, with a commit per task.
2. `flutter test` is green (unit, widget, and golden suites) and
   `flutter analyze` reports no issues.
3. The demo loop works end to end on a device: onboard → temple with first
   Somnling → begin the Offering (sound + alarm) → wake → Rite of Dawn →
   colony reacts → Obelisk charts fill in.
4. The manual alarm checklist has been run on at least one physical device.

Phase 2 (Night Whispers recording, Debt to the Void, The Rhythm of the
Deep, The Codex) gets its own plan once Phase 1 ships.
