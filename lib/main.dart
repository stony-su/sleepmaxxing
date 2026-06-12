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
