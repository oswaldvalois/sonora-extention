import 'package:flutter/material.dart';

import '../app_state.dart';
import '../artwork.dart';
import '../media/media_item.dart';
import '../theme.dart';
import '../widgets/aurora.dart';
import '../widgets/shared.dart';
import 'link_import_screen.dart';
import 'playlist_flow.dart';
import 'playlists_screen.dart';

enum _PlaylistSort { recent, name, tracks }

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.onOpenPlayer});
  final VoidCallback onOpenPlayer;
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final search = TextEditingController();
  final _scroll = ScrollController();
  final _scrollOffset = ValueNotifier<double>(0);
  String query = '';
  bool searching = false;
  _PlaylistSort sort = _PlaylistSort.recent;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    _scrollOffset.value = _scroll.offset.clamp(0, 220).toDouble();
  }

  @override
  void dispose() {
    _scroll
      ..removeListener(_onScroll)
      ..dispose();
    _scrollOffset.dispose();
    search.dispose();
    super.dispose();
  }

  String get _greeting {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'GOOD MORNING';
    if (hour < 18) return 'GOOD AFTERNOON';
    return 'GOOD EVENING';
  }

  @override
  Widget build(BuildContext context) {
    final state = SonoraScope.of(context);
    final results = state.search(query);
    final songsByPlaylist = {
      for (final playlist in state.playlists)
        playlist.id: state.songsInPlaylist(playlist.id),
    };
    final playlists = [...state.playlists];
    switch (sort) {
      case _PlaylistSort.recent:
        break;
      case _PlaylistSort.name:
        playlists.sort(
          (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
        );
      case _PlaylistSort.tracks:
        playlists.sort(
          (a, b) => (songsByPlaylist[b.id]?.length ?? 0).compareTo(
            songsByPlaylist[a.id]?.length ?? 0,
          ),
        );
    }
    final recent = state.recentlyPlayed.take(6).toList();
    final screenWidth = MediaQuery.sizeOf(context).width;
    const horizontalPadding = 20.0;
    const gap = 14.0;
    final cardWidth = (screenWidth - horizontalPadding * 2 - gap) / 2;
    final textTheme = Theme.of(context).textTheme;

    return CustomScrollView(
      controller: _scroll,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            horizontalPadding,
            14,
            horizontalPadding,
            32,
          ),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              Row(
                children: [
                  const Expanded(child: BrandMark()),
                  GlassIconButton(
                    icon: Icons.tune_rounded,
                    tooltip: 'Open settings',
                    onPressed: () => state.setTab(4),
                  ),
                ],
              ),
              const SizedBox(height: 26),
              AnimatedBuilder(
                animation: _scrollOffset,
                builder: (context, child) {
                  final t = (_scrollOffset.value / 220).clamp(0.0, 1.0);
                  return Opacity(
                    opacity: 1 - .35 * t,
                    child: Transform.translate(
                      offset: Offset(0, -8 * t),
                      child: Transform.scale(
                        scale: 1 - .05 * t,
                        alignment: Alignment.centerLeft,
                        child: child,
                      ),
                    ),
                  );
                },
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: SonoraColors.accent,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _greeting,
                          style: textTheme.bodySmall?.copyWith(
                            letterSpacing: 2.6,
                            fontWeight: FontWeight.w800,
                            color: SonoraColors.accent,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ShaderMask(
                      shaderCallback: (bounds) => const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Colors.white,
                          SonoraColors.primary,
                          SonoraColors.accent,
                        ],
                        stops: [0, .5, 1],
                      ).createShader(bounds),
                      child: Text(
                        'Your playlists',
                        style: textTheme.displayLarge?.copyWith(
                          fontSize: 76,
                          height: 1.02,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      child: Text(
                        '${formatSongCount(state.songs.length)} · '
                        '${playlists.length} playlist${playlists.length == 1 ? '' : 's'}',
                        key: ValueKey('${state.songs.length}-${playlists.length}'),
                        style: textTheme.bodyMedium?.copyWith(
                          color: SonoraColors.muted,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              LocalSearchField(
                controller: search,
                onChanged: (value) => setState(() {
                  query = value;
                  searching = value.trim().isNotEmpty;
                }),
              ),
              const SizedBox(height: 18),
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
              ] else ...[
                Row(
                  children: [
                    Expanded(
                      child: GradientActionButton(
                        label: 'Create playlist',
                        icon: Icons.add_rounded,
                        animate: !state.reduceMotion,
                        onPressed: () => showCreatePlaylistSheet(context),
                      ),
                    ),
                    const SizedBox(width: 12),
                    GlassIconButton(
                      icon: Icons.link_rounded,
                      tooltip: 'Import playlist from link',
                      onPressed: () => openLinkImport(context),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                if (playlists.isEmpty)
                  _EmptyPlaylists(
                    onCreate: () => showCreatePlaylistSheet(context),
                    onImport: () => openLinkImport(context),
                  )
                else ...[
                  Row(
                    children: [
                      _SortChip(
                        label: 'Recent',
                        selected: sort == _PlaylistSort.recent,
                        onTap: () => setState(() => sort = _PlaylistSort.recent),
                      ),
                      const SizedBox(width: 8),
                      _SortChip(
                        label: 'A–Z',
                        selected: sort == _PlaylistSort.name,
                        onTap: () => setState(() => sort = _PlaylistSort.name),
                      ),
                      const SizedBox(width: 8),
                      _SortChip(
                        label: 'Most songs',
                        selected: sort == _PlaylistSort.tracks,
                        onTap: () => setState(() => sort = _PlaylistSort.tracks),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: gap,
                      mainAxisSpacing: gap,
                      mainAxisExtent: cardWidth * 1.15,
                    ),
                    itemCount: playlists.length,
                    itemBuilder: (context, index) {
                      final playlist = playlists[index];
                      return StaggeredReveal(
                        key: ValueKey('reveal-${playlist.id}'),
                        index: index,
                        animate: !state.reduceMotion,
                        child: PressScale(
                          child: _HomePlaylistCard(
                            key: ValueKey('home-playlist-${playlist.id}'),
                            playlist: playlist,
                            songs: songsByPlaylist[playlist.id] ?? const [],
                            width: cardWidth,
                            onTap: () => _openPlaylist(context, playlist),
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: () => showCreatePlaylistSheet(context),
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Create new playlist'),
                  ),
                  if (recent.isNotEmpty) ...[
                    const SizedBox(height: 28),
                    SectionHeading(
                      'Recently played',
                      action: 'Library',
                      onAction: () => state.setTab(1),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      height: 170,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        clipBehavior: Clip.none,
                        itemCount: recent.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 12),
                        itemBuilder: (context, index) {
                          final item = recent[index];
                          return HorizontalMediaCard(
                            item: item,
                            width: 132,
                            onTap: () {
                              state.playItem(item);
                              widget.onOpenPlayer();
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ],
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

class _SortChip extends StatelessWidget {
  const _SortChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected
          ? SonoraColors.primary.withValues(alpha: .18)
          : SonoraColors.surface.withValues(alpha: .7),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(999),
        side: BorderSide(
          color: selected
              ? SonoraColors.primary.withValues(alpha: .7)
              : SonoraColors.border,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: selected ? SonoraColors.primary : SonoraColors.muted,
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyPlaylists extends StatelessWidget {
  const _EmptyPlaylists({required this.onCreate, required this.onImport});

  final VoidCallback onCreate;
  final VoidCallback onImport;

  @override
  Widget build(BuildContext context) {
    return GradientBorderPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    SonoraColors.primary.withValues(alpha: .35),
                    SonoraColors.accent.withValues(alpha: .2),
                  ],
                ),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.queue_music_rounded,
                color: SonoraColors.text,
                size: 28,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Add Your Own Now!',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 8),
          Text(
            'Build a playlist from your music, or pull the track list from a '
            'Spotify or YouTube link.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 20),
          GradientActionButton(
            label: 'Create playlist',
            icon: Icons.add_rounded,
            onPressed: onCreate,
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: onImport,
            icon: const Icon(Icons.link_rounded, size: 18),
            label: const Text('Import from a link'),
          ),
        ],
      ),
    );
  }
}

class _HomePlaylistCard extends StatelessWidget {
  const _HomePlaylistCard({
    super.key,
    required this.playlist,
    required this.songs,
    required this.width,
    required this.onTap,
  });

  final Playlist playlist;
  final List<MediaItem> songs;
  final double width;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: SonoraColors.surface,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Hero(
              tag: 'playlist-cover-${playlist.id}',
              child: PlaylistMosaic(
                songs: songs,
                dimension: width,
                cornerRadius: 20,
              ),
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Color(0xE6000000)],
                  stops: [.4, 1],
                ),
              ),
            ),
            Positioned(
              top: 12,
              right: 12,
              child: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: .4),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: .2),
                  ),
                ),
                child: const Icon(
                  Icons.play_arrow_rounded,
                  size: 22,
                  color: Colors.white,
                ),
              ),
            ),
            Positioned(
              left: 14,
              right: 14,
              bottom: 14,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    playlist.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    formatSongCount(songs.length),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Colors.white.withValues(alpha: .75),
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
