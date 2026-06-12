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
