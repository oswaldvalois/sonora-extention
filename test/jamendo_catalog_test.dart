import 'package:flutter_test/flutter_test.dart';
import 'package:sonora/src/catalog/jamendo_catalog.dart';

void main() {
  group('JamendoCatalog', () {
    const successBody = '''
    {
      "headers": {"status": "success", "code": 0},
      "results": [
        {
          "id": "123",
          "name": "Night Drive",
          "artist_name": "Nara",
          "album_name": "Late",
          "duration": 215,
          "image": "https://img.example/cover.jpg",
          "audio": "https://audio.example/stream.mp3",
          "audiodownload": "https://audio.example/download.mp3",
          "audiodownload_allowed": true,
          "license_ccurl": "https://creativecommons.org/licenses/by/4.0/",
          "shareurl": "https://jamendo.com/track/123"
        },
        {
          "id": "124",
          "name": "No Stream",
          "artist_name": "Aster",
          "duration": 100,
          "audio": ""
        }
      ]
    }
    ''';

    test('mengurai hasil pencarian dan melewati track tanpa stream', () {
      final tracks = JamendoCatalog.parseTracks(successBody);
      expect(tracks, hasLength(1));
      final track = tracks.single;
      expect(track.id, '123');
      expect(track.title, 'Night Drive');
      expect(track.artist, 'Nara');
      expect(track.durationSeconds, 215);
      expect(track.canDownload, isTrue);
      expect(track.toDraft().durationMs, 215000);
    });

    test('menolak respons dengan status failed', () {
      expect(
        () => JamendoCatalog.parseTracks(
          '{"headers":{"status":"failed","error_message":"Invalid client_id"},"results":[]}',
        ),
        throwsA(
          isA<CatalogException>().having(
            (error) => error.message,
            'message',
            contains('Invalid client_id'),
          ),
        ),
      );
    });

    test('track tanpa izin unduh tidak dianggap downloadable', () {
      const body = '''
      {
        "headers": {"status": "success"},
        "results": [
          {
            "id": "9",
            "name": "Preview",
            "artist_name": "A",
            "duration": 30,
            "audio": "https://audio.example/9.mp3",
            "audiodownload_allowed": false,
            "audiodownload": "https://audio.example/9-dl.mp3"
          }
        ]
      }
      ''';
      final track = JamendoCatalog.parseTracks(body).single;
      expect(track.canDownload, isFalse);
    });
  });
}
