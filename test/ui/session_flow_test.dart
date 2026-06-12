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
    expect(find.text('Silence'), findsOneWidget); // sheet-only sound chip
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
