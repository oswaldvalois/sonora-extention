import 'package:flutter/material.dart';

import '../app_state.dart';
import '../artwork.dart';
import '../media/media_item.dart';
import '../theme.dart';
import '../widgets/shared.dart';
import 'library_screen.dart';
import 'link_import_screen.dart';

class PlaylistsScreen extends StatelessWidget {
  const PlaylistsScreen({super.key, required this.onOpenPlayer});
  final VoidCallback onOpenPlayer;

  @override
  Widget build(BuildContext context) {
    final state = SonoraScope.of(context);
    return ListView(
      padding: const EdgeInsets.only(bottom: 28),
      children: [
        ScreenHeader(
          title: 'Playlists',
          subtitle: 'Different moods, one collection.',
          action: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: 'Import playlist from link',
                onPressed: () => openLinkImport(context),
                icon: const Icon(Icons.link_rounded),
              ),
              IconButton(
                tooltip: 'Create new playlist',
                onPressed: () => showPlaylistNameDialog(context),
                icon: const Icon(Icons.add_rounded),
              ),
            ],
          ),
        ),
        if (state.playlists.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    const Icon(
                      Icons.queue_music_outlined,
                      color: SonoraColors.primary,
                      size: 28,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'No playlists yet',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Group songs by mood. Playlists are saved on this '
                      'device.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: () => showPlaylistNameDialog(context),
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Create new playlist'),
                    ),
                  ],
                ),
              ),
            ),
          )
        else ...[
          ...state.playlists.map((playlist) {
            final songs = state.songsInPlaylist(playlist.id);
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Card(
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => SonoraScope(
                        state: state,
                        child: PlaylistDetailScreen(
                          playlistId: playlist.id,
                          onOpenPlayer: onOpenPlayer,
                        ),
                      ),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        PlaylistMosaic(songs: songs),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                playlist.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                formatSongCount(songs.length),
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'Open playlist',
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(
                                      color: SonoraColors.primary,
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Options for playlist ${playlist.name}',
                          onPressed: () => _playlistOptions(context, playlist),
                          icon: const Icon(Icons.more_vert_rounded),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: OutlinedButton.icon(
              onPressed: () => showPlaylistNameDialog(context),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Create new playlist'),
            ),
          ),
        ],
      ],
    );
  }

  void _playlistOptions(BuildContext context, Playlist playlist) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(
                playlist.name,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: const Text('Rename playlist'),
              onTap: () {
                Navigator.pop(sheetContext);
                showPlaylistNameDialog(context, playlist: playlist);
              },
            ),
            ListTile(
              leading: const Icon(
                Icons.delete_outline_rounded,
                color: SonoraColors.danger,
              ),
              title: const Text(
                'Delete playlist',
                style: TextStyle(color: SonoraColors.danger),
              ),
              subtitle: const Text('Does not delete media or original files'),
              onTap: () {
                Navigator.pop(sheetContext);
                _confirmDelete(context, playlist);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDelete(BuildContext context, Playlist playlist) {
    final state = SonoraScope.of(context);
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete playlist?'),
        content: Text(
          '“${playlist.name}” will be deleted. Its media stays in your '
          'library, and original files are not deleted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: SonoraColors.danger),
            onPressed: () async {
              Navigator.pop(dialogContext);
              await state.deletePlaylist(playlist.id);
              if (!context.mounted) return;
              showAppMessage(context, 'Playlist deleted.');
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}

class PlaylistMosaic extends StatelessWidget {
  const PlaylistMosaic({
    super.key,
    required this.songs,
    this.dimension = 76,
    this.cornerRadius = 16,
  });
  final List<MediaItem> songs;
  final double dimension;

  /// Lengkung sudut luar. Petak dalam selalu siku, lalu seluruh mosaic
  /// dipotong memakai nilai ini agar sudutnya tidak melewati kartu induk.
  final double cornerRadius;

  Widget _quadrant(int index, double half) => SizedBox(
    width: half,
    height: half,
    child: MediaArtwork.forItem(
      songs[index % songs.length],
      dimension: half,
      radius: 0,
    ),
  );

  @override
  Widget build(BuildContext context) {
    if (songs.isEmpty) {
      return Container(
        width: dimension,
        height: dimension,
        decoration: BoxDecoration(
          color: SonoraColors.raised,
          borderRadius: BorderRadius.circular(cornerRadius),
        ),
        child: const Icon(
          Icons.queue_music_rounded,
          color: SonoraColors.primary,
        ),
      );
    }
    final half = dimension / 2;
    return SizedBox(
      width: dimension,
      height: dimension,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(cornerRadius),
        child: Column(
          children: [
            Row(
              children: [
                _quadrant(0, half),
                _quadrant(1, half),
              ],
            ),
            Row(
              children: [
                _quadrant(2, half),
                _quadrant(3, half),
              ],
            ),
          ],
        ),
      ),
    );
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

class PlaylistDetailScreen extends StatelessWidget {
  const PlaylistDetailScreen({
    super.key,
    required this.playlistId,
    required this.onOpenPlayer,
  });
  final String playlistId;
  final VoidCallback onOpenPlayer;
  @override
  Widget build(BuildContext context) {
    final state = SonoraScope.of(context);
    final playlist = state.playlistById(playlistId);
    if (playlist == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Playlist unavailable.')),
      );
    }
    final songs = state.songsInPlaylist(playlistId);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Playlist'),
        actions: [
          IconButton(
            tooltip: 'Rename playlist',
            onPressed: () =>
                showPlaylistNameDialog(context, playlist: playlist),
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            tooltip: 'Add songs to playlist',
            onPressed: () => _showAddTracks(context, playlist),
            icon: const Icon(Icons.playlist_add_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
          children: [
            const SizedBox(height: 12),
            Center(child: PlaylistMosaic(songs: songs)),
            const SizedBox(height: 24),
            Text(
              playlist.name,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 8),
            Text(
              formatSongCount(songs.length),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: SonoraColors.muted),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: songs.isEmpty
                        ? null
                        : () async {
                            await state.playCollection(songs);
                            onOpenPlayer();
                          },
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: const Text('Play all'),
                  ),
                ),
                const SizedBox(width: 12),
                IconButton.filledTonal(
                  tooltip: 'Shuffle playlist',
                  onPressed: songs.isEmpty
                      ? null
                      : () async {
                          await state.playCollection(songs, shuffled: true);
                          onOpenPlayer();
                        },
                  icon: const Icon(Icons.shuffle_rounded),
                ),
              ],
            ),
            const SizedBox(height: 24),
            if (songs.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: Center(
                  child: Text(
                    'No songs yet. Add some with the button in the top right.',
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            else
              ReorderableListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                buildDefaultDragHandles: false,
                itemCount: songs.length,
                onReorderItem: (oldIndex, newIndex) =>
                    state.reorderPlaylistTracks(playlistId, oldIndex, newIndex),
                itemBuilder: (context, index) {
                  final song = songs[index];
                  return MediaListTile(
                    key: ValueKey('$playlistId-${song.id}'),
                    item: song,
                    onTap: () {
                      state.playItem(song);
                      onOpenPlayer();
                    },
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Remove ${song.title} from playlist',
                          onPressed: () async {
                            await state.removeFromPlaylist(playlistId, song.id);
                            if (!context.mounted) return;
                            showAppMessage(
                              context,
                              'Song removed from playlist.',
                            );
                          },
                          icon: const Icon(Icons.close_rounded),
                        ),
                        ReorderableDragStartListener(
                          index: index,
                          child: const Padding(
                            padding: EdgeInsets.all(12),
                            child: Icon(
                              Icons.drag_handle_rounded,
                              color: SonoraColors.muted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _showAddTracks(BuildContext context, Playlist playlist) async {
    final state = SonoraScope.of(context);
    final available = state.songs
        .where((song) => !playlist.trackIds.contains(song.id))
        .toList();
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: available.isEmpty
            ? const Padding(
                padding: EdgeInsets.all(24),
                child: Text('Every song in your library is already in this playlist.'),
              )
            : ListView.builder(
                shrinkWrap: true,
                itemCount: available.length,
                itemBuilder: (context, index) {
                  final song = available[index];
                  return ListTile(
                    leading: MediaArtwork.forItem(song, dimension: 44),
                    title: Text(song.title, maxLines: 1),
                    subtitle: Text(song.artist, maxLines: 1),
                    trailing: const Icon(Icons.add_rounded),
                    onTap: () async {
                      Navigator.pop(sheetContext);
                      await state.addToPlaylist(playlist.id, song.id);
                      if (!context.mounted) return;
                      showAppMessage(
                        context,
                        'Added to ${playlist.name}.',
                      );
                    },
                  );
                },
              ),
      ),
    );
  }
}
