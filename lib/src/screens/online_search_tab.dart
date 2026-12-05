import 'dart:async';

import 'package:flutter/material.dart';

import '../app_state.dart';
import '../catalog/jamendo_catalog.dart';
import '../media/media_item.dart';
import '../theme.dart';
import '../widgets/shared.dart';

/// Tab pencarian katalog Jamendo. Butuh client ID dan koneksi internet.
class OnlineSearchTab extends StatefulWidget {
  const OnlineSearchTab({
    super.key,
    required this.onOpenPlayer,
    this.catalog,
  });

  final VoidCallback onOpenPlayer;

  /// Dapat diganti tiruan pada pengujian.
  final JamendoCatalog? catalog;

  @override
  State<OnlineSearchTab> createState() => _OnlineSearchTabState();
}

class _OnlineSearchTabState extends State<OnlineSearchTab> {
  final _search = TextEditingController();
  late final JamendoCatalog _catalog = widget.catalog ?? JamendoCatalog();
  Timer? _debounce;
  List<JamendoTrack> _tracks = const [];
  String _query = '';
  bool _loading = false;
  bool _searched = false;
  String? _error;
  int _offset = 0;

  static const _limit = 25;

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    if (widget.catalog == null) _catalog.close();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      setState(() {
        _tracks = const [];
        _error = null;
        _searched = false;
        _query = '';
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 650), () {
      if (!mounted) return;
      _searchTracks(trimmed);
    });
  }

  Future<void> _searchTracks(String query, {bool more = false}) async {
    final state = SonoraScope.of(context);
    setState(() {
      _loading = true;
      _error = null;
      _query = query;
      if (!more) {
        _offset = 0;
        _tracks = const [];
      }
    });
    try {
      final nextOffset = more ? _offset : 0;
      final tracks = await _catalog.search(
        clientId: state.jamendoClientId,
        query: query,
        limit: _limit,
        offset: nextOffset,
      );
      if (!mounted) return;
      setState(() {
        _tracks = [..._tracks, ...tracks];
        _offset = nextOffset + tracks.length;
        _searched = true;
      });
    } on CatalogException catch (error) {
      if (!mounted) return;
      setState(() => _error = error.message);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = 'The catalog could not be searched.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<MediaItem> _materialize(JamendoTrack track) {
    final state = SonoraScope.of(context);
    return state.ensureRemoteTrack(track.toDraft());
  }

  Future<void> _play(JamendoTrack track) async {
    try {
      final item = await _materialize(track);
      if (!mounted) return;
      await SonoraScope.of(context).playItem(item);
      widget.onOpenPlayer();
    } on CatalogException catch (error) {
      if (!mounted) return;
      showAppMessage(context, error.message);
    }
  }

  Future<void> _enqueue(JamendoTrack track) async {
    try {
      final item = await _materialize(track);
      if (!mounted) return;
      await SonoraScope.of(context).enqueue(item.id);
    } on CatalogException catch (error) {
      if (!mounted) return;
      showAppMessage(context, error.message);
    }
  }

  Future<void> _addToPlaylist(JamendoTrack track) async {
    try {
      final item = await _materialize(track);
      if (!mounted) return;
      await showAddToPlaylist(context, item);
    } on CatalogException catch (error) {
      if (!mounted) return;
      showAppMessage(context, error.message);
    }
  }

  Future<void> _download(JamendoTrack track) async {
    final item = await showDialog<MediaItem>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _DownloadDialog(track: track),
    );
    if (item != null && mounted) {
      showAppMessage(context, 'Downloaded “${item.title}”.');
    }
  }

  void _showOptions(JamendoTrack track) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(
                track.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              subtitle: Text(
                '${track.artist}${track.album.isEmpty ? '' : ' • ${track.album}'}',
              ),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.play_circle_outline_rounded),
              title: const Text('Play'),
              onTap: () {
                Navigator.pop(sheetContext);
                _play(track);
              },
            ),
            ListTile(
              leading: const Icon(Icons.queue_music_rounded),
              title: const Text('Add to queue'),
              onTap: () {
                Navigator.pop(sheetContext);
                _enqueue(track);
              },
            ),
            ListTile(
              leading: const Icon(Icons.playlist_add_rounded),
              title: const Text('Add to playlist'),
              onTap: () {
                Navigator.pop(sheetContext);
                _addToPlaylist(track);
              },
            ),
            if (track.canDownload)
              ListTile(
                leading: const Icon(Icons.download_rounded),
                title: const Text('Download for offline'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _download(track);
                },
              ),
            if (track.licenseUrl.isNotEmpty || track.shareUrl.isNotEmpty)
              ListTile(
                leading: const Icon(Icons.verified_outlined),
                title: const Text('License & source'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _showLicense(track);
                },
              ),
          ],
        ),
      ),
    );
  }

  void _showLicense(JamendoTrack track) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('License & source'),
        content: SelectableText(
          [
            if (track.licenseUrl.isNotEmpty) 'License: ${track.licenseUrl}',
            if (track.shareUrl.isNotEmpty) 'Source: ${track.shareUrl}',
          ].join('\n\n'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = SonoraScope.of(context);
    if (state.jamendoClientId.trim().isEmpty) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    const Icon(
                      Icons.cloud_outlined,
                      color: SonoraColors.primary,
                      size: 32,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Jamendo catalog',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Online search uses the Jamendo catalog. Add your free '
                      'client ID from developer.jamendo.com in Settings first.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: () => state.setTab(4),
                      icon: const Icon(Icons.tune_rounded),
                      label: const Text('Open settings'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
          child: LocalSearchField(
            controller: _search,
            hint: 'Search Jamendo (needs internet)',
            onChanged: _onChanged,
          ),
        ),
        if (_loading && _tracks.isEmpty)
          const Expanded(
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_error != null)
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.cloud_off_rounded,
                      color: SonoraColors.warning,
                      size: 32,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _error!,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: _query.isEmpty
                          ? null
                          : () => _searchTracks(_query),
                      child: const Text('Try again'),
                    ),
                  ],
                ),
              ),
            ),
          )
        else if (!_searched)
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Search Jamendo for music you can stream or download.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: SonoraColors.muted,
                  ),
                ),
              ),
            ),
          )
        else if (_tracks.isEmpty)
          Expanded(
            child: Center(
              child: Text(
                'No tracks found for “$_query”.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
          )
        else
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
              itemCount: _tracks.length + 1,
              itemBuilder: (context, index) {
                if (index == _tracks.length) {
                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: OutlinedButton(
                      onPressed: _loading ? null : () => _searchTracks(
                        _query,
                        more: true,
                      ),
                      child: Text(
                        _loading ? 'Loading…' : 'Load more',
                      ),
                    ),
                  );
                }
                final track = _tracks[index];
                return ListTile(
                  onTap: () => _showOptions(track),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  leading: _CatalogCover(url: track.imageUrl),
                  title: Text(
                    track.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  subtitle: Row(
                    children: [
                      Flexible(
                        child: Text(
                          '${track.artist}  •  '
                          '${formatDuration(track.durationSeconds)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                      if (track.licenseUrl.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: SonoraColors.primary.withValues(alpha: .12),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'CC',
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: SonoraColors.primary,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 9,
                                ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  trailing: const Icon(
                    Icons.more_vert_rounded,
                    color: SonoraColors.muted,
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}

class _CatalogCover extends StatelessWidget {
  const _CatalogCover({required this.url});
  final String url;

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      width: 52,
      height: 52,
      color: SonoraColors.raised,
      child: const Icon(Icons.music_note_rounded, color: SonoraColors.muted),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: url.isEmpty
          ? fallback
          : Image.network(
              url,
              width: 52,
              height: 52,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => fallback,
              loadingBuilder: (context, child, progress) =>
                  progress == null ? child : fallback,
            ),
    );
  }
}

class _DownloadDialog extends StatefulWidget {
  const _DownloadDialog({required this.track});
  final JamendoTrack track;

  @override
  State<_DownloadDialog> createState() => _DownloadDialogState();
}

class _DownloadDialogState extends State<_DownloadDialog> {
  double _progress = 0;
  int _received = 0;
  int _total = 0;
  String? _error;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _run();
  }

  Future<void> _run() async {
    final state = SonoraScope.of(context);
    try {
      final item = await state.downloadJamendo(
        widget.track,
        onProgress: (received, total) {
          if (!mounted) return;
          setState(() {
            _received = received;
            _total = total;
            _progress = total > 0 ? (received / total).clamp(0, 1) : 0;
          });
        },
      );
      if (!mounted) return;
      Navigator.pop(context, item);
    } on CatalogException catch (error) {
      if (!mounted) return;
      setState(() => _error = error.message);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = 'The download failed.');
    }
  }

  String _mb(int bytes) =>
      '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Download “${widget.track.title}”'),
      content: _error == null
          ? Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LinearProgressIndicator(
                  value: _progress == 0 ? null : _progress,
                ),
                const SizedBox(height: 12),
                Text(
                  _total > 0
                      ? '${_mb(_received)} of ${_mb(_total)}'
                      : 'Starting download…',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            )
          : Text(_error!, style: Theme.of(context).textTheme.bodyMedium),
      actions: _error == null
          ? const []
          : [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close'),
              ),
            ],
    );
  }
}
