import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Repositori rilis publik yang dipakai pengecekan pembaruan.
const String updateRepository = 'oswaldvalois/sonora-extention';
const String updateReleaseApi =
    'https://api.github.com/repos/$updateRepository/releases/latest';

/// Versi aplikasi dalam bentuk terurai.
class AppVersion implements Comparable<AppVersion> {
  const AppVersion(this.major, this.minor, this.patch, [this.build = 0]);

  final int major;
  final int minor;
  final int patch;
  final int build;

  static final RegExp _pattern = RegExp(r'^v?(\d+)\.(\d+)\.(\d+)(?:\+(\d+))?$');

  /// Menerima `1.3.1`, `v1.3.1`, atau `v1.3.1+5`. Mengembalikan null bila
  /// bentuknya tidak dikenali.
  static AppVersion? tryParse(String raw) {
    final value = raw.trim();
    final match = _pattern.firstMatch(value);
    if (match == null) return null;
    return AppVersion(
      int.parse(match.group(1)!),
      int.parse(match.group(2)!),
      int.parse(match.group(3)!),
      match.group(4) == null ? 0 : int.parse(match.group(4)!),
    );
  }

  @override
  int compareTo(AppVersion other) {
    for (final (a, b) in [
      (major, other.major),
      (minor, other.minor),
      (patch, other.patch),
      (build, other.build),
    ]) {
      if (a != b) return a.compareTo(b);
    }
    return 0;
  }

  bool isNewerThan(AppVersion other) => compareTo(other) > 0;

  @override
  bool operator ==(Object other) =>
      other is AppVersion && compareTo(other) == 0;

  @override
  int get hashCode => Object.hash(major, minor, patch, build);

  @override
  String toString() => '$major.$minor.$patch${build > 0 ? '+$build' : ''}';
}

/// Versi dan ABI perangkat yang sedang menjalankan aplikasi.
class InstalledApp {
  const InstalledApp({required this.version, required this.abi});

  final AppVersion version;
  final String abi;
}

class UpdateInfo {
  const UpdateInfo({
    required this.version,
    required this.tag,
    required this.apkUrl,
    required this.apkSize,
    required this.notes,
    required this.publishedAt,
  });

  final AppVersion version;
  final String tag;
  final String apkUrl;
  final int apkSize;
  final String notes;
  final DateTime? publishedAt;
}

class UpdateException implements Exception {
  const UpdateException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Membaca versi terpasang, mengecek GitHub Releases, mengunduh APK, lalu
/// menyerahkannya ke installer Android.
class UpdateService {
  UpdateService({HttpClient? client, MethodChannel? channel})
    : _client = client ?? (HttpClient()..connectionTimeout = const Duration(seconds: 20)),
      _channel = channel ?? const MethodChannel('id.sonora.sonora/updates');

  final HttpClient _client;
  final MethodChannel _channel;

  Future<InstalledApp> installedApp() async {
    try {
      final info = await _channel.invokeMapMethod<String, Object?>('version');
      final name = info?['versionName'] as String? ?? '0.0.0';
      final code = (info?['versionCode'] as num?)?.toInt() ?? 0;
      final abi = info?['abi'] as String? ?? '';
      final parsed = AppVersion.tryParse(name);
      return InstalledApp(
        version: parsed == null
            ? AppVersion(0, 0, 0, code)
            : AppVersion(parsed.major, parsed.minor, parsed.patch, code),
        abi: abi,
      );
    } on PlatformException catch (error) {
      throw UpdateException(
        'The installed version could not be read (${error.message}).',
      );
    } on MissingPluginException {
      throw const UpdateException(
        'Update checks are not available on this platform.',
      );
    }
  }

  Future<UpdateInfo?> checkForUpdate(
    AppVersion current, {
    required String abi,
  }) async {
    final request = await _open(updateReleaseApi);
    final response = await request.close();
    if (response.statusCode == 404) {
      throw const UpdateException(
        'No release has been published for this app yet.',
      );
    }
    if (response.statusCode == 403) {
      throw const UpdateException(
        'GitHub is rate-limiting update checks. Try again later.',
      );
    }
    if (response.statusCode != 200) {
      throw UpdateException(
        'Update check failed (HTTP ${response.statusCode}).',
      );
    }
    final body = await utf8.decodeStream(response);
    final decoded = jsonDecode(body);
    if (decoded is! Map<String, dynamic>) {
      throw const UpdateException('The release information could not be read.');
    }
    final tag = decoded['tag_name'] as String? ?? '';
    final version = AppVersion.tryParse(tag);
    if (version == null) {
      throw const UpdateException('The release tag is not a valid version.');
    }
    if (!version.isNewerThan(current)) return null;

    final assets = decoded['assets'];
    final token = _abiToken(abi);
    Map<String, dynamic>? apk;
    if (assets is List) {
      for (final asset in assets) {
        if (asset is! Map) continue;
        final name = (asset['name'] as String? ?? '').toLowerCase();
        if (!name.endsWith('.apk')) continue;
        if (token != null && name.contains(token)) {
          apk = Map<String, dynamic>.from(asset);
          break;
        }
        if (token == null && name.contains('universal')) {
          apk = Map<String, dynamic>.from(asset);
          break;
        }
      }
    }
    final url = apk?['browser_download_url'] as String?;
    if (url == null || url.isEmpty) {
      throw const UpdateException(
        'This release has no APK for this device. Publish split APKs.',
      );
    }
    return UpdateInfo(
      version: version,
      tag: tag,
      apkUrl: url,
      apkSize: (apk?['size'] as num?)?.toInt() ?? 0,
      notes: (decoded['body'] as String? ?? '').trim(),
      publishedAt: DateTime.tryParse(decoded['published_at'] as String? ?? ''),
    );
  }

  static String? _abiToken(String abi) {
    final value = abi.toLowerCase();
    if (value.contains('arm64')) return 'arm64';
    if (value.contains('armeabi') || value == 'arm') return 'armeabi';
    if (value.contains('x86_64')) return 'x86_64';
    return null;
  }

  Future<File> download(
    UpdateInfo info, {
    void Function(int received, int total)? onProgress,
  }) async {
    final root = await getTemporaryDirectory();
    final dir = Directory(p.join(root.path, 'updates'));
    if (!dir.existsSync()) dir.createSync(recursive: true);
    final file = File(p.join(dir.path, 'sonora-${info.version}.apk'));
    if (file.existsSync()) file.deleteSync();

    final request = await _open(info.apkUrl);
    final response = await request.close();
    if (response.statusCode != 200) {
      throw UpdateException('Download failed (HTTP ${response.statusCode}).');
    }
    final total = response.contentLength > 0
        ? response.contentLength
        : info.apkSize;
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
      throw const UpdateException('The downloaded APK is empty.');
    }
    if (total > 0 && file.lengthSync() != total) {
      file.deleteSync();
      throw const UpdateException('The downloaded APK is incomplete.');
    }
    return file;
  }

  Future<void> install(File file) async {
    try {
      await _channel.invokeMethod<bool>('installApk', {'path': file.path});
    } on PlatformException catch (error) {
      throw UpdateException(
        'The installer could not be opened (${error.message}).',
      );
    }
  }

  Future<HttpClientRequest> _open(String url) async {
    try {
      final request = await _client
          .getUrl(Uri.parse(url))
          .timeout(const Duration(seconds: 25));
      request.headers
        ..set(HttpHeaders.userAgentHeader, 'SONORA-Android-Updater')
        ..set(HttpHeaders.acceptHeader, 'application/vnd.github+json');
      return request;
    } on TimeoutException {
      throw const UpdateException(
        'GitHub took too long to respond. Check your connection.',
      );
    } on SocketException {
      throw const UpdateException(
        'No internet connection. Connect and try again.',
      );
    } on HttpException {
      throw const UpdateException('The update server could not be reached.');
    }
  }

  void close() => _client.close(force: true);
}
