import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

import 'database.dart';
import 'models.dart';

/// Repository media lokal: impor, pencarian, penandaan, dan penghapusan record.
class MediaRepository {
  MediaRepository(
    this._db, {
    DateTime Function()? clock,
    String Function()? idGenerator,
  }) : _clock = clock ?? DateTime.now,
       _newId = idGenerator ?? (() => const Uuid().v4());

  final SonoraDatabase _db;
  final DateTime Function() _clock;
  final String Function() _newId;

  static const _audioExtensions = {
    '.mp3',
    '.m4a',
    '.aac',
    '.wav',
    '.flac',
    '.ogg',
    '.opus',
  };
  static const _videoExtensions = {'.mp4', '.m4v', '.mkv', '.webm', '.3gp'};

  /// Mengimpor sekumpulan calon media dan mengembalikan ringkasan per berkas.
  ///
  /// Duplikat dikenali dari URI yang sama atau kombinasi nama berkas dan ukuran
  /// yang sama, sehingga pemilihan ulang berkas yang sama tidak menambah baris.
  Future<ImportReport> importDrafts(List<MediaDraft> drafts) async {
    final outcomes = <ImportOutcome>[];
    for (final draft in drafts) {
      final rejection = _validate(draft);
      if (rejection != null) {
        outcomes.add(
          ImportOutcome(draft, ImportStatus.rejected, reason: rejection),
        );
        continue;
      }
      final duplicate = await _findDuplicate(draft);
      if (duplicate != null) {
        outcomes.add(
          ImportOutcome(
            draft,
            ImportStatus.duplicate,
            reason: 'This media is already in your library.',
          ),
        );
        continue;
      }
      await _db
          .into(_db.mediaItems)
          .insert(
            MediaItemsCompanion.insert(
              id: _newId(),
              uri: draft.uri.trim(),
              fileName: draft.fileName.trim(),
              mediaType: draft.mediaType.value,
              title: _titleFor(draft),
              artist: Value(_emptyToNull(draft.artist)),
              album: Value(_emptyToNull(draft.album)),
              durationMs: Value(draft.durationMs),
              artworkPath: Value(_emptyToNull(draft.artworkPath)),
              mimeType: Value(_emptyToNull(draft.mimeType)),
              fileSizeBytes: Value(draft.fileSizeBytes),
              dateAdded: _clock().millisecondsSinceEpoch,
            ),
          );
      outcomes.add(ImportOutcome(draft, ImportStatus.imported));
    }
    return ImportReport(List.unmodifiable(outcomes));
  }

  Future<List<MediaRow>> all({MediaType? type, String? source}) async {
    final query = _db.select(_db.mediaItems);
    if (type != null) {
      query.where((t) => t.mediaType.equals(type.value));
    }
    if (source != null) {
      query.where((t) => t.source.equals(source));
    }
    query.orderBy([(t) => OrderingTerm.desc(t.dateAdded)]);
    return query.get();
  }

  /// Pencarian lokal tanpa internet: judul, artis, album, dan nama berkas.
  Future<List<MediaRow>> search(String query, {MediaType? type}) async {
    final normalized = query.trim().toLowerCase();
    final statement = _db.select(_db.mediaItems);
    if (type != null) {
      statement.where((t) => t.mediaType.equals(type.value));
    }
    if (normalized.isNotEmpty) {
      final pattern = '%${_escapeLike(normalized)}%';
      statement.where(
        (t) =>
            t.title.lower().like(pattern) |
            t.fileName.lower().like(pattern) |
            t.artist.lower().like(pattern) |
            t.album.lower().like(pattern),
      );
    }
    statement.orderBy([(t) => OrderingTerm.desc(t.dateAdded)]);
    return statement.get();
  }

  Future<MediaRow?> byId(String id) => (_db.select(
    _db.mediaItems,
  )..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<MediaRow?> byExternalId(String source, String externalId) =>
      (_db.select(_db.mediaItems)..where(
            (t) => t.source.equals(source) & t.externalId.equals(externalId),
          ))
          .getSingleOrNull();

  /// Menyimpan track katalog sebagai media remote bila belum ada.
  ///
  /// ID stabil `jamendo-<externalId>` supaya playlist/antrean tetap menunjuk
  /// baris yang sama ketika track diunduh kemudian.
  Future<MediaRow> ensureRemote(RemoteMediaDraft draft) async {
    final existing = await byExternalId('jamendo', draft.externalId);
    if (existing != null) return existing;
    final id = 'jamendo-${draft.externalId}';
    await _db
        .into(_db.mediaItems)
        .insert(
          MediaItemsCompanion.insert(
            id: id,
            uri: 'jamendo://${draft.externalId}',
            fileName: '${draft.externalId}.mp3',
            mediaType: MediaType.audio.value,
            title: draft.title,
            artist: Value(_emptyToNull(draft.artist)),
            album: Value(_emptyToNull(draft.album)),
            durationMs: Value(draft.durationMs),
            fileSizeBytes: const Value(0),
            dateAdded: _clock().millisecondsSinceEpoch,
            source: const Value('jamendo'),
            externalId: Value(draft.externalId),
            streamUrl: Value(draft.streamUrl),
            artworkUrl: Value(_emptyToNull(draft.artworkUrl)),
            licenseUrl: Value(_emptyToNull(draft.licenseUrl)),
          ),
        );
    return (await byId(id))!;
  }

  /// Menjadikan track unduhan sebagai media lokal.
  Future<void> markDownloaded(
    String id, {
    required String uri,
    required int fileSizeBytes,
    String? artworkPath,
  }) async {
    await (_db.update(_db.mediaItems)..where((t) => t.id.equals(id))).write(
      MediaItemsCompanion(
        uri: Value(uri),
        source: const Value('local'),
        streamUrl: const Value(null),
        fileSizeBytes: Value(fileSizeBytes),
        artworkPath: Value(artworkPath),
        availability: const Value('available'),
      ),
    );
  }

  /// Menandai media yang berkasnya tidak lagi dapat diakses.
  Future<void> markUnavailable(String id) async {
    await (_db.update(_db.mediaItems)..where((t) => t.id.equals(id))).write(
      const MediaItemsCompanion(availability: Value('unavailable')),
    );
  }

  /// Mencatat pemutaran untuk riwayat "Recently Played".
  Future<void> markPlayed(String id) async {
    final row = await byId(id);
    if (row == null) return;
    await (_db.update(_db.mediaItems)..where((t) => t.id.equals(id))).write(
      MediaItemsCompanion(
        lastPlayedAt: Value(_clock().millisecondsSinceEpoch),
        playCount: Value(row.playCount + 1),
      ),
    );
  }

  /// Menghapus record aplikasi saja; berkas asli tidak disentuh (PRD 6.1).
  Future<int> removeFromLibrary(String id) =>
      (_db.delete(_db.mediaItems)..where((t) => t.id.equals(id))).go();

  Future<int> removeUnavailable() => (_db.delete(
    _db.mediaItems,
  )..where((t) => t.availability.equals('unavailable'))).go();

  String? _validate(MediaDraft draft) {
    if (draft.uri.trim().isEmpty) return 'Media URI is empty.';
    if (draft.fileName.trim().isEmpty) return 'File name is empty.';
    final extension = p.extension(draft.fileName).toLowerCase();
    final allowed = draft.mediaType == MediaType.audio
        ? _audioExtensions
        : _videoExtensions;
    if (!allowed.contains(extension)) {
      final label = extension.isEmpty ? 'no extension' : extension;
      return 'Format $label is not supported for media '
          '${draft.mediaType.value}.';
    }
    final mime = draft.mimeType?.trim().toLowerCase();
    if (mime != null && mime.isNotEmpty) {
      final expectedPrefix = '${draft.mediaType.value}/';
      final looksLikeMedia =
          mime.startsWith('audio/') || mime.startsWith('video/');
      if (!looksLikeMedia || !mime.startsWith(expectedPrefix)) {
        return 'MIME type does not match the media type.';
      }
    }
    final duration = draft.durationMs;
    if (duration != null && duration < 0) return 'Media duration is invalid.';
    final size = draft.fileSizeBytes;
    if (size != null && size < 0) return 'File size is invalid.';
    return null;
  }

  Future<MediaRow?> _findDuplicate(MediaDraft draft) async {
    final byUri = await (_db.select(
      _db.mediaItems,
    )..where((t) => t.uri.equals(draft.uri.trim()))).getSingleOrNull();
    if (byUri != null) return byUri;

    final size = draft.fileSizeBytes;
    if (size == null) return null;

    // Nama berkas saja tidak cukup: berkas yang sama sering diimpor ulang
    // dengan nama berbeda ("lagu.mp3" lalu "lagu (1).mp3"), dan dua berkas
    // berbeda bisa kebetulan bernama dan berukuran sama. Karena itu isi
    // berkas dibandingkan lewat SHA-256, tetapi hanya terhadap baris yang
    // ukurannya sama supaya pembacaan tetap sedikit.
    final kandidat = await (_db.select(
      _db.mediaItems,
    )..where((t) => t.fileSizeBytes.equals(size))).get();

    final hashBaru = _hashFile(draft.uri);
    for (final row in kandidat) {
      final hashLama = _hashFile(row.uri);
      if (hashBaru != null && hashLama != null) {
        if (hashBaru == hashLama) return row;
        continue;
      }
      // Salah satu berkas tidak dapat dibaca (misalnya salinan sudah hilang).
      // Dalam keadaan itu nama berkas dipakai sebagai cadangan, agar impor
      // ulang berkas yang hilang tetap mungkin ketika namanya berbeda.
      if (row.fileName.trim() == draft.fileName.trim()) return row;
    }
    return null;
  }

  /// SHA-256 isi berkas, atau null bila berkas tidak dapat dibaca.
  ///
  /// Dibaca bertahap 64 KB supaya berkas video besar tidak dimuat sekaligus,
  /// dan sengaja sinkron: impor juga dijalankan di zona FakeAsync pada widget
  /// test, tempat IO asinkron menggantung.
  String? _hashFile(String path) {
    if (path.isEmpty) return null;
    final file = File(path);
    if (!file.existsSync()) return null;
    RandomAccessFile? handle;
    try {
      final sink = _DigestSink();
      final input = sha256.startChunkedConversion(sink);
      handle = file.openSync();
      final buffer = Uint8List(64 * 1024);
      while (true) {
        final read = handle.readIntoSync(buffer);
        if (read <= 0) break;
        input.add(read == buffer.length ? buffer : buffer.sublist(0, read));
      }
      input.close();
      return sink.value?.toString();
    } on FileSystemException {
      return null;
    } finally {
      handle?.closeSync();
    }
  }

  String _titleFor(MediaDraft draft) {
    final title = draft.title?.trim() ?? '';
    if (title.isNotEmpty) return title;
    final base = p.basenameWithoutExtension(draft.fileName.trim());
    return base.isEmpty ? draft.fileName.trim() : base;
  }

  static String? _emptyToNull(String? value) {
    final trimmed = value?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }

  static String _escapeLike(String value) => value
      .replaceAll('\\', '\\\\')
      .replaceAll('%', '\\%')
      .replaceAll('_', '\\_');
}

/// Repository playlist dengan operasi transaksional.
class PlaylistRepository {
  PlaylistRepository(
    this._db, {
    DateTime Function()? clock,
    String Function()? idGenerator,
  }) : _clock = clock ?? DateTime.now,
       _newId = idGenerator ?? (() => const Uuid().v4());

  final SonoraDatabase _db;
  final DateTime Function() _clock;
  final String Function() _newId;

  static const maxNameLength = 80;

  Future<List<PlaylistSummary>> summaries() async {
    final playlists = await (_db.select(
      _db.playlists,
    )..orderBy([(t) => OrderingTerm.desc(t.updatedAt)])).get();
    final counts = await _db
        .customSelect(
          'SELECT playlist_id AS pid, COUNT(*) AS total '
          'FROM playlist_items GROUP BY playlist_id',
        )
        .get();
    final totals = {
      for (final row in counts) row.read<String>('pid'): row.read<int>('total'),
    };
    return [
      for (final playlist in playlists)
        PlaylistSummary(
          playlist: playlist,
          trackCount: totals[playlist.id] ?? 0,
        ),
    ];
  }

  Future<PlaylistRow?> byId(String id) => (_db.select(
    _db.playlists,
  )..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<PlaylistRow> create(String name, {String? description}) async {
    final normalized = _validatedName(name);
    final now = _clock().millisecondsSinceEpoch;
    final row = PlaylistsCompanion.insert(
      id: _newId(),
      name: normalized,
      description: Value(
        description?.trim().isEmpty ?? true ? null : description!.trim(),
      ),
      createdAt: now,
      updatedAt: now,
    );
    await _db.into(_db.playlists).insert(row);
    return (await byId(row.id.value))!;
  }

  /// Membuat playlist sekaligus mengisi lagu dalam satu transaksi.
  ///
  /// Dipakai impor tautan agar playlist tidak pernah tersimpan setengah jadi
  /// ketika salah satu lagu hilang dari library di tengah proses.
  Future<PlaylistRow> createWithTracks(
    String name,
    List<String> mediaIds,
  ) async {
    final normalized = _validatedName(name);
    final unique = <String>[];
    for (final mediaId in mediaIds) {
      if (!unique.contains(mediaId)) unique.add(mediaId);
    }
    if (unique.isEmpty) {
      throw SonoraDataException('No songs were provided for the playlist.');
    }
    return _db.transaction(() async {
      final rows = await (_db.select(
        _db.mediaItems,
      )..where((t) => t.id.isIn(unique))).get();
      final found = {for (final row in rows) row.id};
      if (found.length != unique.length) {
        throw SonoraDataException('Some songs were not found in the library.');
      }
      final id = _newId();
      final now = _clock().millisecondsSinceEpoch;
      await _db
          .into(_db.playlists)
          .insert(
            PlaylistsCompanion.insert(
              id: id,
              name: normalized,
              createdAt: now,
              updatedAt: now,
            ),
          );
      for (var index = 0; index < unique.length; index++) {
        await _db
            .into(_db.playlistItems)
            .insert(
              PlaylistItemsCompanion.insert(
                id: _newId(),
                playlistId: id,
                mediaId: unique[index],
                position: index,
                addedAt: now,
              ),
            );
      }
      return (await byId(id))!;
    });
  }

  Future<void> rename(String id, String name) async {
    final normalized = _validatedName(name);
    final affected =
        await (_db.update(_db.playlists)..where((t) => t.id.equals(id))).write(
          PlaylistsCompanion(
            name: Value(normalized),
            updatedAt: Value(_clock().millisecondsSinceEpoch),
          ),
        );
    if (affected == 0) {
      throw SonoraDataException('Playlist not found.');
    }
  }

  /// Menghapus playlist beserta isinya; media sumber tetap ada (PRD 6.4).
  Future<void> delete(String id) async {
    await (_db.delete(_db.playlists)..where((t) => t.id.equals(id))).go();
  }

  Future<void> addTrack(String playlistId, String mediaId) async {
    await _db.transaction(() async {
      final playlist = await byId(playlistId);
      if (playlist == null) {
        throw SonoraDataException('Playlist not found.');
      }
      final media = await (_db.select(
        _db.mediaItems,
      )..where((t) => t.id.equals(mediaId))).getSingleOrNull();
      if (media == null) {
        throw SonoraDataException('Media not found in the library.');
      }
      final existing =
          await (_db.select(_db.playlistItems)..where(
                (t) =>
                    t.playlistId.equals(playlistId) & t.mediaId.equals(mediaId),
              ))
              .getSingleOrNull();
      if (existing != null) {
        throw SonoraDataException('This song is already in the playlist.');
      }
      final nextPosition = await _nextPosition(playlistId);
      await _db
          .into(_db.playlistItems)
          .insert(
            PlaylistItemsCompanion.insert(
              id: _newId(),
              playlistId: playlistId,
              mediaId: mediaId,
              position: nextPosition,
              addedAt: _clock().millisecondsSinceEpoch,
            ),
          );
      await _touch(playlistId);
    });
  }

  Future<void> removeTrack(String playlistId, String mediaId) async {
    await _db.transaction(() async {
      await (_db.delete(_db.playlistItems)..where(
            (t) => t.playlistId.equals(playlistId) & t.mediaId.equals(mediaId),
          ))
          .go();
      await _renumber(playlistId);
      await _touch(playlistId);
    });
  }

  Future<void> reorder(String playlistId, int oldIndex, int newIndex) async {
    await _db.transaction(() async {
      final rows = await _orderedItems(playlistId);
      if (oldIndex < 0 || oldIndex >= rows.length) {
        throw SonoraDataException('Track position is invalid.');
      }
      final bounded = newIndex.clamp(0, rows.length - 1);
      if (bounded == oldIndex) return;
      final moved = rows.removeAt(oldIndex);
      rows.insert(bounded, moved);
      await _writePositions(rows);
      await _touch(playlistId);
    });
  }

  Future<List<MediaRow>> tracks(String playlistId) async {
    final rows = await _orderedItems(playlistId);
    if (rows.isEmpty) return const [];
    final ids = rows.map((row) => row.mediaId).toList();
    final media = await (_db.select(
      _db.mediaItems,
    )..where((t) => t.id.isIn(ids))).get();
    final byId = {for (final item in media) item.id: item};
    return [
      for (final id in ids)
        if (byId[id] != null) byId[id]!,
    ];
  }

  Future<List<PlaylistItemRow>> _orderedItems(String playlistId) =>
      (_db.select(_db.playlistItems)
            ..where((t) => t.playlistId.equals(playlistId))
            ..orderBy([(t) => OrderingTerm.asc(t.position)]))
          .get();

  Future<int> _nextPosition(String playlistId) async {
    final row = await _db
        .customSelect(
          'SELECT COALESCE(MAX(position), -1) AS max_position '
          'FROM playlist_items WHERE playlist_id = ?',
          variables: [Variable<String>(playlistId)],
        )
        .getSingle();
    return row.read<int>('max_position') + 1;
  }

  Future<void> _renumber(String playlistId) async {
    final rows = await _orderedItems(playlistId);
    await _writePositions(rows);
  }

  Future<void> _writePositions(List<PlaylistItemRow> rows) async {
    for (var index = 0; index < rows.length; index++) {
      if (rows[index].position == index) continue;
      await (_db.update(_db.playlistItems)
            ..where((t) => t.id.equals(rows[index].id)))
          .write(PlaylistItemsCompanion(position: Value(index)));
    }
  }

  Future<void> _touch(String playlistId) async {
    await (_db.update(
      _db.playlists,
    )..where((t) => t.id.equals(playlistId))).write(
      PlaylistsCompanion(updatedAt: Value(_clock().millisecondsSinceEpoch)),
    );
  }

  String _validatedName(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw SonoraDataException('Playlist name cannot be empty.');
    }
    if (trimmed.length > maxNameLength) {
      throw SonoraDataException(
        'Playlist name must be at most $maxNameLength characters.',
      );
    }
    return trimmed;
  }
}

/// Repository antrean persisten.
class QueueRepository {
  QueueRepository(this._db, {String Function()? idGenerator})
    : _newId = idGenerator ?? (() => const Uuid().v4());

  final SonoraDatabase _db;
  final String Function() _newId;

  Future<List<MediaRow>> items() async {
    final rows = await (_db.select(
      _db.queueItems,
    )..orderBy([(t) => OrderingTerm.asc(t.position)])).get();
    if (rows.isEmpty) return const [];
    final media = await (_db.select(
      _db.mediaItems,
    )..where((t) => t.id.isIn(rows.map((row) => row.mediaId).toList()))).get();
    final byId = {for (final item in media) item.id: item};
    return [
      for (final row in rows)
        if (byId[row.mediaId] != null) byId[row.mediaId]!,
    ];
  }

  /// Menambahkan media ke akhir antrean tanpa mengganti item aktif (PRD 6.3).
  Future<void> enqueue(
    String mediaId, {
    String? sourceType,
    String? sourceId,
  }) async {
    await _db.transaction(() async {
      final media = await (_db.select(
        _db.mediaItems,
      )..where((t) => t.id.equals(mediaId))).getSingleOrNull();
      if (media == null) {
        throw SonoraDataException('Media not found in the library.');
      }
      if (sourceType != null &&
          sourceType != 'library' &&
          sourceType != 'playlist') {
        throw SonoraDataException('Unknown queue source.');
      }
      final nextPosition = await _nextPosition();
      await _db
          .into(_db.queueItems)
          .insert(
            QueueItemsCompanion.insert(
              id: _newId(),
              mediaId: mediaId,
              position: nextPosition,
              sourceType: Value(sourceType),
              sourceId: Value(sourceId),
            ),
          );
    });
  }

  Future<void> removeAt(int position) async {
    await _db.transaction(() async {
      final rows = await _orderedItems();
      if (position < 0 || position >= rows.length) {
        throw SonoraDataException('Queue position is invalid.');
      }
      await (_db.delete(
        _db.queueItems,
      )..where((t) => t.id.equals(rows[position].id))).go();
      await _writePositions(rows..removeAt(position));
    });
  }

  Future<void> reorder(int oldIndex, int newIndex) async {
    await _db.transaction(() async {
      final rows = await _orderedItems();
      if (oldIndex < 0 || oldIndex >= rows.length) {
        throw SonoraDataException('Queue position is invalid.');
      }
      final bounded = newIndex.clamp(0, rows.length - 1);
      if (bounded == oldIndex) return;
      final moved = rows.removeAt(oldIndex);
      rows.insert(bounded, moved);
      await _writePositions(rows);
    });
  }

  Future<void> clear() async {
    await _db.delete(_db.queueItems).go();
  }

  Future<List<QueueRow>> _orderedItems() => (_db.select(
    _db.queueItems,
  )..orderBy([(t) => OrderingTerm.asc(t.position)])).get();

  Future<int> _nextPosition() async {
    final row = await _db
        .customSelect(
          'SELECT COALESCE(MAX(position), -1) AS max_position FROM queue_items',
        )
        .getSingle();
    return row.read<int>('max_position') + 1;
  }

  Future<void> _writePositions(List<QueueRow> rows) async {
    for (var index = 0; index < rows.length; index++) {
      if (rows[index].position == index) continue;
      await (_db.update(_db.queueItems)
            ..where((t) => t.id.equals(rows[index].id)))
          .write(QueueItemsCompanion(position: Value(index)));
    }
  }
}

/// Menyimpan dan memulihkan konteks pemutaran terakhir.
class PlaybackStateRepository {
  PlaybackStateRepository(this._db, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final SonoraDatabase _db;
  final DateTime Function() _clock;

  Future<PlaybackStateRow> read() async {
    final row = await (_db.select(
      _db.playbackStates,
    )..where((t) => t.id.equals(1))).getSingleOrNull();
    if (row != null) return row;
    final now = _clock().millisecondsSinceEpoch;
    await _db
        .into(_db.playbackStates)
        .insert(
          PlaybackStatesCompanion.insert(id: const Value(1), updatedAt: now),
        );
    return (_db.select(
      _db.playbackStates,
    )..where((t) => t.id.equals(1))).getSingle();
  }

  Future<void> save({
    String? currentMediaId,
    int positionMs = 0,
    bool isPlaying = false,
    String repeatMode = 'off',
    bool shuffleEnabled = false,
    double volume = 1,
  }) async {
    if (positionMs < 0) {
      throw SonoraDataException('Playback position is invalid.');
    }
    if (!const {'off', 'one', 'all'}.contains(repeatMode)) {
      throw SonoraDataException('Unknown repeat mode.');
    }
    if (volume < 0 || volume > 1) {
      throw SonoraDataException('Volume must be between 0 and 1.');
    }
    await _db
        .into(_db.playbackStates)
        .insertOnConflictUpdate(
          PlaybackStatesCompanion.insert(
            id: const Value(1),
            currentMediaId: Value(currentMediaId),
            positionMs: Value(positionMs),
            isPlaying: Value(isPlaying),
            repeatMode: Value(repeatMode),
            shuffleEnabled: Value(shuffleEnabled),
            volume: Value(volume),
            updatedAt: _clock().millisecondsSinceEpoch,
          ),
        );
  }
}

/// Preferensi aplikasi berbasis key-value.
class SettingsRepository {
  SettingsRepository(this._db);

  final SonoraDatabase _db;

  Future<String?> read(String key) async {
    final row = await (_db.select(
      _db.appSettings,
    )..where((t) => t.settingKey.equals(key))).getSingleOrNull();
    return row?.settingValue;
  }

  /// Mengembalikan nilai bawaan bila key belum pernah disimpan.
  Future<bool> readBool(String key, {bool fallback = false}) async {
    final value = await read(key);
    if (value == null) return fallback;
    return value == 'true';
  }

  Future<void> write(String key, String value) async {
    final trimmedKey = key.trim();
    if (trimmedKey.isEmpty) {
      throw SonoraDataException('Setting key cannot be empty.');
    }
    await _db
        .into(_db.appSettings)
        .insertOnConflictUpdate(
          AppSettingsCompanion.insert(
            settingKey: trimmedKey,
            settingValue: value,
          ),
        );
  }

  Future<void> writeBool(String key, bool value) =>
      write(key, value ? 'true' : 'false');

  Future<void> remove(String key) => (_db.delete(
    _db.appSettings,
  )..where((t) => t.settingKey.equals(key))).go();
}

/// Kunci pengaturan yang dipakai aplikasi.
abstract final class SettingsKeys {
  static const cyanAccent = 'ui.cyan_accent';
  static const reduceMotion = 'ui.reduce_motion';
  static const repeatMode = 'playback.repeat_mode';
  static const shuffle = 'playback.shuffle';
  static const volume = 'playback.volume';
  static const favorites = 'library.favorites';
  static const jamendoClientId = 'catalog.jamendo_client_id';
}

/// Penampung satu digest dari konversi bertahap `sha256`.
class _DigestSink implements Sink<Digest> {
  Digest? value;

  @override
  void add(Digest data) => value = data;

  @override
  void close() {}
}
