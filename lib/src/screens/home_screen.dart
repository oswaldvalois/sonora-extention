import 'package:flutter/material.dart';

import '../app_state.dart';
import '../artwork.dart';
import '../theme.dart';
import '../widgets/shared.dart';
import 'playlists_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.onOpenPlayer});
  final VoidCallback onOpenPlayer;
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final search = TextEditingController();
  String query = '';
  bool searching = false;

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = SonoraScope.of(context);
    final results = state.search(query);
    final playlists = state.playlists;
    final screenWidth = MediaQuery.sizeOf(context).width;
    const horizontalPadding = 20.0;
    const gap = 12.0;
    final cardWidth = (screenWidth - horizontalPadding * 2 - gap) / 2;
    final textScaler = MediaQuery.textScalerOf(context);
    final textTheme = Theme.of(context).textTheme;
    double lineHeight(TextStyle? style) =>
        textScaler.scale(style?.fontSize ?? 14) * (style?.height ?? 1.2);
    // Tinggi dihitung dari skala teks agar kartu tidak terpotong pada
    // pembesaran font 1.3x (DESIGN bagian 4 dan 8).
    final cardHeight =
        cardWidth +
        10 +
        lineHeight(textTheme.titleMedium) +
        4 +
        lineHeight(textTheme.bodySmall) +
        12 +
        2;

    return CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            horizontalPadding,
            20,
            horizontalPadding,
            28,
          ),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              Row(
                children: [
                  const Expanded(child: BrandMark()),
                  IconButton(
                    tooltip: 'Open settings',
                    onPressed: () => state.setTab(4),
                    icon: const Icon(Icons.tune_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 32),
              Text('Your playlists', style: textTheme.displaySmall),
              const SizedBox(height: 12),
              Text(
                'Everything you saved, one tap away.',
                style: textTheme.bodyMedium?.copyWith(
                  color: SonoraColors.muted,
                ),
              ),
              const SizedBox(height: 24),
              LocalSearchField(
                controller: search,
                onChanged: (value) => setState(() {
                  query = value;
                  searching = value.trim().isNotEmpty;
                }),
              ),
              const SizedBox(height: 20),
              if (searching) ...[
                SectionHeading(
                  'Search results',
                  action: 'Close',
                  onAction: () {
                    search.clear();
                    setState(() {
                      searching = false;
                      query = '';
                    });
                  },
                ),
                const SizedBox(height: 12),
                if (results.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 40),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.search_off_rounded,
                          size: 36,
                          color: SonoraColors.muted,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No songs match “$query”',
                          textAlign: TextAlign.center,
                          style: textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Try another title, artist, or album.',
                          style: textTheme.bodyMedium?.copyWith(
                            color: SonoraColors.muted,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  ...results.map(
                    (item) => MediaListTile(
                      key: ValueKey(item.id),
                      item: item,
                      onTap: () {
                        state.playItem(item);
                        widget.onOpenPlayer();
                      },
                      onMenu: () => showMediaOptions(context, item),
                    ),
                  ),
              ] else if (playlists.isEmpty) ...[
                _EmptyPlaylists(
                  onCreate: () => showPlaylistNameDialog(context),
                ),
              ] else ...[
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: gap,
                    mainAxisSpacing: gap,
                    mainAxisExtent: cardHeight,
                  ),
                  itemCount: playlists.length,
                  itemBuilder: (context, index) {
                    final playlist = playlists[index];
                    return _HomePlaylistCard(
                      key: ValueKey('home-playlist-${playlist.id}'),
                      playlist: playlist,
                      width: cardWidth,
                      onTap: () => _openPlaylist(context, playlist),
                    );
                  },
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: () => showPlaylistNameDialog(context),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Create new playlist'),
                ),
              ],
            ]),
          ),
        ),
      ],
    );
  }

  void _openPlaylist(BuildContext context, Playlist playlist) {
    final state = SonoraScope.of(context);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SonoraScope(
          state: state,
          child: PlaylistDetailScreen(
            playlistId: playlist.id,
            onOpenPlayer: widget.onOpenPlayer,
          ),
        ),
      ),
    );
  }
}

class _EmptyPlaylists extends StatelessWidget {
  const _EmptyPlaylists({required this.onCreate});

  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(
              Icons.queue_music_outlined,
              size: 32,
              color: SonoraColors.primary,
            ),
            const SizedBox(height: 12),
            Text(
              'Add Your Own Now!',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 6),
            Text(
              'Create a playlist, then fill it with songs from your library.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: SonoraColors.muted,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onCreate,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Create playlist'),
            ),
          ],
        ),
      ),
    );
  }
}

class _HomePlaylistCard extends StatelessWidget {
  const _HomePlaylistCard({
    super.key,
    required this.playlist,
    required this.width,
    required this.onTap,
  });

  final Playlist playlist;
  final double width;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final songs = SonoraScope.of(context).songsInPlaylist(playlist.id);
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PlaylistMosaic(songs: songs, dimension: width, cornerRadius: 16),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    playlist.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    formatSongCount(songs.length),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: SonoraColors.muted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
