import 'package:flutter/material.dart';

import '../app_state.dart';
import '../artwork.dart';
import '../import/link_match.dart';
import '../import/link_playlist.dart';
import '../theme.dart';
import '../widgets/shared.dart';

/// Membuka layar impor playlist dari tautan Spotify/YouTube.
Future<void> openLinkImport(BuildContext context) async {
  final state = SonoraScope.of(context);
  await Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) =>
          SonoraScope(state: state, child: const LinkImportScreen()),
    ),
  );
}

class LinkImportScreen extends StatefulWidget {
  const LinkImportScreen({super.key, this.reader});

  /// Pembaca tautan yang dapat diganti tiruan pada pengujian.
  final LinkPlaylistReader? reader;

  @override
  State<LinkImportScreen> createState() => _LinkImportScreenState();
}

class _LinkImportScreenState extends State<LinkImportScreen> {
  final _link = TextEditingController();
  final _name = TextEditingController();
  final _selected = <String>{};
  bool _loading = false;
  bool _creating = false;
  String? _error;
  String? _createError;
  RemotePlaylist? _result;
  List<LinkMatch> _matches = const [];

  @override
  void dispose() {
    _link.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final link = _link.text.trim();
    if (link.isEmpty) {
      setState(() => _error = 'Tempel tautan Spotify atau YouTube dulu.');
      return;
    }
    final state = SonoraScope.of(context);
    setState(() {
      _loading = true;
      _error = null;
      _createError = null;
      _result = null;
      _matches = const [];
      _selected.clear();
    });
    final reader = widget.reader ?? HttpLinkPlaylistReader();
    try {
      final result = await reader.read(link);
      if (!mounted) return;
      final matches = const LinkMatcher().match(result.tracks, state.songs);
      setState(() {
        _result = result;
        _matches = matches;
        _selected.addAll(
          matches
              .where((match) => match.matched)
              .map((match) => match.song!.id),
        );
        _name.text = _playlistName(result.title);
        if (!matches.any((match) => match.matched)) {
          _error =
              'Tidak ada lagu dari tautan ini yang ada di library. Impor '
              'berkas lagunya dulu, lalu coba lagi.';
        }
      });
    } on LinkImportException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (error) {
      debugPrint('SONORA: tautan gagal dibaca ($error)');
      if (mounted) {
        setState(
          () => _error =
              'Tautan tidak dapat dibaca. Periksa koneksi lalu '
              'coba lagi.',
        );
      }
    } finally {
      if (widget.reader == null) reader.close();
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _create() async {
    final state = SonoraScope.of(context);
    if (_selected.isEmpty) {
      setState(() => _createError = 'Pilih minimal satu lagu yang cocok.');
      return;
    }
    setState(() {
      _creating = true;
      _createError = null;
    });
    final name = _name.text.trim();
    final error = await state.createPlaylistFromIds(
      name,
      _selected.toList(growable: false),
    );
    if (!mounted) return;
    setState(() => _creating = false);
    if (error != null) {
      setState(() => _createError = error);
      return;
    }
    showAppMessage(
      context,
      'Playlist “$name” dibuat dengan ${_selected.length} lagu.',
    );
    Navigator.of(context).pop();
  }

  String _playlistName(String title) {
    final trimmed = title.trim();
    if (trimmed.isEmpty) return 'Playlist impor';
    return trimmed.length > 80 ? trimmed.substring(0, 80) : trimmed;
  }

  @override
  Widget build(BuildContext context) {
    final matched = _matches.where((match) => match.matched).length;
    return Scaffold(
      appBar: AppBar(title: const Text('Impor dari tautan')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            Text(
              'Tempel tautan playlist, album, atau lagu dari Spotify dan '
              'YouTube. SONORA membaca daftar judulnya, lalu mencocokkannya '
              'dengan lagu yang sudah kamu impor.',
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: SonoraColors.muted),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _link,
              enabled: !_loading && !_creating,
              keyboardType: TextInputType.url,
              autocorrect: false,
              enableSuggestions: false,
              minLines: 1,
              maxLines: 2,
              textInputAction: TextInputAction.go,
              onSubmitted: (_) => _loading ? null : _load(),
              decoration: const InputDecoration(
                labelText: 'Tautan',
                hintText: 'https://open.spotify.com/playlist/…',
                prefixIcon: Icon(Icons.link_rounded),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _loading || _creating ? null : _load,
              icon: _loading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.download_rounded),
              label: Text(_loading ? 'Membaca tautan…' : 'Muat daftar lagu'),
            ),
            const SizedBox(height: 12),
            _HintCard(
              icon: Icons.info_outline_rounded,
              text:
                  'Hanya judul dan artis yang dibaca. Audio tidak diunduh dan '
                  'tidak diputar dari internet; pemutaran tetap memakai berkas '
                  'yang sudah ada di library.',
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              _ErrorCard(message: _error!),
            ],
            if (_result != null) ...[
              const SizedBox(height: 24),
              _ResultHeader(
                playlist: _result!,
                matched: matched,
                total: _matches.length,
              ),
              const SizedBox(height: 12),
              if (_matches.isNotEmpty)
                ..._matches.indexed.map(
                  (entry) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _MatchRow(
                      key: ValueKey('match-${entry.$1}'),
                      match: entry.$2,
                      selected:
                          entry.$2.matched &&
                          _selected.contains(entry.$2.song!.id),
                      onChanged: entry.$2.matched
                          ? (value) {
                              setState(() {
                                final id = entry.$2.song!.id;
                                if (value == true) {
                                  _selected.add(id);
                                } else {
                                  _selected.remove(id);
                                }
                              });
                            }
                          : null,
                    ),
                  ),
                ),
              if (matched > 0) ...[
                const SizedBox(height: 16),
                TextField(
                  controller: _name,
                  enabled: !_creating,
                  maxLength: 80,
                  textInputAction: TextInputAction.done,
                  decoration: const InputDecoration(
                    labelText: 'Nama playlist',
                    counterText: '',
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: _creating || _selected.isEmpty ? null : _create,
                  icon: _creating
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.playlist_add_rounded),
                  label: Text(
                    _creating
                        ? 'Menyimpan…'
                        : 'Buat playlist (${_selected.length} lagu)',
                  ),
                ),
                if (_createError != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _createError!,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: SonoraColors.danger),
                  ),
                ],
              ],
              if (matched > 0 && matched < _matches.length) ...[
                const SizedBox(height: 12),
                Text(
                  'Lagu yang tidak cocok tidak bisa dimasukkan ke playlist. '
                  'Impor berkasnya lebih dulu lewat Pustaka.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _ResultHeader extends StatelessWidget {
  const _ResultHeader({
    required this.playlist,
    required this.matched,
    required this.total,
  });

  final RemotePlaylist playlist;
  final int matched;
  final int total;

  @override
  Widget build(BuildContext context) {
    final source = playlist.source == LinkSource.spotify
        ? 'Spotify'
        : 'YouTube';
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              backgroundColor: SonoraColors.primary.withValues(alpha: .14),
              child: Icon(
                playlist.source == LinkSource.spotify
                    ? Icons.album_rounded
                    : Icons.smart_display_rounded,
                color: SonoraColors.primary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    playlist.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$source • $total lagu • $matched cocok',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  if (playlist.note != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      playlist.note!,
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: SonoraColors.warning),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MatchRow extends StatelessWidget {
  const _MatchRow({
    super.key,
    required this.match,
    required this.selected,
    required this.onChanged,
  });

  final LinkMatch match;
  final bool selected;
  final ValueChanged<bool?>? onChanged;

  @override
  Widget build(BuildContext context) {
    final song = match.song;
    return Material(
      color: SonoraColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: SonoraColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: CheckboxListTile(
        value: selected,
        onChanged: onChanged,
        controlAffinity: ListTileControlAffinity.trailing,
        secondary: song == null
            ? const CircleAvatar(
                backgroundColor: SonoraColors.subtle,
                child: Icon(Icons.search_off_rounded, size: 20),
              )
            : MediaArtwork.forItem(song, dimension: 44, radius: 10),
        title: Text(
          match.remote.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        subtitle: Text(
          song == null
              ? 'Belum ada di library'
              : 'Cocok: ${song.title} — ${song.artist}',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: song == null ? SonoraColors.muted : SonoraColors.success,
          ),
        ),
      ),
    );
  }
}

class _HintCard extends StatelessWidget {
  const _HintCard({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: SonoraColors.subtle,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: SonoraColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: SonoraColors.muted),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text, style: Theme.of(context).textTheme.bodySmall),
          ),
        ],
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: SonoraColors.danger.withValues(alpha: .1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: SonoraColors.danger.withValues(alpha: .4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.error_outline_rounded,
            size: 20,
            color: SonoraColors.danger,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: SonoraColors.danger),
            ),
          ),
        ],
      ),
    );
  }
}
