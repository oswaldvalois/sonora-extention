import 'dart:math' as math;

import '../media/media_item.dart';
import 'link_playlist.dart';

/// Satu baris hasil pencocokan antara lagu dari tautan dan library lokal.
class LinkMatch {
  const LinkMatch({required this.remote, this.song, this.score = 0});

  final RemoteTrack remote;
  final MediaItem? song;
  final double score;

  bool get matched => song != null;
}

/// Mencocokkan judul/artis dari tautan dengan lagu yang sudah diimpor.
///
/// Pencocokan sengaja konservatif: judul harus sama atau hampir sama, dan lagu
/// berjudul sangat pendek hanya diterima bila artisnya juga cocok. Hasil tetap
/// dapat dicentang/dilepas pengguna sebelum playlist dibuat.
class LinkMatcher {
  const LinkMatcher({this.threshold = 0.74});

  final double threshold;

  List<LinkMatch> match(List<RemoteTrack> remote, List<MediaItem> library) {
    final songs = [
      for (final item in library)
        if (item.kind == MediaKind.audio) item,
    ];
    return [for (final track in remote) _bestMatch(track, songs)];
  }

  LinkMatch _bestMatch(RemoteTrack remote, List<MediaItem> songs) {
    final candidates = _candidates(remote);
    MediaItem? best;
    var bestScore = 0.0;
    var bestArtist = false;
    for (final song in songs) {
      final score = _score(song, remote, candidates);
      if (score < threshold) continue;
      final artist = _artistMatches(song, remote);
      if (score > bestScore + 1e-9 ||
          (score > bestScore - 1e-9 && artist && !bestArtist)) {
        best = song;
        bestScore = score;
        bestArtist = artist;
      }
    }
    return LinkMatch(remote: remote, song: best, score: bestScore);
  }

  List<String> _candidates(RemoteTrack track) {
    final out = <String>{};
    final full = normalizeForMatch(track.title);
    if (full.isNotEmpty) out.add(full);
    final combined = normalizeForMatch('${track.title} ${track.artist}');
    if (combined.isNotEmpty) out.add(combined);
    final artist = normalizeForMatch(track.artist);
    if (artist.isNotEmpty) {
      final stripped = normalizeForMatch(
        track.title.replaceAll(
          RegExp(RegExp.escape(track.artist), caseSensitive: false),
          ' ',
        ),
      );
      if (stripped.isNotEmpty) out.add(stripped);
    }
    for (final separator in const [' - ', ' – ', ' — ', ' | ', ' // ', ' : ']) {
      if (!track.title.contains(separator)) continue;
      for (final part in track.title.split(separator)) {
        final normalized = normalizeForMatch(part);
        if (normalized.isNotEmpty) out.add(normalized);
      }
    }
    return out.toList(growable: false);
  }

  double _score(MediaItem song, RemoteTrack remote, List<String> candidates) {
    final title = normalizeForMatch(song.title);
    if (title.isEmpty) return 0;
    final artist = normalizeForMatch(song.artist);
    var best = 0.0;
    for (final candidate in candidates) {
      if (candidate.isEmpty) continue;
      if (candidate == title) {
        best = math.max(best, 1);
        continue;
      }
      if (_containsPhrase(candidate, title) ||
          _containsPhrase(title, candidate)) {
        best = math.max(best, 0.84);
        continue;
      }
      final similarity = _jaccard(candidate, title);
      if (similarity >= 0.6) {
        best = math.max(best, 0.55 + 0.35 * similarity);
      }
    }
    final artistMatch = _artistMatches(song, remote);
    if (artistMatch) best = math.min(1, best + 0.08);
    // Judul pendek mudah bertabrakan; tanpa bukti artis, turunkan skor.
    if (title.length <= 5 && artist.isNotEmpty && !artistMatch) best *= 0.65;
    return best;
  }

  bool _artistMatches(MediaItem song, RemoteTrack remote) {
    final artist = normalizeForMatch(song.artist);
    if (artist.isEmpty) return false;
    final remoteTokens = normalizeForMatch('${remote.title} ${remote.artist}')
        .split(' ')
        .toSet();
    final artistTokens = artist.split(' ');
    return artistTokens.isNotEmpty && artistTokens.every(remoteTokens.contains);
  }
}

/// Normalisasi untuk pencocokan: huruf kecil, tanpa diakritik, tanpa bagian
/// dalam kurung, tanpa kata promosi, dan hanya huruf/angka.
String normalizeForMatch(String input) {
  var text = input.toLowerCase();
  text = text.replaceAll(RegExp(r'\([^)]*\)|\[[^\]]*\]'), ' ');
  text = text.replaceAll(RegExp(r'\b(feat\.?|ft\.?|featuring)\b.*$'), ' ');
  text = text.replaceAll('&', ' and ');
  final buffer = StringBuffer();
  for (final rune in text.runes) {
    final char = String.fromCharCode(rune);
    buffer.write(_diacritics[char] ?? char);
  }
  text = buffer.toString();
  text = text.replaceAll(RegExp(r'[^a-z0-9]+'), ' ');
  final tokens = <String>[];
  for (final token in text.split(' ')) {
    if (token.isEmpty || _promoWords.contains(token)) continue;
    tokens.add(token);
  }
  return tokens.join(' ');
}

const _diacritics = <String, String>{
  'à': 'a',
  'á': 'a',
  'â': 'a',
  'ã': 'a',
  'ä': 'a',
  'å': 'a',
  'è': 'e',
  'é': 'e',
  'ê': 'e',
  'ë': 'e',
  'ì': 'i',
  'í': 'i',
  'î': 'i',
  'ï': 'i',
  'ò': 'o',
  'ó': 'o',
  'ô': 'o',
  'õ': 'o',
  'ö': 'o',
  'ø': 'o',
  'ù': 'u',
  'ú': 'u',
  'û': 'u',
  'ü': 'u',
  'ñ': 'n',
  'ç': 'c',
  'ß': 'ss',
  'æ': 'ae',
  'œ': 'oe',
};

const _promoWords = <String>{
  'official',
  'video',
  'oficial',
  'audio',
  'lyric',
  'lyrics',
  'visualizer',
  'performance',
  'mv',
  'hd',
  'hq',
  '4k',
  'remaster',
  'remastered',
  'explicit',
};

bool _containsPhrase(String haystack, String needle) {
  if (needle.length < 4) return false;
  final pattern = RegExp('(^| )${RegExp.escape(needle)}( |\$)');
  return pattern.hasMatch(haystack);
}

double _jaccard(String a, String b) {
  final left = a.split(' ').where((token) => token.isNotEmpty).toSet();
  final right = b.split(' ').where((token) => token.isNotEmpty).toSet();
  if (left.isEmpty || right.isEmpty) return 0;
  final intersection = left.intersection(right).length;
  final union = left.union(right).length;
  return union == 0 ? 0 : intersection / union;
}
