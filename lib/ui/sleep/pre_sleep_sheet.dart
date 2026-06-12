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
