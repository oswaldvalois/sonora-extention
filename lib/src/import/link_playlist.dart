import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// Sumber tautan yang didukung.
enum LinkSource { spotify, youtube }

/// Satu lagu yang dibaca dari halaman tautan, belum tentu ada di library.
class RemoteTrack {
  const RemoteTrack({required this.title, required this.artist});

  final String title;
  final String artist;

  String get label => artist.isEmpty ? title : '$title — $artist';
}

/// Daftar lagu hasil pembacaan tautan.
class RemotePlaylist {
  const RemotePlaylist({
    required this.source,
    required this.title,
    required this.tracks,
    this.note,
  });

  final LinkSource source;
  final String title;
  final List<RemoteTrack> tracks;

  /// Catatan tambahan, misalnya daftar dipotong pada batas aman.
  final String? note;
}

/// Kesalahan yang pesannya aman ditampilkan ke pengguna.
class LinkImportException implements Exception {
  const LinkImportException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Halaman hasil permintaan HTTP beserta URI akhir setelah pengalihan.
class HttpPage {
  const HttpPage(this.body, this.uri);

  final String body;
  final Uri uri;
}

/// Lapisan HTTP yang dapat diganti tiruan pada pengujian.
abstract class LinkHttp {
  Future<HttpPage> get(Uri uri);
  Future<String> postJson(Uri uri, Map<String, Object?> body);
  void close() {}
}

/// Implementasi HTTP memakai `dart:io`, tanpa dependensi jaringan tambahan.
class IoLinkHttp implements LinkHttp {
  IoLinkHttp({HttpClient? client, this.timeout = const Duration(seconds: 25)})
    : _client = client ?? HttpClient() {
    _client.connectionTimeout = timeout;
    _client.autoUncompress = true;
  }

  final HttpClient _client;
  final Duration timeout;
  static const _userAgent =
      'Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/124.0 Mobile Safari/537.36';

  @override
  Future<HttpPage> get(Uri uri) async {
    try {
      final request = await _client.getUrl(uri).timeout(timeout);
      request.headers
        ..set(HttpHeaders.userAgentHeader, _userAgent)
        ..set(HttpHeaders.acceptLanguageHeader, 'en-US,en;q=0.9')
        ..set(HttpHeaders.acceptHeader, 'text/html,application/json');
      final response = await request.close().timeout(timeout);
      final body = await utf8.decodeStream(response).timeout(timeout);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw LinkImportException(
          'The link could not be opened (HTTP ${response.statusCode}).',
        );
      }
      final finalUri = response.redirects.isEmpty
          ? uri
          : response.redirects.last.location;
      return HttpPage(body, finalUri);
    } on LinkImportException {
      rethrow;
    } on TimeoutException {
      throw const LinkImportException(
        'The link took too long to respond. Check your connection and try again.',
      );
    } on SocketException {
      throw const LinkImportException(
        'No internet connection, or the link could not be reached.',
      );
    } on HttpException {
      throw const LinkImportException(
        'The link could not be opened. Check the address and try again.',
      );
    }
  }

  @override
  Future<String> postJson(Uri uri, Map<String, Object?> body) async {
    try {
      final request = await _client.postUrl(uri).timeout(timeout);
      request.headers
        ..set(HttpHeaders.userAgentHeader, _userAgent)
        ..set(HttpHeaders.contentTypeHeader, 'application/json')
        ..set(HttpHeaders.acceptLanguageHeader, 'en-US,en;q=0.9');
      request.write(jsonEncode(body));
      final response = await request.close().timeout(timeout);
      final text = await utf8.decodeStream(response).timeout(timeout);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw LinkImportException(
          'YouTube rejected the request (HTTP ${response.statusCode}).',
        );
      }
      return text;
    } on LinkImportException {
      rethrow;
    } on TimeoutException {
      throw const LinkImportException(
        'YouTube took too long to respond. Try again.',
      );
    } on SocketException {
      throw const LinkImportException(
        'No internet connection, or YouTube could not be reached.',
      );
    } on HttpException {
      throw const LinkImportException('YouTube could not be reached.');
    }
  }

  @override
  void close() => _client.close(force: true);
}

/// Pembaca tautan Spotify/YouTube. Tidak mengunduh audio apa pun.
abstract class LinkPlaylistReader {
  Future<RemotePlaylist> read(String input);
  void close() {}
}

class HttpLinkPlaylistReader implements LinkPlaylistReader {
  HttpLinkPlaylistReader({LinkHttp? http})
    : _http = http ?? IoLinkHttp(),
      _ownsHttp = http == null;

  final LinkHttp _http;
  final bool _ownsHttp;

  /// Spotify embed menyediakan maksimal 100 trek.
  static const spotifyLimit = 100;

  /// Batas aman agar playlist sangat panjang tidak menghabiskan memori.
  static const youtubeLimit = 500;
  static const _maxContinuationPages = 12;

  @override
  Future<RemotePlaylist> read(String input) async {
    final trimmed = input.trim();
    final uri = Uri.tryParse(trimmed);
    if (uri == null || !(uri.isScheme('http') || uri.isScheme('https'))) {
      throw const LinkImportException(
        'Enter a full link starting with https://',
      );
    }
    if (_isSpotifyHost(uri.host)) return _readSpotify(uri);
    if (_isYouTubeHost(uri.host)) return _readYouTube(uri);
    throw const LinkImportException(
      'Only Spotify and YouTube links are supported.',
    );
  }

  @override
  void close() {
    if (_ownsHttp) _http.close();
  }

  static bool _isSpotifyHost(String host) {
    final normalized = host.toLowerCase();
    return normalized.endsWith('spotify.com') || normalized == 'spotify.link';
  }

  static bool _isYouTubeHost(String host) {
    final normalized = host.toLowerCase();
    return normalized.endsWith('youtube.com') || normalized == 'youtu.be';
  }

  // ------------------------------------------------------------- Spotify

  Future<RemotePlaylist> _readSpotify(Uri uri) async {
    var target = uri;
    if (uri.host.toLowerCase() == 'spotify.link') {
      final page = await _http.get(uri);
      target = page.uri;
      if (!_isSpotifyHost(target.host)) {
        throw const LinkImportException(
          'The Spotify short link does not lead to a Spotify page.',
        );
      }
    }
    final segments = target.pathSegments.where((part) => part.isNotEmpty);
    final parts = segments.toList();
    const types = {'playlist', 'album', 'track'};
    final index = parts.indexWhere(types.contains);
    if (index == -1 || index + 1 >= parts.length) {
      throw const LinkImportException(
        'A Spotify link must point to a playlist, album, or track.',
      );
    }
    final type = parts[index];
    final id = parts[index + 1];
    if (!RegExp(r'^[A-Za-z0-9]+$').hasMatch(id)) {
      throw const LinkImportException(
        'The Spotify ID in the link is invalid.',
      );
    }
    final page = await _http.get(
      Uri.https('open.spotify.com', '/embed/$type/$id'),
    );
    return _parseSpotifyPage(page.body);
  }

  RemotePlaylist _parseSpotifyPage(String html) {
    final match = RegExp(
      r'<script[^>]*id="__NEXT_DATA__"[^>]*>(.*?)</script>',
      dotAll: true,
    ).firstMatch(html);
    if (match == null) {
      throw const LinkImportException(
        'The Spotify page could not be read. The link may be private, or the '
        'page structure has changed.',
      );
    }
    Map<String, dynamic> entity;
    try {
      final data = jsonDecode(match.group(1)!) as Map<String, dynamic>;
      entity =
          _pathMap(data, ['props', 'pageProps', 'state', 'data', 'entity']) ??
          <String, dynamic>{};
    } on FormatException {
      throw const LinkImportException(
        'The Spotify page data could not be read.',
      );
    }
    final type = entity['type'] as String? ?? '';
    final title =
        _clean(entity['title']) ?? _clean(entity['name']) ?? 'Spotify playlist';
    final tracks = <RemoteTrack>[];
    final rawTracks = entity['trackList'];
    if (rawTracks is List) {
      for (final raw in rawTracks) {
        if (raw is! Map) continue;
        final trackTitle = _clean(raw['title']);
        if (trackTitle == null) continue;
        tracks.add(
          RemoteTrack(title: trackTitle, artist: _clean(raw['subtitle']) ?? ''),
        );
      }
    } else if (type == 'track') {
      final trackTitle = _clean(entity['title']);
      if (trackTitle != null) {
        final artists = entity['artists'];
        final names = <String>[];
        if (artists is List) {
          for (final artist in artists) {
            if (artist is Map) {
              final name = _clean(artist['name']);
              if (name != null) names.add(name);
            }
          }
        }
        tracks.add(RemoteTrack(title: trackTitle, artist: names.join(', ')));
      }
    }
    if (tracks.isEmpty) {
      throw const LinkImportException(
        'This Spotify link contains no readable songs.',
      );
    }
    final limited = tracks.take(spotifyLimit).toList(growable: false);
    return RemotePlaylist(
      source: LinkSource.spotify,
      title: title,
      tracks: limited,
      note: tracks.length >= spotifyLimit
          ? 'Spotify only provides the first $spotifyLimit songs.'
          : null,
    );
  }

  // -------------------------------------------------------------- YouTube

  Future<RemotePlaylist> _readYouTube(Uri uri) async {
    final host = uri.host.toLowerCase();
    final isShort = host == 'youtu.be';
    final segments = uri.pathSegments.where((part) => part.isNotEmpty).toList();
    final listId = uri.queryParameters['list'];
    final videoId = isShort
        ? (segments.isEmpty ? null : segments.first)
        : uri.queryParameters['v'] ??
              (segments.length >= 2 && segments.first == 'shorts'
                  ? segments[1]
                  : null);
    final listPath = segments.isNotEmpty && segments.first == 'playlist';
    if (listId != null && listId.isNotEmpty && (listPath || videoId == null)) {
      return _readYouTubePlaylist(listId);
    }
    if (videoId != null && videoId.isNotEmpty) {
      return _readYouTubeVideo(videoId);
    }
    if (listId != null && listId.isNotEmpty) {
      return _readYouTubePlaylist(listId);
    }
    throw const LinkImportException(
      'A YouTube link must point to a playlist or video.',
    );
  }

  Future<RemotePlaylist> _readYouTubePlaylist(String listId) async {
    if (!RegExp(r'^[A-Za-z0-9_-]+$').hasMatch(listId)) {
      throw const LinkImportException(
        'The YouTube playlist ID is invalid.',
      );
    }
    final page = await _http.get(
      Uri.https('www.youtube.com', '/playlist', {
        'list': listId,
        'hl': 'en',
        'gl': 'US',
      }),
    );
    final data = _youtubeInitialData(page.body);
    final title = _youtubePlaylistTitle(data) ?? 'YouTube playlist';
    final tracks = <RemoteTrack>[];
    final seen = <String>{};
    _collectYouTubeTracks(data, tracks, seen);
    var token = _firstContinuationToken(data);
    final apiKey = RegExp(r'"INNERTUBE_API_KEY":"([^"]+)"')
        .firstMatch(page.body)
        ?.group(1);
    final clientVersion =
        RegExp(r'"INNERTUBE_CLIENT_VERSION":"([^"]+)"')
            .firstMatch(page.body)
            ?.group(1) ??
        '2.20250701.00.00';
    final usedTokens = <String>{};
    var pages = 0;
    while (token != null &&
        apiKey != null &&
        tracks.length < youtubeLimit &&
        pages < _maxContinuationPages &&
        usedTokens.add(token)) {
      final body = await _http.postJson(
        Uri.https('www.youtube.com', '/youtubei/v1/browse', {'key': apiKey}),
        {
          'context': {
            'client': {
              'clientName': 'WEB',
              'clientVersion': clientVersion,
              'hl': 'en',
              'gl': 'US',
            },
          },
          'continuation': token,
        },
      );
      Map<String, dynamic> next;
      try {
        next = jsonDecode(body) as Map<String, dynamic>;
      } on FormatException {
        break;
      }
      final before = tracks.length;
      _collectYouTubeTracks(next, tracks, seen);
      pages++;
      if (tracks.length == before) break;
      token = _firstContinuationToken(next);
    }
    if (tracks.isEmpty) {
      throw const LinkImportException(
        'This YouTube playlist contains no readable videos.',
      );
    }
    final limited = tracks.take(youtubeLimit).toList(growable: false);
    final truncated = tracks.length >= youtubeLimit && token != null;
    return RemotePlaylist(
      source: LinkSource.youtube,
      title: title,
      tracks: limited,
      note: truncated
          ? 'The list was truncated to the first $youtubeLimit songs.'
          : null,
    );
  }

  Future<RemotePlaylist> _readYouTubeVideo(String videoId) async {
    if (!RegExp(r'^[A-Za-z0-9_-]{6,20}$').hasMatch(videoId)) {
      throw const LinkImportException('The YouTube video ID is invalid.');
    }
    final page = await _http.get(
      Uri.https('www.youtube.com', '/watch', {
        'v': videoId,
        'hl': 'en',
        'gl': 'US',
      }),
    );
    final jsonText = _jsonAfter(page.body, 'var ytInitialPlayerResponse = ');
    if (jsonText == null) {
      throw const LinkImportException(
        'The YouTube video data could not be read.',
      );
    }
    Map<String, dynamic> data;
    try {
      data = jsonDecode(jsonText) as Map<String, dynamic>;
    } on FormatException {
      throw const LinkImportException(
        'The YouTube video data could not be read.',
      );
    }
    final details = data['videoDetails'];
    if (details is! Map) {
      throw const LinkImportException(
        'This YouTube video could not be read. It may be private or '
        'age-restricted.',
      );
    }
    final title = _clean(details['title']);
    if (title == null) {
      throw const LinkImportException('The YouTube video title was not found.');
    }
    return RemotePlaylist(
      source: LinkSource.youtube,
      title: title,
      tracks: [
        RemoteTrack(title: title, artist: _clean(details['author']) ?? ''),
      ],
      note: 'Single video link: only one song was read.',
    );
  }

  /// Mengambil `ytInitialData` dari HTML YouTube. Halaman baru menyimpannya
  /// sebagai string JS yang di-escape, halaman lama sebagai objek JSON.
  Map<String, dynamic> _youtubeInitialData(String html) {
    const marker = 'var ytInitialData = ';
    final start = html.indexOf(marker);
    if (start == -1) {
      throw const LinkImportException(
        'The YouTube page could not be read. The page structure may have '
        'changed.',
      );
    }
    var index = start + marker.length;
    while (index < html.length && _isWhitespace(html.codeUnitAt(index))) {
      index++;
    }
    if (index >= html.length) {
      throw const LinkImportException('The YouTube page is incomplete.');
    }
    String jsonText;
    final first = html[index];
    if (first == "'" || first == '"') {
      final raw = _quotedString(html, index, first);
      if (raw == null) {
        throw const LinkImportException('The YouTube data is incomplete.');
      }
      jsonText = _decodeJsString(raw);
    } else if (first == '{') {
      final object = _jsonObjectAt(html, index);
      if (object == null) {
        throw const LinkImportException('The YouTube data is incomplete.');
      }
      jsonText = object;
    } else {
      throw const LinkImportException('The YouTube data format is not recognized.');
    }
    try {
      return jsonDecode(jsonText) as Map<String, dynamic>;
    } on FormatException {
      throw const LinkImportException('The YouTube data could not be read.');
    }
  }

  String? _youtubePlaylistTitle(Map<String, dynamic> data) {
    final header = data['header'];
    final pageHeader = _findKey(header, 'pageHeaderViewModel');
    if (pageHeader is Map) {
      final title = _pathMap(pageHeader, ['title']);
      final dynamicText = _findKey(title, 'dynamicTextViewModel');
      if (dynamicText is Map) {
        final text = _findKey(dynamicText, 'text');
        if (text is Map) return _clean(text['content']);
      }
    }
    final legacy = _findKey(data['header'], 'playlistHeaderRenderer');
    if (legacy is Map) {
      return _clean(legacy['title']);
    }
    return null;
  }

  void _collectYouTubeTracks(
    Object? node,
    List<RemoteTrack> out,
    Set<String> seen,
  ) {
    if (out.length >= youtubeLimit) return;
    if (node is Map) {
      final lockup = node['lockupViewModel'];
      if (lockup is Map) {
        final metadata = _findKey(
          lockup['metadata'],
          'lockupMetadataViewModel',
        );
        final title = _clean(_findKey(metadata, 'title'));
        if (title != null) {
          final contentId = _clean(lockup['contentId']);
          final channelRow = _firstMetadataRow(metadata);
          final artist = _clean(channelRow) ?? '';
          final key =
              contentId ?? '${title.toLowerCase()}|${artist.toLowerCase()}';
          if (seen.add(key)) {
            out.add(RemoteTrack(title: title, artist: artist));
            if (out.length >= youtubeLimit) return;
          }
        }
      }
      for (final value in node.values) {
        _collectYouTubeTracks(value, out, seen);
      }
    } else if (node is List) {
      for (final value in node) {
        _collectYouTubeTracks(value, out, seen);
      }
    }
  }

  /// Judul lockup berbentuk map `{"content": "..."}`; ambil kontennya.
  String? _clean(Object? value) {
    if (value is String) {
      final trimmed = value.trim();
      return trimmed.isEmpty ? null : trimmed;
    }
    if (value is Map) {
      final content = value['content'] ?? value['simpleText'];
      if (content is String) {
        final trimmed = content.trim();
        return trimmed.isEmpty ? null : trimmed;
      }
    }
    return null;
  }

  Object? _firstMetadataRow(Object? metadata) {
    final rows = _findKey(metadata, 'metadataRows');
    if (rows is List && rows.isNotEmpty) {
      final first = rows.first;
      if (first is Map) {
        final parts = first['metadataParts'];
        if (parts is List && parts.isNotEmpty) {
          final part = parts.first;
          if (part is Map) {
            final text = _findKey(part, 'text');
            if (text is Map && text['content'] is String) {
              return text['content'];
            }
          }
        }
      }
    }
    return null;
  }

  String? _firstContinuationToken(Object? node) {
    if (node is Map) {
      final command = node['continuationCommand'];
      if (command is Map) {
        final token = command['token'];
        if (token is String && token.isNotEmpty) return token;
      }
      for (final value in node.values) {
        final found = _firstContinuationToken(value);
        if (found != null) return found;
      }
    } else if (node is List) {
      for (final value in node) {
        final found = _firstContinuationToken(value);
        if (found != null) return found;
      }
    }
    return null;
  }
}

/// Mencari peta pada jalur kunci.
Map<String, dynamic>? _pathMap(Object? node, List<String> path) {
  Object? current = node;
  for (final key in path) {
    if (current is! Map) return null;
    current = current[key];
  }
  return current is Map<String, dynamic> ? current : null;
}

/// Mencari nilai pertama dengan [key] di dalam struktur JSON.
Object? _findKey(Object? node, String key) {
  if (node is Map) {
    if (node.containsKey(key)) return node[key];
    for (final value in node.values) {
      final found = _findKey(value, key);
      if (found != null) return found;
    }
  } else if (node is List) {
    for (final value in node) {
      final found = _findKey(value, key);
      if (found != null) return found;
    }
  }
  return null;
}

bool _isWhitespace(int unit) =>
    unit == 0x20 || unit == 0x0A || unit == 0x0D || unit == 0x09;

/// Mengambil isi string JS yang dimulai pada [start] dengan pembatas [quote].
String? _quotedString(String source, int start, String quote) {
  var index = start + 1;
  var escaped = false;
  while (index < source.length) {
    final char = source[index];
    if (escaped) {
      escaped = false;
    } else if (char == '\\') {
      escaped = true;
    } else if (char == quote) {
      return source.substring(start + 1, index);
    }
    index++;
  }
  return null;
}

/// Mengambil objek JSON yang dimulai pada [start] dengan pencocokan kurung.
String? _jsonObjectAt(String source, int start) {
  var depth = 0;
  var inString = false;
  var escaped = false;
  for (var index = start; index < source.length; index++) {
    final char = source[index];
    if (inString) {
      if (escaped) {
        escaped = false;
      } else if (char == '\\') {
        escaped = true;
      } else if (char == '"') {
        inString = false;
      }
    } else if (char == '"') {
      inString = true;
    } else if (char == '{') {
      depth++;
    } else if (char == '}') {
      depth--;
      if (depth == 0) return source.substring(start, index + 1);
    }
  }
  return null;
}

/// Mengambil objek JSON setelah penanda seperti
/// `var ytInitialPlayerResponse = `.
String? _jsonAfter(String source, String marker) {
  final start = source.indexOf(marker);
  if (start == -1) return null;
  final index = start + marker.length;
  return _jsonObjectAt(source, index);
}

/// Mengubah escape string JS menjadi teks biasa (`\x7b`, `\u2019`, `\/`).
String _decodeJsString(String raw) {
  final out = StringBuffer();
  for (var index = 0; index < raw.length; index++) {
    final char = raw[index];
    if (char != '\\' || index + 1 >= raw.length) {
      out.write(char);
      continue;
    }
    final next = raw[++index];
    switch (next) {
      case 'n':
        out.write('\n');
      case 'r':
        out.write('\r');
      case 't':
        out.write('\t');
      case 'b':
        out.write('\b');
      case 'f':
        out.write('\f');
      case 'v':
        out.write('\v');
      case 'x':
        if (index + 2 < raw.length) {
          final code = int.tryParse(
            raw.substring(index + 1, index + 3),
            radix: 16,
          );
          if (code != null) {
            out.writeCharCode(code);
            index += 2;
            continue;
          }
        }
        out.write('x');
      case 'u':
        if (index + 4 < raw.length) {
          final code = int.tryParse(
            raw.substring(index + 1, index + 5),
            radix: 16,
          );
          if (code != null) {
            out.writeCharCode(code);
            index += 4;
            continue;
          }
        }
        out.write('u');
      default:
        out.write(next);
    }
  }
  return out.toString();
}
