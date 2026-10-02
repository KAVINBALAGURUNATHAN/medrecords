import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/confirmation_dialog.dart';
import '../../../core/widgets/section_header.dart';
import '../../processing/data/on_device_model_manager.dart';

/// Settings section to download / delete the on-device AI model.
/// Nothing is downloaded until the user taps Download and confirms.
class OnDeviceAiSection extends StatefulWidget {
  const OnDeviceAiSection({super.key, required this.manager});

  final OnDeviceModelManager manager;

  @override
  State<OnDeviceAiSection> createState() => _OnDeviceAiSectionState();
}

class _OnDeviceAiSectionState extends State<OnDeviceAiSection> {
  ModelStatus? _status;
  StreamSubscription<ModelStatus>? _changesSub;
  StreamSubscription<double>? _downloadSub;
  bool _deleting = false;

  @override
  void initState() {
    super.initState();
    _subscribe();
  }

  @override
  void didUpdateWidget(OnDeviceAiSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.manager != widget.manager) {
      _changesSub?.cancel();
      _downloadSub?.cancel();
      _subscribe();
    }
  }

  void _subscribe() {
    _changesSub = widget.manager.changes.listen((s) {
      if (mounted) setState(() => _status = s);
    });
    _refresh();
  }

  Future<void> _refresh() async {
    final s = await widget.manager.status();
    if (mounted) setState(() => _status = s);
  }

  @override
  void dispose() {
    _changesSub?.cancel();
    // The download itself keeps running in the manager; only stop listening.
    _downloadSub?.cancel();
    super.dispose();
  }

  String get _sizeLabel => formatModelSize(widget.manager.spec.sizeBytes);

  Future<void> _download() async {
    final ok = await showConfirmationDialog(
      context,
      title: 'Download AI model?',
      message: 'This downloads the ${widget.manager.spec.displayName} model '
          '($_sizeLabel) to this phone. Wi-Fi is recommended.\n\n'
          'Only the model is downloaded. None of your records are sent '
          'anywhere — the model reads your documents on this phone.',
      confirmLabel: 'Download $_sizeLabel',
    );
    if (!ok || !mounted) return;
    _downloadSub?.cancel();
    _downloadSub = widget.manager.download().listen(
      (_) {},
      onError: (Object e) async {
        if (!mounted) return;
        final failure = e is OnDeviceModelException
            ? e
            : const OnDeviceModelException(ModelDownloadFailure.unknown);
        if (failure.failure == ModelDownloadFailure.cancelled) return;
        final retry = await showErrorDialog(
          context,
          title: 'Download failed',
          message: failure.userMessage,
          canRetry: failure.failure != ModelDownloadFailure.unsupported,
        );
        if (retry && mounted) _download();
      },
      onDone: _refresh,
    );
  }

  Future<void> _cancel() => widget.manager.cancel();

  Future<void> _delete() async {
    final ok = await showConfirmationDialog(
      context,
      title: 'Delete AI model?',
      message: 'This frees $_sizeLabel on this phone. Your records are not '
          'affected. You can download the model again later.',
      confirmLabel: 'Delete model',
      destructive: true,
    );
    if (!ok || !mounted) return;
    setState(() => _deleting = true);
    try {
      await widget.manager.delete();
    } on OnDeviceModelException catch (e) {
      if (mounted) {
        await showErrorDialog(
          context,
          title: 'Could not delete the model',
          message: e.userMessage,
          canRetry: false,
        );
      }
    } finally {
      if (mounted) setState(() => _deleting = false);
      await _refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final spec = widget.manager.spec;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader('AI extraction'),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const ExcludeSemantics(
                      child: Icon(Icons.auto_awesome_outlined,
                          color: AppColors.primary),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Semantics(
                            header: true,
                            child: Text(
                              'On-device AI extraction',
                              style: theme.textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w600),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Reads your documents and suggests details for '
                            'you to verify. Runs entirely on this phone; '
                            'nothing is uploaded.',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.lightBlue,
                    borderRadius: BorderRadius.circular(AppTheme.radius - 4),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        spec.displayName,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: AppColors.navy,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$_sizeLabel download · ${spec.license} license',
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: AppColors.textSecondary),
                      ),
                      const SizedBox(height: 8),
                      _StatusLine(status: _status),
                    ],
                  ),
                ),
                ..._actions(),
              ],
            ),
          ),
        ),
      ],
    );
  }

  List<Widget> _actions() {
    final status = _status;
    switch (status) {
      case null:
      case ModelUnsupportedPlatform():
        return const [];
      case ModelDownloading(:final progress):
        final percent = (progress * 100).round();
        return [
          const SizedBox(height: 16),
          Semantics(
            label: 'Download progress',
            value: '$percent percent',
            child: ExcludeSemantics(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: progress <= 0 ? null : progress,
                  minHeight: 8,
                  backgroundColor: AppColors.border,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Tooltip(
            message: 'Stop downloading the AI model',
            child: SecondaryButton(
              label: 'Cancel download',
              icon: Icons.close,
              onPressed: _cancel,
            ),
          ),
        ];
      case ModelNotInstalled():
        return [
          const SizedBox(height: 16),
          Tooltip(
            message: 'Download the AI model ($_sizeLabel) to this phone',
            child: PrimaryButton(
              label: 'Download ($_sizeLabel)',
              icon: Icons.download_outlined,
              onPressed: _download,
            ),
          ),
        ];
      case ModelInstalled():
        return [
          const SizedBox(height: 16),
          Tooltip(
            message: 'Delete the AI model from this phone',
            child: PrimaryButton(
              label: 'Delete model',
              icon: Icons.delete_outline,
              destructive: true,
              loading: _deleting,
              loadingLabel: 'Deleting…',
              onPressed: _delete,
            ),
          ),
        ];
    }
  }
}

class _StatusLine extends StatelessWidget {
  const _StatusLine({required this.status});

  final ModelStatus? status;

  @override
  Widget build(BuildContext context) {
    final (IconData icon, Color color, String text) = switch (status) {
      null => (Icons.hourglass_empty, AppColors.textSecondary, 'Checking…'),
      ModelUnsupportedPlatform() => (
          Icons.block,
          AppColors.textSecondary,
          'Not available on this device.',
        ),
      ModelNotInstalled() => (
          Icons.cloud_download_outlined,
          AppColors.textSecondary,
          'Not downloaded',
        ),
      ModelDownloading(:final progress) => (
          Icons.downloading,
          AppColors.primary,
          'Downloading… ${(progress * 100).round()}%',
        ),
      ModelInstalled(:final sizeBytes) => (
          Icons.check_circle_outline,
          AppColors.primary,
          'Ready · uses ${formatModelSize(sizeBytes)}',
        ),
    };
    return Semantics(
      liveRegion: status is! ModelDownloading,
      label: 'Status: $text',
      child: ExcludeSemantics(
        child: Row(
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                text,
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: AppColors.text),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
