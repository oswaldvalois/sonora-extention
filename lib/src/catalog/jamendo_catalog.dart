import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

import '../data/models.dart';

class CatalogException implements Exception {
  const CatalogException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Satu track dari katalog Jamendo.
class JamendoTrack {
  const JamendoTrack({
    required this.id,
    required this.title,
    required this.artist,
    required this.album,
    required this.durationSeconds,
    required this.imageUrl,
    required this.streamUrl,
    required this.downloadUrl,
    required this.licenseUrl,
    required this.shareUrl,
  });

  final String id;
  final String title;
  final String artist;
  final String album;
  final int durationSeconds;
  final String imageUrl;
  final String streamUrl;
  final String downloadUrl;
  final String licenseUrl;
  final String shareUrl;

  bool get canDownload => downloadUrl.isNotEmpty;

  RemoteMediaDraft toDraft() => RemoteMediaDraft(
    externalId: id,
    title: title,
    artist: artist,
    album: album,
    durationMs: durationSeconds * 1000,
    streamUrl: streamUrl,
    artworkUrl: imageUrl,
    licenseUrl: licenseUrl,
  );

  static JamendoTrack? fromJson(Map<String, dynamic> json) {
    final id = json['id']?.toString();
    final title = (json['name'] as String?)?.trim();
    if (id == null || id.isEmpty || title == null || title.isEmpty) return null;
    return JamendoTrack(
      id: id,
      title: title,
      artist: (json['artist_name'] as String? ?? '').trim(),
      album: (json['album_name'] as String? ?? '').trim(),
      durationSeconds: (json['duration'] as num?)?.toInt() ?? 0,
      imageUrl: (json['image'] as String? ?? '').trim(),
      streamUrl: (json['audio'] as String? ?? '').trim(),
      downloadUrl:
          (json['audiodownload_allowed'] == true
              ? json['audiodownload'] as String? ?? ''
              : '')
              .trim(),
      licenseUrl: (json['license_ccurl'] as String? ?? '').trim(),
      shareUrl: (json['shareurl'] as String? ?? '').trim(),
    );
  }
}

/// Klien API Jamendo v3.0.
class JamendoCatalog {
  JamendoCatalog({HttpClient? client})
    : _client =
          client ??
          (HttpClient()..connectionTimeout = const Duration(seconds: 20));

  static const baseUrl = 'https://api.jamendo.com/v3.0';
  static const _userAgent = 'SONORA-Android/1.4';

  final HttpClient _client;

  static List<JamendoTrack> parseTracks(String body) {
    final decoded = jsonDecode(body);
    if (decoded is! Map<String, dynamic>) {
      throw const CatalogException('The catalog response could not be read.');
    }
    final headers = decoded['headers'];
    if (headers is Map && headers['status'] == 'failed') {
      final message = headers['error_message'] as String?;
      throw CatalogException(
        message == null || message.isEmpty
            ? 'Jamendo rejected the request.'
            : 'Jamendo: $message',
      );
    }
    final results = decoded['results'];
    if (results is! List) return const [];
    final tracks = <JamendoTrack>[];
    for (final item in results) {
      if (item is! Map) continue;
      final track = JamendoTrack.fromJson(Map<String, dynamic>.from(item));
      if (track != null && track.streamUrl.isNotEmpty) tracks.add(track);
    }
    return tracks;
  }

  Future<List<JamendoTrack>> search({
    required String clientId,
    required String query,
    int limit = 25,
    int offset = 0,
  }) async {
    final trimmed = clientId.trim();
    if (trimmed.isEmpty) {
      throw const CatalogException(
        'Add your Jamendo client ID in Settings first.',
      );
    }
    final uri = Uri.https('api.jamendo.com', '/v3.0/tracks/', {
      'client_id': trimmed,
      'format': 'json',
      'limit': '$limit',
      'offset': '$offset',
      'search': query.trim(),
      'audioformat': 'mp32',
      'include': 'licenses',
    });
    try {
      final request = await _client
          .getUrl(uri)
          .timeout(const Duration(seconds: 25));
      request.headers.set(HttpHeaders.userAgentHeader, _userAgent);
      final response = await request.close().timeout(
        const Duration(seconds: 25),
      );
      final body = await utf8.decodeStream(response).timeout(
        const Duration(seconds: 25),
      );
      if (response.statusCode != 200) {
        throw CatalogException(
          'Catalog request failed (HTTP ${response.statusCode}).',
        );
      }
      return parseTracks(body);
    } on CatalogException {
      rethrow;
    } on TimeoutException {
      throw const CatalogException(
        'The catalog took too long to respond. Try again.',
      );
    } on SocketException {
      throw const CatalogException(
        'No internet connection. Reconnect to search the catalog.',
      );
    } on HttpException {
      throw const CatalogException('The catalog could not be reached.');
    } on FormatException {
      throw const CatalogException('The catalog response could not be read.');
    }
  }

  Future<File> download(
    JamendoTrack track,
    Directory directory, {
    void Function(int received, int total)? onProgress,
  }) async {
    if (!track.canDownload) {
      throw const CatalogException('This track is not downloadable.');
    }
    if (!directory.existsSync()) directory.createSync(recursive: true);
    final file = File(
      p.join(directory.path, '${const Uuid().v4()}.mp3'),
    );
    final request = await _client.getUrl(Uri.parse(track.downloadUrl));
    request.headers.set(HttpHeaders.userAgentHeader, _userAgent);
    final response = await request.close();
    if (response.statusCode != 200) {
      throw CatalogException(
        'Download failed (HTTP ${response.statusCode}).',
      );
    }
    final total = response.contentLength;
    final sink = file.openWrite();
    var received = 0;
    try {
      await for (final chunk in response) {
        sink.add(chunk);
        received += chunk.length;
        onProgress?.call(received, total);
      }
      await sink.flush();
    } finally {
      await sink.close();
    }
    if (file.lengthSync() == 0) {
      file.deleteSync();
      throw const CatalogException('The downloaded file is empty.');
    }
    return file;
  }

  Future<File?> downloadArtwork(
    JamendoTrack track,
    Directory directory,
  ) async {
    if (track.imageUrl.isEmpty) return null;
    if (!directory.existsSync()) directory.createSync(recursive: true);
    final file = File(p.join(directory.path, '${const Uuid().v4()}.jpg'));
    try {
      final request = await _client.getUrl(Uri.parse(track.imageUrl));
      request.headers.set(HttpHeaders.userAgentHeader, _userAgent);
      final response = await request.close();
      if (response.statusCode != 200) return null;
      final sink = file.openWrite();
      try {
        await response.pipe(sink);
      } finally {
        await sink.close();
      }
      if (file.lengthSync() == 0) {
        file.deleteSync();
        return null;
      }
      return file;
    } on Object {
      try {
        if (file.existsSync()) file.deleteSync();
      } on FileSystemException {
        // Abaikan; artwork hanya pelengkap.
      }
      return null;
    }
  }

  void close() => _client.close(force: true);
}
