import '../../../core/config/app_features.dart';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

import '../../../app_scope.dart';
import '../../../core/security/app_logger.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/confirmation_dialog.dart';
import '../../../l10n/l10n.dart';
import '../../people/domain/patient_identity.dart';
import '../../people/domain/person.dart';
import '../../people/presentation/active_person_widgets.dart';
import '../../people/presentation/assign_records_screen.dart';
import '../data/document_picker.dart';
import '../domain/document_analysis.dart';
import '../domain/document_pages.dart';
import '../domain/medical_document.dart';
import '../../processing/application/document_reading_job.dart';
import 'date_suggestion_prompt.dart';
import 'review_document_screen.dart';

/// Writes one decrypted page where the reader can open it. Replaced in tests.
@visibleForTesting
Future<String> Function(Uint8List bytes, String name) analysisTempWriter = _writeTemp;

Future<String> _writeTemp(Uint8List bytes, String name) async {
  final dir = await getTemporaryDirectory();
  final file = File('${dir.path}${Platform.pathSeparator}$name');
  await file.writeAsBytes(bytes, flush: true);
  return file.path;
}

/// Reads saved record [document] through the same reading and review as a new
/// file, and saves what the person confirms onto that record. The stored
/// original is never changed. Resolves to true once details were saved. A
/// second call while this record is being read does nothing.
Future<bool> analyzeDocumentFlow(BuildContext context, MedicalDocument document) async {
  final id = document.id;
  if (!documentAnalysis.begin(id)) return false;
  final scope = AppScope.of(context);
  final navigator = Navigator.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final l = context.l10n;
  var failed = false;
  var saved = false;
  final copies = <PickedDocument>[];
  var handedOver = false;
  try {
    final full = await scope.documents.findById(id);
    if (full == null) throw StateError('record not found');
    final repo = scope.documents;
    for (final (i, page) in full.allPages.indexed) {
      final bytes = repo is DocumentPagesRepository && page.id != null
          ? await (repo as DocumentPagesRepository).readPage(page)
          : await repo.readOriginal(full);
      final extension = page.kind == DocumentFileKind.pdf ? 'pdf' : 'jpg';
      final path = await analysisTempWriter(bytes, 'analyze_${id}_$i.$extension');
      copies.add(PickedDocument.ownedCopy(path, page.kind));
    }
    handedOver = true;
    saved = await navigator.push<bool>(
          MaterialPageRoute(
            fullscreenDialog: true,
            builder: (_) => ReviewDocumentScreen.analyze(
              existing: full,
              document: copies.first,
              morePages: copies.sublist(1),
              onAnalysisResult: (didFail) => failed = didFail,
            ),
          ),
        ) ==
        true;
    if (saved) messenger.showSnackBar(SnackBar(content: Text(await _completedMessage(scope, id, l))));
  } catch (e) {
    AppLogger.error('document_analyze', e);
    failed = true;
    if (context.mounted) {
      // Most likely the stored file is missing or could not be decrypted.
      await showErrorDialog(context, title: l.anzFailed, message: l.anzFileMissing, canRetry: false);
    }
  } finally {
    // The review screen deletes the copies when it closes.
    if (!handedOver) {
      for (final c in copies) {
        await scope.picker.discard(c);
      }
    }
    documentAnalysis.finish(id, failed: failed && !saved);
  }
  return saved;
}

/// "Analysis completed", and whose records it is now in. The save has already
/// succeeded, so a failed lookup only shortens the message.
Future<String> _completedMessage(AppScope scope, int id, AppLocalizations l) async {
  try {
    final record = await scope.documents.findById(id);
    return '${l.anzCompleted}. ${await savedToMessageFor(scope, record?.personId, l)}';
  } catch (e) {
    AppLogger.error('document_analyze_message', e);
    return l.anzCompleted;
  }
}

/// A record's analysis state and its one action. Sits outside the card's own
/// tap target, so a screen reader reaches the button. Shows nothing for a
/// record whose details were typed by hand.
class DocumentAnalysisBar extends StatelessWidget {
  const DocumentAnalysisBar({super.key, required this.document, this.onAnalyzed, this.padding = EdgeInsets.zero});

  final MedicalDocument document;

  /// Details were saved (the details screen reloads the record).
  final VoidCallback? onAnalyzed;
  final EdgeInsets padding;

  Future<void> _analyze(BuildContext context) async {
    if (await analyzeDocumentFlow(context, document)) onAnalyzed?.call();
  }

  @override
  Widget build(BuildContext context) {
    if (AppFeatures.fileOnlyRecords) {
      // File-only: no Analyze; while its type and date are read in the
      // background, say so (no values).
      final job = AppScope.of(context).documentReading;
      // Whose record it is, and a written date to confirm: both only on
      // the user's answer.
      final owner = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          RecordOwnerCheck(document: document, onChanged: onAnalyzed, padding: padding),
          DateSuggestionPrompt(document: document, onChanged: onAnalyzed, padding: padding),
        ],
      );
      if (job == null) return owner;
      return ListenableBuilder(
        listenable: job,
        builder: (context, _) {
          final state = job.stateOf(document);
          if (state == null) return owner;
          final l = context.l10n;
          final reading = state == DocumentReadingState.reading;
          return Padding(
            key: ValueKey('readingState-${document.id}'),
            padding: padding,
            child: Semantics(
              liveRegion: true,
              child: Row(
                children: [
                  ExcludeSemantics(
                    child: reading
                        ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(AppIcons.info, size: 18, color: AppColors.textSecondary),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Flexible(
                    child: Text(
                      reading ? l.foReading : l.foReadRetry,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    }
    return ListenableBuilder(
      listenable: documentAnalysis,
      builder: (context, _) {
        final status = documentAnalysis.statusOf(document);
        if (status == null) return const SizedBox.shrink();
        final l = context.l10n;
        final theme = Theme.of(context);
        final (Widget leading, String text, String? action) = switch (status) {
          DocumentAnalysisStatus.notAnalyzed => (const Icon(AppIcons.info, size: 18, color: AppColors.textSecondary), l.anzNotAnalyzed, l.anzAnalyze),
          DocumentAnalysisStatus.processing => (
              const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2)),
              l.anzProcessing,
              null,
            ),
          DocumentAnalysisStatus.completed => (const Icon(AppIcons.checkCircle, size: 18, color: AppColors.primary), l.anzCompleted, null),
          DocumentAnalysisStatus.failed => (const Icon(AppIcons.error, size: 18, color: AppColors.errorStrong), l.anzFailed, l.tryAgain),
        };
        return Padding(
          key: ValueKey('analysisBar-${document.id}'),
          padding: padding,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.sm,
            children: [
              Semantics(
                liveRegion: true,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ExcludeSemantics(child: leading),
                    const SizedBox(width: AppSpacing.sm),
                    Flexible(child: Text(text, style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary))),
                  ],
                ),
              ),
              if (action != null)
                FilledButton.tonal(
                  key: ValueKey('analyze-${document.id}'),
                  style: FilledButton.styleFrom(minimumSize: const Size(64, 48)),
                  onPressed: () => _analyze(context),
                  child: Text(action),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// File-only: whose record this is, once AI has read the patient name
/// printed on it. Never assigns anything itself.
/// - Unassigned with a printed name: "Confirm whose record this is".
/// - Filed for a member whose name differs from the printed one: the flag
///   "Name on document doesn't match (member) — check".
/// Both open [confirmRecordOwnerFlow]. Shows nothing otherwise, and never
/// shows the printed name itself (that is only on the confirmation step).
class RecordOwnerCheck extends StatelessWidget {
  const RecordOwnerCheck({super.key, required this.document, this.onChanged, this.padding = EdgeInsets.zero});

  final MedicalDocument document;
  final VoidCallback? onChanged;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final people = AppScope.of(context).people;
    final name = document.patientName;
    if (people == null || name == null || normalizePersonName(name).isEmpty) return const SizedBox.shrink();
    return StreamBuilder<List<Person>>(
      stream: people.watchAll(),
      builder: (context, snapshot) {
        final all = snapshot.data;
        if (all == null) return const SizedBox.shrink();
        final l = context.l10n;
        final String? flag;
        if (document.personId == null) {
          flag = null;
        } else {
          final person = all.where((p) => p.id == document.personId).firstOrNull;
          if (person == null || checkIdentity(name, person: person) != IdentityStatus.mismatch) {
            return const SizedBox.shrink();
          }
          flag = l.idOwnerMismatchFlag(person.name);
        }
        return Padding(
          key: ValueKey('ownerCheck-${document.id}'),
          padding: padding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(
                liveRegion: true,
                child: Row(
                  children: [
                    ExcludeSemantics(
                      child: Icon(
                        flag == null ? AppIcons.help : AppIcons.warning,
                        size: 18,
                        color: flag == null ? AppColors.textSecondary : AppColors.coral,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Flexible(
                      child: Text(
                        flag ?? l.idOwnerNameFound,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: flag == null ? AppColors.textSecondary : AppColors.text,
                              fontWeight: flag == null ? null : FontWeight.w600,
                            ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              FilledButton.tonal(
                key: ValueKey('confirmOwner-${document.id}'),
                style: FilledButton.styleFrom(minimumSize: const Size(64, 48)),
                onPressed: () async {
                  if (await confirmRecordOwnerFlow(context, document.id)) onChanged?.call();
                },
                child: Text(l.idConfirmOwner),
              ),
            ],
          ),
        );
      },
    );
  }
}
