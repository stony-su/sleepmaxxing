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
