import 'package:flutter/material.dart';

import '../theme.dart';
import '../update/update_service.dart';

Future<void> showUpdateDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const _UpdateDialog(),
  );
}

enum _Phase { checking, current, available, downloading, ready, error }

class _UpdateDialog extends StatefulWidget {
  const _UpdateDialog();

  @override
  State<_UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<_UpdateDialog> {
  final _service = UpdateService();
  _Phase _phase = _Phase.checking;
  AppVersion? _current;
  UpdateInfo? _info;
  String? _error;
  double _progress = 0;
  int _received = 0;
  int _total = 0;

  @override
  void initState() {
    super.initState();
    _check();
  }

  @override
  void dispose() {
    _service.close();
    super.dispose();
  }

  Future<void> _check() async {
    setState(() {
      _phase = _Phase.checking;
      _error = null;
    });
    try {
      final installed = await _service.installedApp();
      final latest = await _service.checkForUpdate(
        installed.version,
        abi: installed.abi,
      );
      if (!mounted) return;
      setState(() {
        _current = installed.version;
        _info = latest;
        _phase = latest == null ? _Phase.current : _Phase.available;
      });
    } on UpdateException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _phase = _Phase.error;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = 'The update check failed unexpectedly.';
        _phase = _Phase.error;
      });
    }
  }

  Future<void> _download() async {
    final info = _info;
    if (info == null) return;
    setState(() {
      _phase = _Phase.downloading;
      _progress = 0;
      _received = 0;
      _total = info.apkSize;
      _error = null;
    });
    try {
      final file = await _service.download(
        info,
        onProgress: (received, total) {
          if (!mounted) return;
          setState(() {
            _received = received;
            _total = total;
            _progress = total > 0 ? (received / total).clamp(0, 1) : 0;
          });
        },
      );
      await _service.install(file);
      if (!mounted) return;
      setState(() => _phase = _Phase.ready);
    } on UpdateException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _phase = _Phase.error;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = 'The update could not be downloaded.';
        _phase = _Phase.error;
      });
    }
  }

  String _mb(int bytes) =>
      '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return AlertDialog(
      title: const Text('App update'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: switch (_phase) {
          _Phase.checking => const Row(
            children: [
              SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              SizedBox(width: 14),
              Expanded(child: Text('Checking GitHub Releases…')),
            ],
          ),
          _Phase.current => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.verified_rounded,
                color: SonoraColors.success,
                size: 28,
              ),
              const SizedBox(height: 10),
              Text(
                'You are on the latest version'
                '${_current == null ? '' : ' (${_current!.major}.${_current!.minor}.${_current!.patch})'}.',
                style: textTheme.bodyMedium,
              ),
            ],
          ),
          _Phase.available => _AvailableContent(
            info: _info!,
            current: _current,
            formatMb: _mb,
          ),
          _Phase.downloading => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LinearProgressIndicator(
                value: _progress == 0 ? null : _progress,
              ),
              const SizedBox(height: 14),
              Text(
                _total > 0
                    ? 'Downloading ${_mb(_received)} of ${_mb(_total)}…'
                    : 'Downloading ${_mb(_received)}…',
                style: textTheme.bodyMedium,
              ),
              const SizedBox(height: 6),
              Text(
                'Keep the app open until the installer opens.',
                style: textTheme.bodySmall,
              ),
            ],
          ),
          _Phase.ready => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.download_done_rounded,
                color: SonoraColors.success,
                size: 28,
              ),
              const SizedBox(height: 10),
              Text(
                'Installer opened. Confirm the update there; your library and '
                'playlists are kept.',
                style: textTheme.bodyMedium,
              ),
            ],
          ),
          _Phase.error => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.error_outline_rounded,
                color: SonoraColors.warning,
                size: 28,
              ),
              const SizedBox(height: 10),
              Text(_error ?? 'The update check failed.', style: textTheme.bodyMedium),
            ],
          ),
        },
      ),
      actions: switch (_phase) {
        _Phase.checking || _Phase.downloading => const [],
        _Phase.available => [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Later'),
          ),
          FilledButton.icon(
            onPressed: _download,
            icon: const Icon(Icons.download_rounded),
            label: const Text('Download & install'),
          ),
        ],
        _Phase.error => [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          FilledButton(
            onPressed: _info == null ? _check : _download,
            child: const Text('Try again'),
          ),
        ],
        _ => [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      },
    );
  }
}

class _AvailableContent extends StatelessWidget {
  const _AvailableContent({
    required this.info,
    required this.current,
    required this.formatMb,
  });

  final UpdateInfo info;
  final AppVersion? current;
  final String Function(int bytes) formatMb;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: SonoraColors.primary.withValues(alpha: .16),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: SonoraColors.primary.withValues(alpha: .4),
                ),
              ),
              child: Text(
                'v${info.version}',
                style: textTheme.bodySmall?.copyWith(
                  color: SonoraColors.primary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 10),
            if (info.apkSize > 0)
              Text(formatMb(info.apkSize), style: textTheme.bodySmall),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          current == null
              ? 'A newer version is available.'
              : 'You are on ${current!.major}.${current!.minor}.${current!.patch}. '
                    'This update replaces it in place.',
          style: textTheme.bodyMedium,
        ),
        if (info.notes.isNotEmpty) ...[
          const SizedBox(height: 12),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 140),
            child: SingleChildScrollView(
              child: Text(
                info.notes,
                style: textTheme.bodySmall,
              ),
            ),
          ),
        ],
        const SizedBox(height: 12),
        Text(
          'Android will ask you to confirm the install. Data is preserved.',
          style: textTheme.bodySmall?.copyWith(color: SonoraColors.muted),
        ),
      ],
    );
  }
}
