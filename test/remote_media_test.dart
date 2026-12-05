import 'package:flutter_test/flutter_test.dart';
import 'package:sonora/src/data/models.dart';

import 'helpers.dart';

void main() {
  test('track remote disimpan sekali dan bisa dijadikan lokal', () async {
    final harness = await createHarness();
    addTearDown(harness.close);

    const draft = RemoteMediaDraft(
      externalId: '4242',
      title: 'Night Drive',
      artist: 'Nara',
      album: 'Late',
      durationMs: 215000,
      streamUrl: 'https://audio.example/42.mp3',
      artworkUrl: 'https://img.example/42.jpg',
      licenseUrl: 'https://creativecommons.org/licenses/by/4.0/',
    );

    final first = await harness.backend.media.ensureRemote(draft);
    expect(first.id, 'jamendo-4242');
    expect(first.source, 'jamendo');
    expect(first.streamUrl, draft.streamUrl);
    expect(first.externalId, '4242');

    final second = await harness.backend.media.ensureRemote(draft);
    expect(second.id, first.id, reason: 'tidak boleh membuat duplikat');

    await harness.backend.media.markDownloaded(
      first.id,
      uri: '/data/app/media/track.mp3',
      fileSizeBytes: 4096,
    );
    final updated = await harness.backend.media.byId(first.id);
    expect(updated, isNotNull);
    expect(updated!.source, 'local');
    expect(updated.streamUrl, isNull);
    expect(updated.uri, '/data/app/media/track.mp3');
    expect(updated.fileSizeBytes, 4096);
  });

  test('remote item tidak muncul sebagai lagu lokal', () async {
    final harness = await createHarness(
      seeds: [audioDraft('a.mp3', title: 'Local Song')],
    );
    addTearDown(harness.close);

    final row = await harness.backend.media.ensureRemote(
      const RemoteMediaDraft(
        externalId: '7',
        title: 'Remote Song',
        artist: 'A',
        album: '',
        durationMs: 1000,
        streamUrl: 'https://audio.example/7.mp3',
        artworkUrl: '',
        licenseUrl: '',
      ),
    );
    expect(row.id, 'jamendo-7');

    await harness.state.init();
    expect(harness.state.songs.map((song) => song.title), ['Local Song']);
    expect(
      harness.state.remoteSongs.map((song) => song.title),
      ['Remote Song'],
    );
  });
}
