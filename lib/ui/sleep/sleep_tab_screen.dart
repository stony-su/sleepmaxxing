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
