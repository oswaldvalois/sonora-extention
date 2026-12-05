import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  testWidgets('tab Online bisa dibuka dan ditinggal tanpa error', (
    tester,
  ) async {
    final harness = await createHarness(
      seeds: [audioDraft('a.mp3', title: 'Alpha')],
    );
    await harness.state.setJamendoClientId('demo-client');
    await pumpApp(tester, harness);

    await tester.tap(find.byKey(const ValueKey('nav-Library')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Online'));
    await tester.pumpAndSettle();
    expect(find.text('Search Jamendo (needs internet)'), findsOneWidget);

    await tester.enterText(find.byType(TextField).last, 'jazz');
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('nav-Home')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
