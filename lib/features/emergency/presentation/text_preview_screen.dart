import 'package:flutter/material.dart';

import '../../../core/security/app_logger.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/buttons.dart';
import '../../../l10n/l10n.dart';

/// Shows exactly the text that will be shared or copied, before anything
/// leaves the app, with one action button.
class TextPreviewScreen extends StatefulWidget {
  const TextPreviewScreen({
    super.key,
    required this.title,
    required this.intro,
    required this.text,
    required this.actionLabel,
    required this.actionIcon,
    required this.onAction,
    this.steps = const [],
    this.doneMessage,
  });

  final String title;
  final String intro;
  final List<String> steps;
  final String text;

  /// Null hides the button (the platform cannot share).
  final String? actionLabel;
  final IconData actionIcon;
  final Future<void> Function(Rect? origin) onAction;

  /// Shown after the action succeeds.
  final String? doneMessage;

  @override
  State<TextPreviewScreen> createState() => _TextPreviewScreenState();
}

class _TextPreviewScreenState extends State<TextPreviewScreen> {
  final _buttonKey = GlobalKey();
  bool _busy = false;

  Future<void> _run() async {
    final messenger = ScaffoldMessenger.of(context);
    final failed = context.l10n.emergActionFailed;
    final box = _buttonKey.currentContext?.findRenderObject() as RenderBox?;
    final origin = box == null ? null : box.localToGlobal(Offset.zero) & box.size;
    setState(() => _busy = true);
    try {
      await widget.onAction(origin);
      if (widget.doneMessage case final m?) messenger.showSnackBar(SnackBar(content: Text(m)));
    } catch (e) {
      AppLogger.error('emergency_text_action', e);
      messenger.showSnackBar(SnackBar(content: Text(failed)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final label = widget.actionLabel;
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Text(widget.intro, style: theme.textTheme.bodyLarge),
          for (final (i, step) in widget.steps.indexed)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text('${i + 1}. $step', style: theme.textTheme.bodyLarge),
            ),
          const SizedBox(height: 16),
          Container(
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(AppTheme.radius),
              border: Border.all(color: AppColors.border),
            ),
            padding: const EdgeInsets.all(16),
            child: SelectableText(
              widget.text,
              key: const ValueKey('emergency-preview-text'),
              style: theme.textTheme.bodyLarge,
            ),
          ),
        ],
      ),
      bottomNavigationBar: label == null
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: PrimaryButton(
                  key: _buttonKey,
                  label: label,
                  icon: widget.actionIcon,
                  loading: _busy,
                  onPressed: _run,
                ),
              ),
            ),
    );
  }
}
