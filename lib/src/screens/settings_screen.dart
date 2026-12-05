import 'package:flutter/material.dart';

import '../app_state.dart';
import '../artwork.dart';
import '../media/media_item.dart';
import '../theme.dart';
import '../widgets/shared.dart';
import 'library_screen.dart';
import 'link_import_screen.dart';
import 'update_dialog.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = SonoraScope.of(context);
    final unavailable = state.songs.where((song) => !song.available).length;
    final repeatLabel = switch (state.repeat) {
      SonoraRepeat.off => 'off',
      SonoraRepeat.one => 'one song',
      SonoraRepeat.all => 'all',
    };
    return ListView(
      padding: const EdgeInsets.only(bottom: 28),
      children: [
        const ScreenHeader(
          title: 'Settings',
          subtitle: 'Tune your listening space.',
        ),
        const _GroupLabel('APPEARANCE'),
        const _SettingsGroup(
          children: [
            _SettingRow(
              icon: Icons.dark_mode_outlined,
              title: 'Theme',
              subtitle: 'Premium Dark Aurora',
              trailing: Text('Dark'),
            ),
          ],
        ),
        const _GroupLabel('ACCENT'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: [
              Expanded(
                child: _AccentChoice(
                  cyan: false,
                  selected: !state.cyanAccent,
                  onTap: () => state.setAccent(false),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _AccentChoice(
                  cyan: true,
                  selected: state.cyanAccent,
                  onTap: () => state.setAccent(true),
                ),
              ),
            ],
          ),
        ),
        const _GroupLabel('PLAYBACK & ACCESSIBILITY'),
        _SettingsGroup(
          children: [
            _SettingRow(
              icon: Icons.motion_photos_off_outlined,
              title: 'Reduce Motion',
              subtitle: 'Reduce transition and decorative animations',
              trailing: Switch(
                value: state.reduceMotion,
                onChanged: state.setReduceMotion,
              ),
            ),
            _SettingRow(
              icon: Icons.repeat_rounded,
              title: 'Playback preferences',
              subtitle:
                  'Repeat $repeatLabel • shuffle ${state.shuffle ? 'on' : 'off'}',
              trailing: IconButton(
                tooltip: 'Read preference status',
                onPressed: () => showAppMessage(
                  context,
                  'Repeat and shuffle are set from the Now Playing screen. All '
                  'preferences are saved on this device.',
                ),
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ),
          ],
        ),
        const _GroupLabel('LIBRARY & STORAGE'),
        _SettingsGroup(
          children: [
            _SettingRow(
              icon: Icons.library_music_outlined,
              title: 'Library contents',
              subtitle:
                  '${formatSongCount(state.songs.length)} • '
                  '${state.videos.length} video${state.videos.length == 1 ? '' : 's'}',
              trailing: const Icon(
                Icons.chevron_right_rounded,
                color: SonoraColors.muted,
              ),
            ),
            _StorageRow(
              key: ValueKey(
                'storage-${state.songs.length}-${state.videos.length}',
              ),
            ),
            _SettingRow(
              icon: Icons.audio_file_outlined,
              title: 'Import music',
              subtitle: 'MP3, M4A, AAC, WAV, FLAC, OGG, OPUS',
              trailing: IconButton(
                tooltip: 'Import music from device',
                onPressed: () => runMediaImport(context, MediaKind.audio),
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ),
            _SettingRow(
              icon: Icons.video_file_outlined,
              title: 'Import video',
              subtitle: 'MP4, M4V, MKV, WEBM, 3GP',
              trailing: IconButton(
                tooltip: 'Import video from device',
                onPressed: () => runMediaImport(context, MediaKind.video),
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ),
            _SettingRow(
              icon: Icons.link_rounded,
              title: 'Import from link',
              subtitle: 'Spotify or YouTube playlist',
              trailing: IconButton(
                tooltip: 'Import playlist from link',
                onPressed: () => openLinkImport(context),
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ),
            _SettingRow(
              icon: Icons.cloud_outlined,
              title: 'Jamendo catalog',
              subtitle: state.jamendoClientId.trim().isEmpty
                  ? 'Add a client ID to search online'
                  : 'Client ID configured',
              trailing: IconButton(
                tooltip: 'Configure Jamendo client ID',
                onPressed: () => _editJamendo(context),
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ),
            if (unavailable > 0)
              _SettingRow(
                icon: Icons.cleaning_services_outlined,
                title: 'Clean up unavailable media',
                subtitle:
                    '$unavailable media item${unavailable == 1 ? '' : 's'} '
                    'cannot be accessed',
                trailing: IconButton(
                  tooltip: 'Remove unavailable media',
                  onPressed: () async {
                    final removed = await state.removeUnavailableMedia();
                    if (!context.mounted) return;
                    showAppMessage(
                      context,
                      removed == 0
                          ? 'No media needs cleaning up.'
                          : 'Removed $removed media item'
                                '${removed == 1 ? '' : 's'} from your library.',
                    );
                  },
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ),
          ],
        ),
        const _GroupLabel('PRIVACY & APP'),
        _SettingsGroup(
          children: [
            _SettingRow(
              icon: Icons.lock_outline_rounded,
              title: 'Privacy',
              subtitle: 'No accounts, media uploads, or telemetry',
              trailing: IconButton(
                tooltip: 'Read privacy information',
                onPressed: () => _showAbout(context, privacy: true),
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ),
            _SettingRow(
              icon: Icons.system_update_alt_rounded,
              title: 'App updates',
              subtitle: 'Check GitHub Releases for a newer APK',
              trailing: IconButton(
                tooltip: 'Check for updates',
                onPressed: () => showUpdateDialog(context),
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ),
            _SettingRow(
              icon: Icons.info_outline_rounded,
              title: 'About SONORA',
              subtitle: 'Version 1.4.0',
              trailing: IconButton(
                tooltip: 'About the app',
                onPressed: () => _showAbout(context),
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ),
          ],
        ),
        const SizedBox(height: 28),
        const Center(child: BrandMark(size: 32, compact: true)),
        const SizedBox(height: 12),
        Text(
          'Your space. Your collection. Offline.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }

  Future<void> _editJamendo(BuildContext context) async {
    final state = SonoraScope.of(context);
    final value = await showDialog<String>(
      context: context,
      builder: (_) => _JamendoIdDialog(initialValue: state.jamendoClientId),
    );
    if (value != null) await state.setJamendoClientId(value);
  }

  void _showAbout(BuildContext context, {bool privacy = false}) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(privacy ? 'Private by design' : 'SONORA'),
        content: SingleChildScrollView(
          child: Text(
            privacy
                ? 'Every feature runs locally: playback, search, queue, '
                      'playlists, and metadata are stored on this device. '
                      'There are no accounts, media uploads, or telemetry. '
                      'The app requests file access only through the system '
                      'file picker when you import media, and notification '
                      'permission only for playback controls. Removing an item '
                      'from your library does not delete the original file on '
                      'your device.'
                : 'A local, offline-first music and video player.\n\n'
                      'Version 1.4.0 adds the Jamendo online catalog: search, '
                      'stream, and download Creative Commons music for offline '
                      'playback. It keeps the animated launch intro, new app '
                      'icon, staggered card reveals, press feedback, hero '
                      'covers, scroll-reactive titles, a moving gradient CTA, '
                      'and in-app updates from GitHub Releases. Local playback, '
                      'media import, MP3/MP4 playback, a saved queue and '
                      'playlists, media notifications, last-position restore, '
                      'and playlist import from Spotify or YouTube links are '
                      'unchanged.\n\n'
                      'Artwork is read from embedded covers when available; '
                      'otherwise the app draws its own. The Manrope font is '
                      'used under the SIL Open Font License.',
          ),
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
}

class _JamendoIdDialog extends StatefulWidget {
  const _JamendoIdDialog({required this.initialValue});
  final String initialValue;

  @override
  State<_JamendoIdDialog> createState() => _JamendoIdDialogState();
}

class _JamendoIdDialogState extends State<_JamendoIdDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialValue,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() => Navigator.pop(context, _controller.text.trim());

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Jamendo client ID'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Create a free app at developer.jamendo.com, then paste its '
            'client ID here. It is stored only on this device.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            autofocus: true,
            autocorrect: false,
            onSubmitted: (_) => _save(),
            decoration: const InputDecoration(
              labelText: 'Client ID',
              hintText: 'Paste your Jamendo client ID',
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _save, child: const Text('Save')),
      ],
    );
  }
}

class _StorageRow extends StatelessWidget {
  const _StorageRow({super.key});

  @override
  Widget build(BuildContext context) {
    final state = SonoraScope.of(context);
    return FutureBuilder<StorageSummary>(
      future: state.storageSummary(),
      builder: (context, snapshot) {
        final summary = snapshot.data;
        final count = summary == null
            ? 0
            : summary.audioCount + summary.videoCount;
        return _SettingRow(
          icon: Icons.storage_outlined,
          title: 'Media copy storage',
          subtitle: summary == null
              ? 'Calculating…'
              : '${_formatBytes(summary.bytes)} for $count media '
                    'item${count == 1 ? '' : 's'}',
          trailing: const Icon(
            Icons.chevron_right_rounded,
            color: SonoraColors.muted,
          ),
        );
      },
    );
  }

  static String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(0)} KB';
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }
}

class _GroupLabel extends StatelessWidget {
  const _GroupLabel(this.label);
  final String label;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
    child: Text(
      label,
      style: Theme.of(context).textTheme.bodySmall
          ?.copyWith(letterSpacing: 1.3, fontWeight: FontWeight.w700),
    ),
  );
}

class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup({required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20),
    child: Card(child: Column(children: children)),
  );
}

class _SettingRow extends StatelessWidget {
  const _SettingRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.trailing,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget trailing;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 14, 10, 14),
    child: Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: SonoraColors.primary.withValues(alpha: .08),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, size: 22, color: SonoraColors.primary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
        const SizedBox(width: 8),
        trailing,
      ],
    ),
  );
}

class _AccentChoice extends StatelessWidget {
  const _AccentChoice({
    required this.cyan,
    required this.selected,
    required this.onTap,
  });
  final bool cyan;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final color = cyan ? SonoraColors.accent : SonoraColors.primary;
    return Semantics(
      button: true,
      selected: selected,
      label: cyan ? 'Use cyan accent' : 'Use violet accent',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: SonoraColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? color : SonoraColors.border,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                child: selected
                    ? Icon(
                        Icons.check_rounded,
                        color: cyan
                            ? const Color(0xFF082226)
                            : const Color(0xFF171024),
                        size: 20,
                      )
                    : null,
              ),
              const SizedBox(width: 12),
              Flexible(
                child: Text(
                  cyan ? 'Cyan' : 'Violet',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
