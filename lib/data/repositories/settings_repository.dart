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
