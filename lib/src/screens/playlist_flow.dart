import 'package:flutter/material.dart';

import '../app_state.dart';
import '../artwork.dart';
import '../media/media_item.dart';
import '../theme.dart';
import '../widgets/aurora.dart';
import '../widgets/shared.dart';
import 'link_import_screen.dart';

/// Pusat pembuatan playlist: kosong, pilih dari library, atau impor tautan.
Future<void> showCreatePlaylistSheet(BuildContext context) async {
  await showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheetContext) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'New playlist',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 6),
            Text(
              'Start empty, pick from your music, or import a playlist link.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 20),
            _CreateOption(
              icon: Icons.library_music_rounded,
              title: 'Search your music',
              subtitle:
                  'Universal search across titles, artists, and albums in '
                  'your library',
              onTap: () {
                Navigator.pop(sheetContext);
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => SonoraScope(
                      state: SonoraScope.of(context),
                      child: const PlaylistBuilderScreen(),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 10),
            _CreateOption(
              icon: Icons.link_rounded,
              title: 'Import from Spotify or YouTube',
              subtitle:
                  'Reads the track list from the link; audio stays local',
              onTap: () {
                Navigator.pop(sheetContext);
                openLinkImport(context);
              },
            ),
            const SizedBox(height: 10),
            _CreateOption(
              icon: Icons.playlist_add_rounded,
              title: 'Start with an empty playlist',
              subtitle: 'Name it now and add songs later',
              onTap: () {
                Navigator.pop(sheetContext);
                showPlaylistNameDialog(context);
              },
            ),
          ],
        ),
      ),
    ),
  );
}

class _CreateOption extends StatelessWidget {
  const _CreateOption({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: SonoraColors.subtle,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: SonoraColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      SonoraColors.primary.withValues(alpha: .28),
                      SonoraColors.accent.withValues(alpha: .16),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: SonoraColors.primary.withValues(alpha: .3),
                  ),
                ),
                child: Icon(icon, color: SonoraColors.primary, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: SonoraColors.muted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Pencarian universal di seluruh library dengan pemilihan banyak lagu.
class PlaylistBuilderScreen extends StatefulWidget {
  const PlaylistBuilderScreen({super.key});

  @override
  State<PlaylistBuilderScreen> createState() => _PlaylistBuilderScreenState();
}

class _PlaylistBuilderScreenState extends State<PlaylistBuilderScreen> {
  final _search = TextEditingController();
  final _name = TextEditingController(text: 'My playlist');
  final _selected = <String>{};
  String _query = '';
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _search.dispose();
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = SonoraScope.of(context);
    final songs = state.search(_query);
    final allSongs = state.songs;
    final allSelected =
        songs.isNotEmpty && songs.every((song) => _selected.contains(song.id));

    return Scaffold(
      appBar: AppBar(title: const Text('New playlist')),
      body: SafeArea(
        child: allSongs.isEmpty
            ? EmptyLibrary(
                kind: MediaKind.audio,
                onImport: () => runMediaImport(context, MediaKind.audio),
              )
            : Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                    child: LocalSearchField(
                      controller: _search,
                      hint: 'Search your whole library',
                      onChanged: (value) => setState(() => _query = value),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${formatSongCount(songs.length)} · '
                            '${_selected.length} selected',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            setState(() {
                              if (allSelected) {
                                for (final song in songs) {
                                  _selected.remove(song.id);
                                }
                              } else {
                                _selected.addAll(songs.map((song) => song.id));
                              }
                            });
                          },
                          child: Text(allSelected ? 'Clear' : 'Select all'),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: songs.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Text(
                                'No songs match “$_query”.',
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(color: SonoraColors.muted),
                              ),
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                            itemCount: songs.length,
                            itemBuilder: (context, index) {
                              final song = songs[index];
                              final checked = _selected.contains(song.id);
                              return CheckboxListTile(
                                value: checked,
                                onChanged: (value) => setState(() {
                                  if (value == true) {
                                    _selected.add(song.id);
                                  } else {
                                    _selected.remove(song.id);
                                  }
                                }),
                                controlAffinity:
                                    ListTileControlAffinity.trailing,
                                secondary: MediaArtwork.forItem(
                                  song,
                                  dimension: 46,
                                  radius: 12,
                                ),
                                title: Text(
                                  song.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w600),
                                ),
                                subtitle: Text(
                                  '${song.artist}  •  '
                                  '${formatDuration(song.duration)}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              );
                            },
                          ),
                  ),
                  Container(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                    decoration: const BoxDecoration(
                      color: SonoraColors.surface,
                      border: Border(
                        top: BorderSide(color: SonoraColors.border),
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextField(
                          controller: _name,
                          enabled: !_saving,
                          maxLength: 80,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: const InputDecoration(
                            labelText: 'Playlist name',
                            counterText: '',
                          ),
                        ),
                        if (_error != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            _error!,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: SonoraColors.danger),
                          ),
                        ],
                        const SizedBox(height: 10),
                        GradientActionButton(
                          label: _saving
                              ? 'Saving…'
                              : 'Create playlist '
                                    '(${formatSongCount(_selected.length)})',
                          icon: Icons.playlist_add_rounded,
                          animate: !state.reduceMotion,
                          onPressed: _saving ? null : _create,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Future<void> _create() async {
    final state = SonoraScope.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Playlist name cannot be empty.');
      return;
    }
    if (_selected.isEmpty) {
      setState(() => _error = 'Select at least one song.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final error = await state.createPlaylistFromIds(
      name,
      _selected.toList(growable: false),
    );
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _saving = false;
        _error = error;
      });
      return;
    }
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'Playlist “$name” created with '
            '${formatSongCount(_selected.length)}.',
          ),
        ),
      );
    Navigator.of(context).pop();
  }
}

Future<void> showPlaylistNameDialog(
  BuildContext context, {
  Playlist? playlist,
}) async {
  final state = SonoraScope.of(context);
  await showDialog<void>(
    context: context,
    builder: (dialogContext) => _PlaylistNameDialog(
      initialName: playlist?.name ?? '',
      isEditing: playlist != null,
      onSave: (name) => playlist == null
          ? state.createPlaylist(name)
          : state.renamePlaylist(playlist.id, name),
    ),
  );
}

class _PlaylistNameDialog extends StatefulWidget {
  const _PlaylistNameDialog({
    required this.initialName,
    required this.isEditing,
    required this.onSave,
  });

  final String initialName;
  final bool isEditing;
  final Future<String?> Function(String name) onSave;

  @override
  State<_PlaylistNameDialog> createState() => _PlaylistNameDialogState();
}

class _PlaylistNameDialogState extends State<_PlaylistNameDialog> {
  late final TextEditingController controller;
  String? error;
  bool saving = false;

  @override
  void initState() {
    super.initState();
    controller = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (saving) return;
    setState(() {
      saving = true;
      error = null;
    });
    final result = await widget.onSave(controller.text);
    if (!mounted) return;
    if (result != null) {
      setState(() {
        error = result;
        saving = false;
      });
      return;
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.isEditing ? 'Rename playlist' : 'New playlist'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: controller,
            autofocus: true,
            maxLength: 80,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: 'Playlist name',
              hintText: 'For example, Road trip',
              errorText: error,
            ),
            onSubmitted: (_) => save(),
          ),
          const SizedBox(height: 8),
          Text(
            'Playlists are saved on this device.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: saving ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: saving ? null : save,
          child: saving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Save'),
        ),
      ],
    );
  }
}
