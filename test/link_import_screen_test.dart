import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sonora/src/app_state.dart';
import 'package:sonora/src/import/link_playlist.dart';
import 'package:sonora/src/screens/link_import_screen.dart';
import 'package:sonora/src/theme.dart';

import 'helpers.dart';

class _FakeReader implements LinkPlaylistReader {
  _FakeReader(this.playlist);

  final RemotePlaylist playlist;
  int calls = 0;

  @override
  Future<RemotePlaylist> read(String input) async {
    calls++;
    return playlist;
  }

  @override
  void close() {}
}

void main() {
  testWidgets('impor tautan mencocokkan lagu lalu membuat playlist', (
    tester,
  ) async {
    final harness = await createHarness(
      seeds: [audioDraft('swim.mp3', title: 'Swim', artist: 'BTS')],
    );
    final reader = _FakeReader(
      const RemotePlaylist(
        source: LinkSource.spotify,
        title: 'Malam Santai',
        tracks: [
          RemoteTrack(title: 'SWIM', artist: 'BTS'),
          RemoteTrack(title: 'Lagu Tidak Ada', artist: 'Artis Lain'),
        ],
      ),
    );
    await tester.binding.setSurfaceSize(const Size(412, 915));
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(412, 915);
    addTearDown(() async {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      await tester.binding.setSurfaceSize(null);
      await harness.close();
    });

    await tester.pumpWidget(
      SonoraScope(
        state: harness.state,
        child: MaterialApp(
          theme: sonoraTheme(),
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: FilledButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => LinkImportScreen(reader: reader),
                    ),
                  ),
                  child: const Text('Buka'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Buka'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextField).first,
      'https://open.spotify.com/playlist/abc',
    );
    await tester.tap(find.text('Load song list'));
    await tester.pumpAndSettle();

    expect(reader.calls, 1);
    expect(find.text('SWIM'), findsOneWidget);
    expect(find.textContaining('Match: Swim'), findsOneWidget);
    expect(find.text('Not in your library'), findsOneWidget);
    expect(find.text('Create playlist (1 song)'), findsOneWidget);

    final createButton = find.text('Create playlist (1 song)');
    await tester.ensureVisible(createButton);
    await tester.pumpAndSettle();
    await tester.tap(createButton);
    await tester.pumpAndSettle();

    expect(harness.state.playlists.single.name, 'Malam Santai');
    final songs = harness.state.songsInPlaylist(
      harness.state.playlists.single.id,
    );
    expect(songs.single.title, 'Swim');
    expect(find.text('Buka'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
