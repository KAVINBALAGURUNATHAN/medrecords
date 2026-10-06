import 'dart:async';
import 'dart:collection';

import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/buttons.dart';
import '../../documents/data/document_picker.dart';
import '../../documents/domain/medical_document.dart';
import '../../documents/presentation/review_document_screen.dart';
import '../application/incoming_share_service.dart';

const unsupportedShareMessage = 'Medical Records can import PDFs and photos (JPG, PNG, WebP).';
const failedShareMessage = 'Unable to open a shared file. Please try sharing it again.';

/// Sits below the app's Navigator and turns files shared from other apps
/// into the normal import flow: one file opens the review screen, several
/// open an "Import N documents" sheet that reviews them one by one.
///
/// It starts listening only after the first frame, so routes are pushed on
/// the app's own navigator (and anything guarding it, such as an app lock).
class IncomingShareHandler extends StatefulWidget {
  const IncomingShareHandler({super.key, required this.child});

  final Widget child;

  @override
  State<IncomingShareHandler> createState() => _IncomingShareHandlerState();
}

class _IncomingShareHandlerState extends State<IncomingShareHandler> {
  IncomingShareService? _service;
  DocumentPicker _picker = const DocumentPicker();
  StreamSubscription<IncomingShare>? _subscription;
  final _queue = Queue<IncomingShare>();
  bool _busy = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = AppScope.of(context);
    _picker = scope.picker;
    final service = scope.shares;
    if (service == null || identical(service, _service)) return;
    _service = service;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !identical(_service, service)) return;
      _subscription?.cancel();
      _subscription = service.shares.listen(_enqueue);
      service.start();
    });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    // Shares never shown: delete their temporary copies.
    for (final share in _queue) {
      for (final d in share.documents) {
        _picker.discard(d);
      }
    }
    super.dispose();
  }

  void _enqueue(IncomingShare share) {
    _queue.add(share);
    _drain();
  }

  /// Handles one share at a time; a share that arrives during a review
  /// waits until the current one is finished.
  Future<void> _drain() async {
    if (_busy) return;
    _busy = true;
    try {
      while (_queue.isNotEmpty && mounted) {
        await _handle(_queue.removeFirst());
      }
    } finally {
      _busy = false;
    }
  }

  Future<void> _handle(IncomingShare share) async {
    final picker = _picker;
    final messenger = ScaffoldMessenger.of(context);
    if (share.unsupported > 0) {
      messenger.showSnackBar(const SnackBar(content: Text(unsupportedShareMessage)));
    } else if (share.failed > 0) {
      messenger.showSnackBar(const SnackBar(content: Text(failedShareMessage)));
    }

    final documents = share.documents;
    if (documents.isEmpty) return;
    var saved = 0;
    if (documents.length == 1) {
      if (await _review(documents.single)) saved++;
    } else {
      saved = await _reviewSeveral(documents, picker);
    }
    if (saved > 0) {
      messenger.showSnackBar(SnackBar(
        content: Text(saved == 1 ? 'Record saved' : '$saved records saved'),
      ));
    }
  }

  /// The review screen deletes the temporary copy when it closes.
  Future<bool> _review(PickedDocument document) async {
    if (!mounted) return false;
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => ReviewDocumentScreen(document: document),
      ),
    );
    return saved ?? false;
  }

  /// Shows the remaining files before each review; Stop discards the rest.
  Future<int> _reviewSeveral(List<PickedDocument> documents, DocumentPicker picker) async {
    var saved = 0;
    var next = 0;
    while (next < documents.length) {
      if (!mounted) break;
      final go = await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        builder: (_) => ImportSharedSheet(
          documents: documents,
          next: next,
        ),
      );
      if (go != true) break;
      if (await _review(documents[next])) saved++;
      next++;
    }
    for (final d in documents.skip(next)) {
      await picker.discard(d);
    }
    return saved;
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// "Import N documents": lists the shared files and reviews them in order.
class ImportSharedSheet extends StatelessWidget {
  const ImportSharedSheet({super.key, required this.documents, required this.next});

  final List<PickedDocument> documents;

  /// Index of the next file to review; earlier ones are done.
  final int next;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final total = documents.length;
    final started = next > 0;
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(16, 0, 16, 24 + MediaQuery.viewPaddingOf(context).bottom),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Semantics(
              header: true,
              child: Text(
                'Import $total documents',
                style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              started
                  ? 'Next: document ${next + 1} of $total.'
                  : 'You will check each one before it is saved.',
              style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12),
            for (final (i, d) in documents.indexed)
              MergeSemantics(
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: ExcludeSemantics(
                    child: Icon(
                      i < next
                          ? Icons.check_circle_outline
                          : d.kind == DocumentFileKind.pdf
                              ? Icons.picture_as_pdf_outlined
                              : Icons.image_outlined,
                      color: i < next ? AppColors.textSecondary : AppColors.primary,
                    ),
                  ),
                  title: Text(
                    '${d.kind == DocumentFileKind.pdf ? 'PDF' : 'Photo'} ${i + 1}',
                    style: i < next ? TextStyle(color: AppColors.textSecondary) : null,
                  ),
                  subtitle: i < next ? const Text('Done') : null,
                ),
              ),
            const SizedBox(height: 12),
            PrimaryButton(
              label: started ? 'Review next' : 'Review one by one',
              icon: Icons.fact_check_outlined,
              onPressed: () => Navigator.pop(context, true),
            ),
            const SizedBox(height: 8),
            SecondaryButton(
              label: started ? 'Stop' : 'Cancel',
              onPressed: () => Navigator.pop(context, false),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const ExcludeSemantics(
                  child: Icon(Icons.lock_outline, size: 16, color: AppColors.textSecondary),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    'Files stay on this device.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
