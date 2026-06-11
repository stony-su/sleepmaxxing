# Slumber Cult — Design Spec

**Date:** 2026-06-11
**Status:** Approved by user (brainstorming session)
**Working title:** *Slumber Cult* (placeholder; alternates considered: Somnia, The Drowsing, Cult of the Deep Sleep)

## 1. Concept

A cozy-dark sleep ("sleepmaxxing") mobile app where good sleep is worship. Each night's
rest is an offering to a slumbering cosmic entity. Better sleep makes your temple flourish
and grows your congregation of adorable void-creatures (**Somnlings**); poor sleep makes
them droop and, eventually, wander away — but they always come back. Aesthetic reference
points: *Cult of the Lamb* (theme) and *Cats & Soup* (cozy idle warmth).

### Key decisions (from brainstorming)

| Decision | Choice |
|---|---|
| Goal | Portfolio piece — prioritize visual polish and a strong demo path |
| Stack | Flutter 3.x / Dart 3, cross-platform (iOS + Android) |
| Sleep tracking | Session-based: user starts/ends a session; alarm ends it |
| Scope | Phased; Phase 1 = core demo loop, Phase 2 = remaining features |
| Night judgment | Blended 0–100 sleep score (duration + consistency + disturbances) |
| Circadian feature | Rhythm-consistency timeline view (no energy-curve prediction) |
| Copy tone | Flavor + clarity mix: in-universe names for major things, plain language for data/settings |
| Home navigation | Living temple with tappable objects **plus** slim translucent nav bar |
| Palette | "Midnight Pastel": deep indigo nights, soft lavender, warm candle-gold, mint accents |
| Art | 100% code-drawn vector art (CustomPaint/widgets), flat rounded style, simple animations |
| Architecture | Pure Flutter, local-first; no backend, no accounts |

### Design principles

- **Cozy, not cruel.** Creatures never die; setbacks are always recoverable. The app should
  make the user *want* to sleep, never anxious about it. No streak-shaming, no dark patterns,
  no monetization mechanics.
- **Flavor where it delights, clarity where it matters.** Rituals and creatures get lore;
  numbers, charts, and settings stay plain.
- **The score must be honest.** Mechanics that could be gamed (naps, fake sessions) don't
  feed the score.

## 2. Game Layer: Score, Vitality, Colony, Temple

### 2.1 Nightly sleep score (0–100)

Computed when the night session ends:

- **Duration — 60 points.** `min(actualSleep / goal, 1.0) * 60`. Full credit at or above
  goal (default 8h, user-set in onboarding). No penalty for oversleeping (but see 14h cap, §6).
- **Consistency — 40 points.** Deviation of bedtime from the rolling average bedtime of the
  last 7 scored nights. Within ±45 min → full 40; credit degrades linearly to 0 at ±3h.
- **Disturbance penalty (Phase 2) — up to −10.** Applied per detected snore/talk event,
  capped at −10 total. Score floors at 0.
- **Cold start:** for the first 3 scored nights (no rolling average yet), score is
  duration-only scaled to 100. UI copy: the Old One is "still learning your rhythm."

### 2.2 Colony Vitality (0–100)

Exponential moving average of nightly scores: `V' = 0.7·V + 0.3·S`. New users start at 70
(Content). One bad night dents vitality; only a pattern of bad nights sinks it.

| Vitality | State | Temple presentation |
|---|---|---|
| 80–100 | Thriving | Creatures glow, dance; new arrivals possible |
| 50–79 | Content | Normal cozy idling |
| 30–49 | Ailing | Creatures droop, look sleepy, tiny bandages |
| 0–29 | Fading | After 2 consecutive nights below 30, one creature wanders into the void |

### 2.3 Population rules

- Start with 1 Somnling (granted in onboarding). Population cap: **12**.
- Nights scoring ≥ 80 earn 1 **blessing**. A new Somnling arrives when accumulated
  blessings reach the next arrival cost; the cost is **spent** on arrival and the next cost
  is one higher (2, 3, 4, 5, … blessings), so early growth is fast.
- Departure: vitality < 30 for 2+ consecutive nights → one creature departs (status
  `wandered`, never deleted). Recovery: each night with score ≥ 70 while any creature is
  `wandered` brings one back — returns are cheaper than new arrivals, so lapses heal fast.
- Creature species are unlocked by temple level; arrivals draw from unlocked species.

### 2.4 Temple progression

Every completed night session earns **devotion XP**, scaled by score. Five temple levels,
purely cosmetic plus species unlocks (no gameplay gating):

1. Bare stone hall
2. Candles + banners
3. Moon-glass window
4. Night garden
5. The Old One's eye half-opens above the altar

## 3. Phase 1 Features (core demo loop)

### 3.1 Home — The Temple

Full-screen temple scene; objects are tappable: **altar** → start sleep session,
**obelisk** → stats, **shrine** → article library. Slim translucent bottom nav duplicates
access: Sleep · Stats · Library · Settings. Creatures wander between waypoints, blink, bob,
and react to taps (wiggle + occasional flavor line). A moon-phase icon in a corner shows
vitality at a glance; temple decorations reflect the current level.

### 3.2 Onboarding

Three steps, < 1 minute, all skippable with defaults: sleep goal (hours), typical bedtime,
optional cult name. Ends with the first Somnling arriving.

### 3.3 Sleep session — "The Offering"

1. Pre-sleep sheet: confirm/adjust alarm, pick one ambient sound or none, fade-out timer
   (15/30/60 min or all night).
2. Sleeping screen: dim, OLED-friendly — current time, alarm time, slow-breathing void
   animation. Minimal light emission.
3. Ends when the alarm fires or user taps "I have awakened."
4. Morning summary — "Rite of Dawn": duration, score with breakdown, vitality change,
   creature reactions (arrivals/returns announced here), one-line sleep tip.

### 3.4 Ambient sounds

6–8 bundled royalty-free loops: rain, ocean, white noise, fire crackle, wind, "void
whispers" (deep hum). One sound at a time + volume + fade timer. Also playable outside
sessions from the Sleep tab. (Layer mixing is a possible later enhancement, not in scope.)

### 3.5 Alarm — "Rite of Awakening"

Time picker, per-weekday repeat, bundled gentle alarm sounds (soft bells, low chant,
chimes), configurable snooze. **Natively scheduled** (via the `alarm` package) so it fires
when the app is killed or the phone was rebooted. Full-screen wake UI with a large dismiss
target. Reliability here is non-negotiable.

### 3.6 Stats — "The Obelisk"

Four charts (fl_chart), ranges week/month/all: nightly score history; duration vs. goal;
bed/wake scatter; vitality trend.

### 3.7 Naps

Extra daytime sessions are logged and visible in stats but **never scored** and never
affect vitality/colony. Only one scored night session per calendar night.

## 4. Phase 2 Features

### 4.1 Sleep talk / snore recording — "Night Whispers"

- During night sessions (only if enabled), mic monitors amplitude; crossing a threshold
  records a clip up to ~30s, then resumes listening. No continuous recording.
- Morning summary lists clips with waveform previews: play / keep / delete.
- Storage capped (default 200 MB, configurable); oldest unkept clips auto-deleted.
  All audio stays on-device.
- Mic permission requested only on first enable, with a plain explanation.
- Detected events feed the disturbance penalty (§2.1).

### 4.2 Sleep debt — "Debt to the Void"

Rolling 14-day sum of nightly `max(goal − actual, 0)`. Gauge on stats screen with flavor
copy ("The Void holds 3h 20m of you") plus a plain-language explainer noting debt is repaid
gradually via earlier bedtimes, not weekend binges.

### 4.3 Circadian view — "The Rhythm of the Deep"

Vertical timeline, one row per day, bed→wake bars across weeks; drift and social jetlag
become visually obvious. A **stability rating** (Steady / Drifting / Chaotic) derives from
the same bedtime-deviation data that feeds the score's consistency component, so chart and
mechanics always agree.

### 4.4 Articles — "The Codex"

Author-written articles bundled as markdown assets with frontmatter (title, category,
readingTime, order). Shrine opens a scroll-styled library grouped by category; read
articles get a "studied" mark. **All articles available from day one** — no unlock-gating
of sleep advice. Adding an article = adding a markdown file; no code changes.

## 5. Architecture

**Packages:** Riverpod (state) · Drift (SQLite) · go_router (navigation) · just_audio
(ambient + alarm audio) · `alarm` (native alarm scheduling) · fl_chart (charts) · `record`
(mic, Phase 2) · flutter_markdown (articles).

```
lib/
  domain/        Pure Dart, zero Flutter imports:
                 SleepScoreEngine, VitalityCalculator, ColonyRules,
                 SleepDebtCalculator, entities (SleepSession, Creature,
                 ColonyState, ScoreBreakdown)
  data/          Drift database, repositories, asset loaders
                 (article index, sound manifest)
  application/   Riverpod controllers: SessionController, AlarmController,
                 AudioController, ColonyController, StatsController
  ui/            Screens + widgets. Temple scene in ui/temple/:
                 TempleScene (layer Stack), CreatureWidget,
                 per-level decoration layers, species painters
```

- All game-rule math (score, vitality, colony, debt) lives in `domain/` as pure functions —
  the most bug-sensitive logic, trivially unit-testable.
- Temple scene = `Stack` of layers (background / temple structure with per-level decoration
  layers / creatures / foreground). Each `CreatureWidget` runs a small state machine
  (idle → wander → react) on `AnimationController`s. Species and sick/thriving variants are
  parameterized `CustomPaint` painters — a new species is a painter + palette entry.
- Visual theme: "Midnight Pastel" — deep indigo `#241B3E`-family backgrounds, lavender
  `#B39DF1`, candle-gold `#FFE9A8`, mint `#9FEBD6` accents (exact tokens finalized in
  implementation).

### Data model (Drift/SQLite)

| Table | Columns (sketch) |
|---|---|
| `sleep_sessions` | id, startUtc, endUtc, localOffsetMin, type (night/nap), goalMinutes, score, scoreBreakdown (json) |
| `colony_state` | singleton: vitality, blessings, population, templeLevel, devotionXp |
| `creatures` | id, species, arrivedAt, status (present/wandered) |
| `recordings` (P2) | id, sessionId, filePath, durationSec, peakAmplitude, keptFlag |
| `settings` | key/value (goal, typical bedtime, alarm defaults, cult name, …) |
| `article_state` | articleId, readAt |

Timestamps stored as UTC **plus** the local offset captured at event time, so consistency
math uses experienced wall-clock times (robust to timezone changes and DST).

## 6. Edge Cases & Error Handling

- **App killed mid-session:** session start persisted at begin; alarm fires anyway (native
  scheduling). On relaunch, detect the orphaned session and resume or close it with a
  sensible end time.
- **Forgot to start a session:** "Log last night" manual entry (bed + wake time), scored
  normally — no penalty; honesty over ritual-enforcement.
- **Forgot to end a session:** durations capped at 14h; morning summary asks to
  confirm/trim the wake time.
- **Very short night session (< 30 min):** treated as a false start — discarded with a
  gentle prompt, never scored.
- **Permission denials:** notification/exact-alarm denied → alarm UI explains what's broken
  and deep-links to system settings; mic denied → recording re-shows its enable flow.
  Everything degrades, nothing crashes.
- **DST / timezone changes:** wall-clock storage (§5) keeps consistency scoring fair.
- **Cold start:** first 3 nights duration-only (§2.1).
- **Empty states:** new user sees 1 creature + encouraging copy; charts show friendly
  empty/sparse states for 0–2 nights of data.

## 7. Testing

- **Unit (bulk of coverage):** `SleepScoreEngine` boundaries (at-goal, zero sleep,
  oversleep, cold start, deviation edges), `VitalityCalculator` EMA, `ColonyRules`
  (arrival costs, departure after 2 bad nights, returns, population cap, species unlock),
  `SleepDebtCalculator`, duration cap/trim and false-start logic.
- **Widget:** temple renders correct creature count/states from colony state; session flow
  (altar → pre-sleep sheet → sleeping screen → summary); charts with empty / 1-night /
  30-night datasets.
- **Golden:** temple scene per level × vitality state — regression safety + portfolio
  screenshots.
- **Manual device checklist:** alarm reliability with app killed, phone rebooted, DND on
  (not CI-verifiable).

## 8. Build Phases

- **Phase 1 (shippable demo):** temple + creatures + colony/score engine, onboarding,
  sleep sessions, ambient sounds, alarm, stats charts.
- **Phase 2:** recording, sleep debt, circadian view, articles/Codex.

Each phase gets its own implementation plan; Phase 1's plan is written first.

## 9. Out of Scope

Backend/accounts/sync, monetization, wearable/HealthKit/Health Connect integration,
sensor-based sleep-phase detection, smart-wake windows, social features, sound layer
mixing, energy-curve prediction.
