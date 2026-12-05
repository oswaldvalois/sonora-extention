import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sonora/src/app_state.dart';
import 'package:sonora/src/catalog/jamendo_catalog.dart';
import 'package:sonora/src/screens/online_search_tab.dart';
import 'package:sonora/src/theme.dart';

import 'helpers.dart';

class _FakeCatalog extends JamendoCatalog {
  _FakeCatalog(this.tracks);

  final List<JamendoTrack> tracks;
  int calls = 0;

  @override
  Future<List<JamendoTrack>> search({
    required String clientId,
    required String query,
    int limit = 25,
    int offset = 0,
  }) async {
    calls++;
    return tracks;
  }
}

void main() {
  const track = JamendoTrack(
    id: '900',
    title: 'Night Drive',
    artist: 'Nara',
    album: 'Late',
    durationSeconds: 215,
    imageUrl: '',
    streamUrl: 'https://audio.example/900.mp3',
    downloadUrl: 'https://audio.example/900-dl.mp3',
    licenseUrl: 'https://creativecommons.org/licenses/by/4.0/',
    shareUrl: 'https://jamendo.com/track/900',
  );

  testWidgets('hasil pencarian bisa ditambahkan ke antrean', (tester) async {
    final harness = await createHarness();
    await harness.state.setJamendoClientId('demo-client');
    final catalog = _FakeCatalog(const [track]);
    addTearDown(harness.close);

    await tester.binding.setSurfaceSize(const Size(412, 915));
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(412, 915);
    addTearDown(() async {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      await tester.binding.setSurfaceSize(null);
    });

    await tester.pumpWidget(
      SonoraScope(
        state: harness.state,
        child: MaterialApp(
          theme: sonoraTheme(),
          home: Scaffold(
            body: OnlineSearchTab(onOpenPlayer: () {}, catalog: catalog),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextField),
      'night',
    );
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pumpAndSettle();

    expect(catalog.calls, 1);
    expect(find.text('Night Drive'), findsOneWidget);

    await tester.tap(find.text('Night Drive'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add to queue'));
    await tester.pumpAndSettle();

    expect(harness.state.queueIds, ['jamendo-900']);
    final item = harness.state.remoteSongs.single;
    expect(item.source.name, 'jamendo');
    expect(item.streamUrl, track.streamUrl);
    expect(tester.takeException(), isNull);
  });
}
