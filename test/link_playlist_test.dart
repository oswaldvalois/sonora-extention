import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:sonora/src/import/link_match.dart';
import 'package:sonora/src/import/link_playlist.dart';
import 'package:sonora/src/media/media_item.dart';

class _FakeHttp implements LinkHttp {
  _FakeHttp({required this.onGet, this.onPost});

  final Future<HttpPage> Function(Uri uri) onGet;
  final Future<String> Function(Uri uri, Map<String, Object?> body)? onPost;

  @override
  Future<HttpPage> get(Uri uri) => onGet(uri);

  @override
  Future<String> postJson(Uri uri, Map<String, Object?> body) {
    final handler = onPost;
    if (handler == null) {
      throw StateError('postJson tidak diharapkan: $uri');
    }
    return handler(uri, body);
  }

  @override
  void close() {}
}

String _spotifyPage(Map<String, Object?> entity) {
  final data = {
    'props': {
      'pageProps': {
        'state': {
          'data': {'entity': entity},
        },
      },
    },
  };
  return '<html><script id="__NEXT_DATA__" type="application/json">'
      '${jsonEncode(data)}</script></html>';
}

Map<String, Object?> _lockup(String id, String title, String channel) => {
  'lockupViewModel': {
    'contentId': id,
    'metadata': {
      'lockupMetadataViewModel': {
        'title': {'content': title},
        'metadata': {
          'contentMetadataViewModel': {
            'metadataRows': [
              {
                'metadataParts': [
                  {
                    'text': {'content': channel},
                  },
                ],
              },
            ],
          },
        },
      },
    },
  },
};

Map<String, Object?> _continuation(String token) => {
  'continuationItemRenderer': {
    'continuationEndpoint': {
      'continuationCommand': {'token': token},
    },
  },
};

/// JSON di-escape seperti halaman YouTube asli (`\x7b`, `\x22`, ...).
String _youtubePage(Map<String, Object?> data) {
  final json = jsonEncode(data);
  final escaped = json.codeUnits
      .map((unit) => '\\x${unit.toRadixString(16).padLeft(2, '0')}')
      .join();
  return '<html><script>'
      '"INNERTUBE_API_KEY":"KEY","INNERTUBE_CLIENT_VERSION":"2.0"'
      'var ytInitialData = \'$escaped\';</script></html>';
}

MediaItem _song(String id, String title, String artist) => MediaItem(
  id: id,
  title: title,
  artist: artist,
  album: '',
  duration: 180,
  uri: '/media/$id.mp3',
);

void main() {
  group('pembaca tautan Spotify', () {
    test('membaca playlist beserta judul dan artis trek', () async {
      final http = _FakeHttp(
        onGet: (uri) async => HttpPage(
          _spotifyPage({
            'type': 'playlist',
            'title': 'Malam Santai',
            'trackList': [
              {'title': 'Swim', 'subtitle': 'BTS'},
              {'title': 'Hujan', 'subtitle': 'Payung Teduh'},
            ],
          }),
          uri,
        ),
      );
      final reader = HttpLinkPlaylistReader(http: http);
      final result = await reader.read(
        'https://open.spotify.com/playlist/37i9dQZF1DXcBWIGoYBM5M',
      );
      expect(result.source, LinkSource.spotify);
      expect(result.title, 'Malam Santai');
      expect(result.tracks.map((track) => track.title), ['Swim', 'Hujan']);
      expect(result.tracks.first.artist, 'BTS');
      expect(result.note, isNull);
    });

    test('membaca tautan lagu tunggal dari daftar artis', () async {
      final http = _FakeHttp(
        onGet: (uri) async => HttpPage(
          _spotifyPage({
            'type': 'track',
            'title': 'Flower In A Hurricane',
            'artists': [
              {'name': 'Justice'},
              {'name': 'Tame Impala'},
            ],
          }),
          uri,
        ),
      );
      final result = await HttpLinkPlaylistReader(http: http)
          .read('https://open.spotify.com/track/4HCOHRCSQelz2GPX8iTamO');
      expect(result.title, 'Flower In A Hurricane');
      expect(result.tracks.single.artist, 'Justice, Tame Impala');
      expect(result.source, LinkSource.spotify);
    });

    test('membatasi playlist pada 100 trek pertama', () async {
      final http = _FakeHttp(
        onGet: (uri) async => HttpPage(
          _spotifyPage({
            'type': 'playlist',
            'title': 'Panjang',
            'trackList': [
              for (var index = 0; index < 130; index++)
                {'title': 'Lagu $index', 'subtitle': 'Artis'},
            ],
          }),
          uri,
        ),
      );
      final result = await HttpLinkPlaylistReader(http: http)
          .read('https://open.spotify.com/playlist/abc');
      expect(result.tracks, hasLength(100));
      expect(result.note, contains('100'));
    });
  });

  group('pembaca tautan YouTube', () {
    test(
      'membaca playlist, judul, dan melanjutkan halaman berikutnya',
      () async {
        final initial = {
          'header': {
            'pageHeaderViewModel': {
              'title': {
                'dynamicTextViewModel': {
                  'text': {'content': 'Mix Uji'},
                },
              },
            },
          },
          'contents': [
            _lockup('a', 'Lagu Satu (Official Video) - Artis A', 'Artis A'),
            _lockup('b', 'Lagu Dua', 'Artis B'),
            _continuation('TOKEN-1'),
          ],
        };
        final continuation = {
          'onResponseReceivedActions': [
            {
              'appendContinuationItemsAction': {
                'continuationItems': [_lockup('c', 'Lagu Tiga', 'Artis C')],
              },
            },
          ],
        };
        var postedToken = '';
        final http = _FakeHttp(
          onGet: (uri) async => HttpPage(_youtubePage(initial), uri),
          onPost: (uri, body) async {
            postedToken = body['continuation'] as String? ?? '';
            return jsonEncode(continuation);
          },
        );
        final result = await HttpLinkPlaylistReader(http: http)
            .read('https://www.youtube.com/playlist?list=PLcontoh');
        expect(result.title, 'Mix Uji');
        expect(result.source, LinkSource.youtube);
        expect(result.tracks.map((track) => track.title), [
          'Lagu Satu (Official Video) - Artis A',
          'Lagu Dua',
          'Lagu Tiga',
        ]);
        expect(result.tracks[1].artist, 'Artis B');
        expect(postedToken, 'TOKEN-1');
      },
    );

    test(
      'membaca satu video dan memakai judulnya sebagai nama playlist',
      () async {
        final http = _FakeHttp(
          onGet: (uri) async => HttpPage(
            '<html><script>var ytInitialPlayerResponse = '
            '{"videoDetails":{"title":"Lagu Video","author":"Kanal Uji"}};'
            '</script></html>',
            uri,
          ),
        );
        final result = await HttpLinkPlaylistReader(http: http)
            .read('https://youtu.be/abcdefghijk');
        expect(result.title, 'Lagu Video');
        expect(result.tracks.single.title, 'Lagu Video');
        expect(result.tracks.single.artist, 'Kanal Uji');
      },
    );
  });

  test('menolak tautan di luar Spotify dan YouTube', () async {
    final http = _FakeHttp(
      onGet: (uri) async => throw StateError('tidak boleh diakses'),
    );
    expect(
      () => HttpLinkPlaylistReader(http: http).read('https://example.com/a'),
      throwsA(isA<LinkImportException>()),
    );
    expect(
      () => HttpLinkPlaylistReader(http: http).read('bukan tautan'),
      throwsA(isA<LinkImportException>()),
    );
  });

  group('pencocokan library', () {
    const matcher = LinkMatcher();

    test('cocok persis berdasarkan judul dan artis', () {
      final matches = matcher.match(
        [const RemoteTrack(title: 'SWIM', artist: 'BTS')],
        [_song('1', 'Swim', 'BTS')],
      );
      expect(matches.single.song?.id, '1');
    });

    test('membersihkan embel-embel video YouTube', () {
      final matches = matcher.match(
        [
          const RemoteTrack(
            title: 'BELLAKEO (Video Oficial) - Peso Pluma, Anitta',
            artist: 'Peso Pluma',
          ),
        ],
        [_song('1', 'Bellakeo', 'Peso Pluma')],
      );
      expect(matches.single.song?.id, '1');
    });

    test('tidak memaksakan judul pendek tanpa bukti artis', () {
      final matches = matcher.match(
        [const RemoteTrack(title: 'Halo', artist: 'Penyanyi Lain')],
        [_song('1', 'Halo', 'Beyoncé')],
      );
      expect(matches.single.matched, isFalse);
    });

    test('menolak lagu yang berbeda', () {
      final matches = matcher.match(
        [const RemoteTrack(title: 'Lagu Lain', artist: 'Artis Lain')],
        [_song('1', 'Swim', 'BTS')],
      );
      expect(matches.single.matched, isFalse);
    });
  });
}
