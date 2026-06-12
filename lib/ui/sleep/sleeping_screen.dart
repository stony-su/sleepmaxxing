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
