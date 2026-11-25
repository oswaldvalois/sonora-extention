import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  testWidgets('aplikasi membuka Home SONORA lalu berpindah tab', (
    tester,
  ) async {
    final harness = await createHarness(
      seeds: [audioDraft('a.mp3', title: 'Alpha')],
    );
    await pumpApp(tester, harness);

    expect(find.text('SONORA'), findsOneWidget);
    expect(find.text('Your playlists'), findsOneWidget);
    expect(find.text('Add Your Own Now!'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('nav-Library')));
    await tester.pumpAndSettle();
    expect(find.text('Music library'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('nav-Settings')));
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
