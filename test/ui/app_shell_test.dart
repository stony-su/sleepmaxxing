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
    expect(find.text('Next'), findsOneWidget); // the real onboarding screen
  });
}
