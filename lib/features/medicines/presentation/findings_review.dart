import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app_scope.dart';
import '../../../core/security/app_logger.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/states.dart';
import '../../../l10n/l10n.dart';
import '../../appointments/domain/appointment.dart';
import '../../appointments/domain/appointment_prefill.dart';
import '../../appointments/presentation/appointment_form_screen.dart';
import '../../documents/domain/medical_document.dart';
import '../../documents/presentation/document_details_screen.dart';
import '../../documents/presentation/document_viewer_screen.dart';
import '../../people/domain/person.dart';
import '../../people/presentation/assign_records_screen.dart';
import '../../processing/domain/full_reading_records.dart';
import '../../processing/domain/instruction_reading.dart';
import '../application/medicine_name_checks.dart';
import '../domain/dose_log.dart';
import '../domain/medication_plan.dart';
import '../domain/medicine_check.dart';
import '../domain/medicine_name_check.dart';
import 'medicines_tab.dart' show CompactNavCard;
import 'plan_setup_sheet.dart';

/// The family review workflow (v25) for what the background reading found
/// in documents: medicines and written follow-ups. Kept apart from the
/// document screens (doctors see the original only). Everything is labelled
/// as read by AI; nothing is created until the user checks it against the
/// original and confirms, and only then is the finding marked confirmed.

FindingReviewRecords? findingReviewRecordsOf(BuildContext context) => switch (AppScope.of(context).documents) {
      final FindingReviewRecords r => r,
      _ => null,
    };


String _docDate(MedicalDocument doc, AppLocalizations l) {
  final d = doc.documentDate;
  return d == null ? l.fndDateUnknown : formatLongDate(d);
}

/// The record a finding (or a reminder made from one) belongs to: its type
/// and date, whose record it is, and when it was uploaded. Tapping it opens
/// that record; "View page N" opens the original at that page.
class FindingSourceLink extends StatefulWidget {
  const FindingSourceLink({super.key, required this.document, this.page});

  final MedicalDocument document;
  final int? page;

  @override
  State<FindingSourceLink> createState() => _FindingSourceLinkState();
}

class _FindingSourceLinkState extends State<FindingSourceLink> {
  Stream<List<Person>>? _people;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _people = AppScope.of(context).people?.watchAll();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final document = widget.document;
    final page = widget.page;
    final type = document.type.displayLabel;
    final date = _docDate(document, l);
    final title = page == null ? l.fndFrom(type, date) : l.fndFromPage(type, date, page);
    return StreamBuilder<List<Person>>(
      stream: _people,
      builder: (context, snapshot) {
        final id = document.personId;
        final person = id == null ? null : snapshot.data?.where((p) => p.id == id).firstOrNull;
        final owner = id == null ? l.fndUnassignedGroup : l.detForName(person?.displayName ?? '');
        return Card(
          key: ValueKey('findingSource-${document.id}-${page ?? 0}'),
          margin: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ListTile(
                key: ValueKey('findingRecord-${document.id}'),
                leading: const Icon(AppIcons.description, color: AppColors.primary),
                title: Text(title, style: theme.textTheme.titleSmall),
                subtitle: Text('$owner\n${l.recAddedOn(formatShortDate(document.createdAt))}'),
                isThreeLine: true,
                trailing: const Icon(AppIcons.chevronRight, color: AppColors.primary),
                // Opens the record itself (type, date, person, original).
                onTap: () => Navigator.of(context)
                    .push(MaterialPageRoute<void>(builder: (_) => DocumentDetailsScreen(document: document))),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  key: ValueKey('findingViewPage-${document.id}-${page ?? 0}'),
                  icon: const Icon(AppIcons.openInNew, size: 18),
                  label: Text(page == null ? l.fndViewSourceNoPage : l.fndViewSource(page)),
                  onPressed: () => Navigator.of(context)
                      .push(MaterialPageRoute<void>(builder: (_) => DocumentViewerScreen(document: document, page: page))),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// [FindingSourceLink] for a stored link (plan or appointment): loads the
/// record first; shows nothing when it no longer exists.
class StoredFindingSourceLink extends StatelessWidget {
  const StoredFindingSourceLink({super.key, required this.documentId, this.page});

  final int documentId;
  final int? page;

  @override
  Widget build(BuildContext context) => FutureBuilder<MedicalDocument?>(
        future: AppScope.of(context).documents.findById(documentId),
        builder: (context, snap) =>
            snap.data == null ? const SizedBox.shrink() : FindingSourceLink(document: snap.data!, page: page),
      );
}

/// "3 items to review" on the reminders screen, for [person]. Nothing
/// when there is nothing to review.
class FindingsReviewBanner extends StatefulWidget {
  const FindingsReviewBanner({super.key, required this.person});

  final PersonFilter person;

  @override
  State<FindingsReviewBanner> createState() => _FindingsReviewBannerState();
}

class _FindingsReviewBannerState extends State<FindingsReviewBanner> {
  Stream<List<FindingForReview>>? _pending;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _pending ??= findingReviewRecordsOf(context)?.watchPendingReview();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<FindingForReview>>(
      stream: _pending,
      builder: (context, snap) {
        if (snap.hasError) AppLogger.error('findings_review_banner', snap.error!);
        final count = (snap.data ?? const []).where((f) => widget.person.matchesPersonId(f.document.personId)).length;
        if (count == 0) return const SizedBox.shrink();
        final l = context.l10n;
        final theme = Theme.of(context);
        // Its own section, before "Current medicines": one compact card.
        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: Semantics(
                  header: true,
                  child: Text(l.fndSectionToReview, style: theme.textTheme.titleMedium?.copyWith(color: AppColors.navy)),
                ),
              ),
              CompactNavCard(
                key: const ValueKey('findingsReviewBanner'),
                icon: AppIcons.factCheck,
                title: l.fndBannerTitle(count),
                subtitle: l.fndBannerBody,
                fill: AppColors.lightBlue,
                iconFill: AppColors.card,
                titleColor: AppColors.primary,
                onTap: () => Navigator.of(context)
                    .push(MaterialPageRoute<void>(builder: (_) => FindingsReviewScreen(person: widget.person))),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Pending findings: a compact header per source document (whose record,
/// its date, when it was uploaded, "View original") and a compact card per
/// finding with its status badge. Grouped by family member, then document.
class FindingsReviewScreen extends StatefulWidget {
  const FindingsReviewScreen({super.key, this.person = PersonFilter.all});

  final PersonFilter person;

  @override
  State<FindingsReviewScreen> createState() => _FindingsReviewScreenState();
}

class _FindingsReviewScreenState extends State<FindingsReviewScreen> {
  Stream<List<FindingForReview>>? _pending;
  Stream<List<Person>>? _people;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _pending ??= findingReviewRecordsOf(context)?.watchPendingReview();
    _people ??= AppScope.of(context).people?.watchAll();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final nameChecks = AppScope.of(context).nameChecks;
    return Scaffold(
      appBar: AppBar(title: Text(l.fndScreenTitle)),
      body: StreamBuilder<List<Person>>(
        stream: _people,
        builder: (context, peopleSnap) => StreamBuilder<List<FindingForReview>>(
          stream: _pending,
          builder: (context, snap) {
            if (snap.hasError) return ErrorState(message: l.fndSaveFailed);
            if (_pending != null && !snap.hasData) return const LoadingState();
            final items = (snap.data ?? const <FindingForReview>[])
                .where((f) => widget.person.matchesPersonId(f.document.personId))
                .toList();
            // Only the names of medicines still to be checked are looked up.
            nameChecks?.request([
              for (final f in items)
                if (f.finding.kind == FindingKind.medicine && f.finding.reviewStatus == FindingReviewStatus.pending)
                  f.finding.name,
            ]);
            final names = {for (final p in peopleSnap.data ?? const <Person>[]) p.id: p.displayName};
            // Family member -> document -> findings, keeping the stored order.
            final groups = <int?, Map<int, List<FindingForReview>>>{};
            for (final f in items) {
              groups.putIfAbsent(f.document.personId, () => {}).putIfAbsent(f.document.id, () => []).add(f);
            }
            Widget list() => ListView(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.lg, AppSpacing.xxl),
                  children: [
                    Text(l.fndScreenIntro,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
                    if (items.isEmpty) ...[
                      const SizedBox(height: AppSpacing.md),
                      EmptyNote(icon: AppIcons.taskAlt, title: l.fndEmptyTitle, message: l.fndEmptyMessage),
                    ],
                    for (final MapEntry(key: personId, value: docs) in groups.entries)
                      for (final findings in docs.values) ...[
                        const SizedBox(height: AppSpacing.lg),
                        _DocumentHeader(
                          document: findings.first.document,
                          owner: personId == null ? l.fndUnassignedGroup : (names[personId] ?? l.fndUnassignedGroup),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        for (final f in findings) _FindingCard(item: f),
                      ],
                  ],
                );
            return nameChecks == null ? list() : ListenableBuilder(listenable: nameChecks, builder: (context, child) => list());
          },
        ),
      ),
    );
  }
}

/// The record a group of findings came from, kept compact: whose record,
/// the type and date written on it, when it was uploaded, and "View
/// original". Tapping the text opens the record itself.
class _DocumentHeader extends StatelessWidget {
  const _DocumentHeader({required this.document, required this.owner});

  final MedicalDocument document;
  final String owner;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final doc = document;
    final muted = theme.textTheme.bodySmall?.copyWith(color: AppColors.textSecondary);
    return Container(
      key: ValueKey('findingDocHeader-${doc.id}'),
      decoration: BoxDecoration(
        color: AppColors.lightBlue,
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            key: ValueKey('findingRecord-${doc.id}'),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(AppTheme.radius)),
            onTap: () => Navigator.of(context)
                .push(MaterialPageRoute<void>(builder: (_) => DocumentDetailsScreen(document: doc))),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.md, AppSpacing.md, AppSpacing.xs),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 2),
                    child: Icon(AppIcons.description, size: 20, color: AppColors.primary),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(owner, style: theme.textTheme.titleSmall?.copyWith(color: AppColors.navy)),
                        Text(l.fndSourceTitle(doc.type.displayLabel, _docDate(doc, l)),
                            style: theme.textTheme.bodySmall?.copyWith(color: AppColors.text)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.md + 20 + AppSpacing.sm, 0, AppSpacing.xs, AppSpacing.xs),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.sm,
              children: [
                Text(l.recAddedOn(formatShortDate(doc.createdAt)), style: muted),
                TextButton.icon(
                  key: ValueKey('findingViewPage-${doc.id}-0'),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                  ),
                  icon: const Icon(AppIcons.openInNew, size: 18),
                  label: Text(l.fndViewOriginal),
                  onPressed: () => Navigator.of(context)
                      .push(MaterialPageRoute<void>(builder: (_) => DocumentViewerScreen(document: doc))),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The status badge of one finding on the review list.
enum FindingBadge { verified, needsReview, mismatch }

/// Verified only when the user confirmed it; Mismatch when the online name
/// check found nothing or another spelling; otherwise Needs review (also
/// while checking, offline, or when the check could not tell).
FindingBadge findingBadgeOf(DocumentFinding f, NameCheckState? nameCheck) {
  if (f.reviewStatus == FindingReviewStatus.confirmed) return FindingBadge.verified;
  if (f.kind == FindingKind.medicine &&
      f.reviewStatus == FindingReviewStatus.pending &&
      nameCheck?.result?.isMismatch == true) {
    return FindingBadge.mismatch;
  }
  return FindingBadge.needsReview;
}

String _badgeLabel(FindingBadge b, AppLocalizations l) => switch (b) {
      FindingBadge.verified => l.fndStatusVerified,
      FindingBadge.needsReview => l.fndStatusNeedsReview,
      FindingBadge.mismatch => l.fndStatusMismatch,
    };

/// A small tinted status pill (a status, not a button).
class FindingStatusBadge extends StatelessWidget {
  const FindingStatusBadge({super.key, required this.badge});

  final FindingBadge badge;

  @override
  Widget build(BuildContext context) {
    final (soft, strong, icon) = switch (badge) {
      FindingBadge.verified => (AppColors.successSoft, AppColors.success, AppIcons.checkCircle),
      FindingBadge.needsReview => (AppColors.amberSoft, AppColors.amber, AppIcons.factCheck),
      FindingBadge.mismatch => (AppColors.coralSoft, AppColors.coral, AppIcons.warning),
    };
    final label = _badgeLabel(badge, context.l10n);
    return Container(
      key: ValueKey('findingBadge-${badge.name}'),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 2),
      decoration: ShapeDecoration(color: soft, shape: const StadiumBorder()),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(child: Icon(icon, size: 14, color: strong)),
          const SizedBox(width: AppSpacing.xs),
          Flexible(
            child: Text(
              label,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(color: strong, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

/// "1-0-1" style patterns as parts of the day: three numbers are morning,
/// afternoon, night; four add evening. Null for anything else (shown as
/// written instead).
List<DayPart>? dayPartsOfPattern(String? frequency) {
  if (frequency == null) return null;
  final parts = frequency.trim().split(RegExp(r'\s*-\s*'));
  final amount = RegExp(r'^(\d+(\.\d+)?|½|¼|\d+/\d+)$');
  if (parts.length < 3 || parts.length > 4 || !parts.every(amount.hasMatch)) return null;
  final slots = parts.length == 3
      ? const [DayPart.morning, DayPart.afternoon, DayPart.night]
      : const [DayPart.morning, DayPart.afternoon, DayPart.evening, DayPart.night];
  final taken = [
    for (var i = 0; i < parts.length; i++)
      if (double.tryParse(parts[i]) != 0) slots[i],
  ];
  return taken.isEmpty ? null : taken;
}

/// One finding on the review list: the medicine name (or "Follow-up"), a
/// short "AI extracted · Not verified" line, what was read (never filled
/// in: missing details are named as not extracted), any warnings, and the
/// status badge. The whole card opens the check screen.
class _FindingCard extends StatelessWidget {
  const _FindingCard({required this.item});

  final FindingForReview item;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final f = item.finding;
    final medicine = f.kind == FindingKind.medicine;
    final badge = findingBadgeOf(f, medicine ? AppScope.of(context).nameChecks?.stateOf(f.name) : null);
    final muted = theme.textTheme.bodySmall?.copyWith(color: AppColors.textSecondary);
    final flags = _flags(f, l);
    final title = medicine ? (f.name ?? l.fndNotExtracted) : l.fndFollowUpLabel;

    final facts = <(String, String)>[];
    final missing = <String>[];
    if (medicine) {
      void fact(String label, String? value) =>
          value == null || value.trim().isEmpty ? missing.add(label) : facts.add((label, value.trim()));
      fact(l.fndFieldStrength, f.strength);
      fact(l.fndFieldDose, f.dose);
      final parts = dayPartsOfPattern(f.frequency);
      fact(
        l.fndFieldFrequency,
        parts == null ? f.frequency : '${parts.map((p) => p.labelIn(l)).join(' · ')} (${f.frequency!.trim()})',
      );
      fact(l.fndFieldDurationShort, f.duration);
    }

    return Card(
      key: ValueKey('finding-${f.id}'),
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      clipBehavior: Clip.antiAlias,
      child: Semantics(
        button: true,
        hint: medicine ? l.fndOpensCheck : null,
        child: InkWell(
          onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (_) => medicine ? MedicineVerifyScreen(item: item) : FollowUpReviewScreen(item: item),
          )),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.md, AppSpacing.xs, AppSpacing.md),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Icon(medicine ? AppIcons.medication : AppIcons.event, size: 20, color: AppColors.primary),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // The badge keeps its natural width (one line) up to
                      // half the row; the name takes the rest and wraps.
                      LayoutBuilder(
                        builder: (context, constraints) => Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: Text(title, style: theme.textTheme.titleMedium)),
                            const SizedBox(width: AppSpacing.sm),
                            ConstrainedBox(
                              constraints: BoxConstraints(maxWidth: constraints.maxWidth * 0.5),
                              child: FindingStatusBadge(badge: badge),
                            ),
                          ],
                        ),
                      ),
                      if (badge != FindingBadge.verified)
                        Text(l.fndAiExtracted, key: ValueKey('findingAiLine-${f.id}'), style: muted),
                      if (!medicine)
                        Padding(
                          padding: const EdgeInsets.only(top: AppSpacing.xs),
                          child: Text(_followUpLine(f, l), style: theme.textTheme.bodyMedium),
                        ),
                      if (medicine && facts.isEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: AppSpacing.xs),
                          child: Text(l.fndNoDetailsExtracted, key: ValueKey('findingFacts-${f.id}'), style: muted),
                        )
                      else if (medicine) ...[
                        const SizedBox(height: AppSpacing.xs),
                        Wrap(
                          key: ValueKey('findingFacts-${f.id}'),
                          spacing: AppSpacing.md,
                          runSpacing: 2,
                          children: [
                            for (final (label, value) in facts)
                              Text.rich(
                                TextSpan(children: [
                                  TextSpan(text: '$label ', style: muted),
                                  TextSpan(text: value, style: theme.textTheme.bodySmall?.copyWith(
                                    color: AppColors.text,
                                    fontWeight: FontWeight.w600,
                                  )),
                                ]),
                              ),
                          ],
                        ),
                        if (missing.isNotEmpty)
                          Text(l.fndNotExtractedFields(missing.join(', ')), style: muted),
                      ],
                      if (flags.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: AppSpacing.xs),
                          child: Text(flags.join(' · '), style: theme.textTheme.bodySmall?.copyWith(color: AppColors.coral)),
                        ),
                    ],
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.only(top: 2),
                  child: Icon(AppIcons.chevronRight, size: 20, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

List<String> _flags(DocumentFinding f, AppLocalizations l) => [
      if (f.handwritten) l.fndHandwritten else if (f.state == FindingState.unclear) l.fndUnclear,
      if (f.reviewReason == ReviewReason.conflict) l.fndConflict,
      if (f.context == MedicineContext.historical) l.fndHistorical,
      if (f.context == MedicineContext.discontinued) l.fndDiscontinued,
    ];

String _followUpLine(DocumentFinding f, AppLocalizations l) => switch (f.followUpDateKind) {
      FollowUpDateKind.explicit when f.followUpDate != null => l.fndFollowUpExplicit(formatLongDate(f.followUpDate!)),
      FollowUpDateKind.relative when f.timing != null => l.fndFollowUpRelative(f.timing!),
      FollowUpDateKind.none => l.fndFollowUpNoDate,
      _ => l.fndFollowUpUnclear,
    };

/// Shared top part: AI label, flags, the source link, and (for an
/// unassigned record) the person confirmation that must come first.
class _ReviewHeader extends StatelessWidget {
  const _ReviewHeader({required this.item, required this.onOwnerConfirmed});

  final FindingForReview item;
  final VoidCallback onOwnerConfirmed;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = item.finding;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(AppTheme.radius)),
          child: Row(
            children: [
              const Icon(AppIcons.warning, color: AppColors.coral),
              const SizedBox(width: 8),
              Expanded(child: Text(l.fndAiLabel, key: const ValueKey('fndAiLabel'), style: theme.textTheme.titleSmall)),
            ],
          ),
        ),
        for (final flag in _flags(f, l))
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(flag, style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.coral)),
          ),
        const SizedBox(height: 4),
        FindingSourceLink(document: item.document, page: f.page),
        if (f.evidenceText case final e?)
          Text('“$e”', style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary, fontStyle: FontStyle.italic)),
        if (item.document.personId == null) ...[
          const SizedBox(height: 12),
          Text(l.fndOwnerFirst, key: const ValueKey('fndOwnerFirst'), style: theme.textTheme.titleSmall),
          const SizedBox(height: 4),
          SecondaryButton(
            label: l.idConfirmOwner,
            icon: AppIcons.person,
            onPressed: () async {
              if (await confirmRecordOwnerFlow(context, item.document.id)) onOwnerConfirmed();
            },
          ),
        ],
      ],
    );
  }
}

Future<FindingForReview?> _reload(BuildContext context, FindingForReview item) async =>
    await findingReviewRecordsOf(context)?.findingForReview(item.finding.id!) ?? item;

Future<bool> _dismiss(BuildContext context, FindingForReview item) async {
  final repo = findingReviewRecordsOf(context);
  final messenger = ScaffoldMessenger.of(context);
  final l = context.l10n;
  try {
    await repo?.setFindingReviewStatus(item.finding.id!, FindingReviewStatus.dismissed);
    messenger.showSnackBar(SnackBar(content: Text(l.fndDismissed)));
    return true;
  } catch (e) {
    AppLogger.error('finding_dismiss', e);
    messenger.showSnackBar(SnackBar(content: Text(l.fndSaveFailed)));
    return false;
  }
}

/// Check one medicine against the original. Every field can be corrected;
/// a handwritten or unclear reading needs each field ticked; a past or
/// stopped medicine can only be dismissed; an older prescription asks if
/// it is still current. "Set up medicine reminder" opens the usual setup
/// sheet, and only its Save creates the plan (linked to the record, the
/// finding and its page).
class MedicineVerifyScreen extends StatefulWidget {
  const MedicineVerifyScreen({super.key, required this.item});

  final FindingForReview item;

  @override
  State<MedicineVerifyScreen> createState() => _MedicineVerifyScreenState();
}

class _MedicineVerifyScreenState extends State<MedicineVerifyScreen> {
  late FindingForReview _item = widget.item;
  late final DocumentFinding _f = widget.item.finding;
  late final _name = TextEditingController(text: _f.name ?? '');
  late final _strength = TextEditingController(text: _f.strength ?? '');
  late final _dose = TextEditingController(text: _f.dose ?? '');
  late final _frequency = TextEditingController(text: _f.frequency ?? '');
  late final _duration = TextEditingController(text: _f.duration ?? '');
  /// The single "I checked all the above details" box. Unticked to start,
  /// for every medicine, and cleared when a detail changes afterwards.
  bool _verified = false;
  bool _current = false;
  bool _saving = false;

  /// When to start: chosen by the user, never assumed.
  DateTime? _start;

  Future<void> _pickStart() async {
    final now = appNow();
    final picked = await showDatePicker(
      context: context,
      initialDate: _start ?? DateTime(now.year, now.month, now.day),
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 1, 12, 31),
      helpText: context.l10n.fndStartDate,
    );
    if (picked != null && mounted) setState(() => _start = picked);
  }

  @override
  void dispose() {
    for (final c in [_name, _strength, _dose, _frequency, _duration]) {
      c.dispose();
    }
    super.dispose();
  }

  bool get _past => _f.context == MedicineContext.historical || _f.context == MedicineContext.discontinued;

  bool get _stale => isOldPrescription(_item.document.documentDate, appNow());

  String? _orNull(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();

  MedicineCheck get _check => MedicineCheck(
        name: _name.text,
        strength: _orNull(_strength),
        dose: _orNull(_dose),
        frequency: _frequency.text,
        duration: _orNull(_duration),
        startDate: _start,
        verified: _verified,
      );

  /// The same rule the repository enforces when confirming.
  List<MedicineCheckProblem> get _problems => medicineCheckProblems(
        _check,
        assigned: _item.document.personId != null,
        pastMedicine: _past,
        oldPrescription: _stale,
        confirmedCurrent: _current,
      );

  bool get _canActivate => _problems.isEmpty && !_saving;

  Future<void> _activate() async {
    final scope = AppScope.of(context);
    final medicines = scope.medicines;
    final repo = findingReviewRecordsOf(context);
    final doc = _item.document;
    if (medicines == null || repo == null || doc.personId == null || _problems.isNotEmpty) return;
    final check = _check;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final l = context.l10n;
    String? join(List<String> parts) {
      final s = parts.map((p) => p.trim()).where((p) => p.isNotEmpty).join(' ');
      return s.isEmpty ? null : s;
    }

    final draft = await showPlanSetupSheet(
      context,
      initial: MedicationPlanDraft(
        medicineName: _name.text.trim(),
        startDate: _start ?? appNow(),
        personId: doc.personId,
        documentId: doc.id,
        dosage: join([_strength.text, _dose.text]),
      ),
      suggestion: PlanSuggestionInfo(
        writtenFrequency: _frequency.text.trim().isEmpty ? null : _frequency.text.trim(),
        writtenDuration: check.duration,
      ),
    );
    if (draft == null || !mounted) return;
    setState(() => _saving = true);
    try {
      await medicines.addPlan(draft.withSource(personId: doc.personId, documentId: doc.id, findingId: _f.id!, page: _f.page));
      await repo.confirmMedicineFinding(_f.id!, check, confirmedCurrent: _current);
      messenger.showSnackBar(SnackBar(content: Text(l.fndReminderSet)));
      navigator.pop();
    } catch (e) {
      AppLogger.error('finding_activate_medicine', e);
      messenger.showSnackBar(SnackBar(content: Text(l.fndSaveFailed)));
      if (mounted) setState(() => _saving = false);
    }
  }

  /// "Use this name" from the online name check: only fills the name field.
  /// The details have changed, so the box must be ticked (again) by hand.
  void _useName(String name) => setState(() {
        _name.text = name;
        _verified = false;
      });

  /// One input style for every reminder detail: same height, label above.
  Widget _field(String key, String label, TextEditingController c, {String? hint}) {
    final l = context.l10n;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: TextField(
        key: ValueKey('fndField-$key'),
        controller: c,
        textInputAction: TextInputAction.next,
        // A changed detail has not been checked yet.
        onChanged: (_) => setState(() => _verified = false),
        decoration: InputDecoration(
          labelText: label,
          hintText: hint ?? l.fndNotWritten,
          isDense: true,
          floatingLabelBehavior: FloatingLabelBehavior.always,
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }

  Widget _startDateField() {
    final l = context.l10n;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: InkWell(
        key: const ValueKey('fndStartDate'),
        borderRadius: BorderRadius.circular(4),
        onTap: _pickStart,
        child: InputDecorator(
          isEmpty: _start == null,
          decoration: InputDecoration(
            labelText: l.fndStartDateRequired,
            hintText: l.fndChooseDate,
            isDense: true,
            floatingLabelBehavior: FloatingLabelBehavior.always,
            border: const OutlineInputBorder(),
            suffixIcon: const Icon(AppIcons.event, color: AppColors.primary),
          ),
          child: _start == null ? null : Text(formatLongDate(_start!)),
        ),
      ),
    );
  }

  /// The details the single box covers, named so it is clear what was checked.
  String _coveredFields(AppLocalizations l) => [
        if (_name.text.trim().isNotEmpty) l.fndFieldName,
        if (_strength.text.trim().isNotEmpty) l.fndFieldStrength,
        if (_dose.text.trim().isNotEmpty) l.fndFieldDose,
        if (_frequency.text.trim().isNotEmpty) l.fndFieldFrequency,
        if (_duration.text.trim().isNotEmpty) l.fndFieldDurationShort,
        if (_start != null) l.fndStartDate,
      ].join(', ');

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final f = _f;
    final doc = _item.document;
    return Scaffold(
      appBar: AppBar(title: Text(l.fndMedicineTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, AppSpacing.lg),
        children: [
          // A. Source document.
          _SectionLabel(l.fndSectionSource),
          _SourceCard(
            document: doc,
            page: f.page,
            onOwnerConfirmed: () async {
              final fresh = await _reload(context, _item);
              if (mounted && fresh != null) setState(() => _item = fresh);
            },
          ),
          // B. What the AI read: shown apart from the editable details.
          _SectionLabel(l.fndSectionRead),
          _ReadByAiCard(finding: f, nameCheck: _NameCheckLine(name: f.name, onUseName: _useName)),
          if (_past)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.md),
              child: Text(l.fndPastNote, key: const ValueKey('fndPastNote'), style: theme.textTheme.bodyLarge),
            )
          else ...[
            // C. Reminder details: what the user checks and confirms.
            _SectionLabel(l.fndSectionReminder),
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, AppSpacing.sm),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _field('name', l.fndFieldNameRequired, _name),
                    _field('strength', l.fndFieldStrengthOptional, _strength),
                    _field('dose', l.fndFieldDoseOptional, _dose),
                    _field('frequency', l.fndFieldFrequencyRequired, _frequency),
                    _field('duration', l.fndFieldDuration, _duration, hint: l.fndDurationOptional),
                    _startDateField(),
                    const Divider(height: AppSpacing.lg),
                    // One box for the whole medicine, after all its details.
                    CheckboxListTile(
                      key: const ValueKey('fndVerifiedAll'),
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      value: _verified,
                      title: Text(l.fndCheckedAll, style: theme.textTheme.titleSmall),
                      subtitle: Text(
                        _verified
                            ? l.fndCheckedFields(_coveredFields(l))
                            : (f.unverified ? l.fndCheckedAllUnverified : l.fndCheckedAllHint),
                        key: const ValueKey('fndVerifiedState'),
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: _verified ? AppColors.primary : AppColors.textSecondary),
                      ),
                      onChanged: (v) => setState(() => _verified = v == true),
                    ),
                    if (_stale)
                      CheckboxListTile(
                        key: const ValueKey('fndStillCurrent'),
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        value: _current,
                        title: Text(l.fndOldDocument(_docDate(doc, l)), style: theme.textTheme.titleSmall),
                        subtitle: Text(l.fndStillCurrent, style: theme.textTheme.bodySmall),
                        onChanged: (v) => setState(() => _current = v == true),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
      // Always in reach, whatever the screen size.
      bottomNavigationBar: SafeArea(
        child: Container(
          decoration: const BoxDecoration(
            color: AppColors.card,
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, AppSpacing.xs),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!_past && _problems.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: Text(
                    l.fndFillRequired,
                    key: const ValueKey('fndFillRequired'),
                    style: theme.textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
                  ),
                ),
              if (!_past)
                PrimaryButton(
                  key: const ValueKey('fndActivate'),
                  label: l.fndSetUpReminder,
                  icon: AppIcons.alarmAdd,
                  loading: _saving,
                  onPressed: _canActivate ? _activate : null,
                ),
              TextButton.icon(
                key: const ValueKey('fndDismiss'),
                icon: const Icon(AppIcons.close),
                label: Text(l.fndDismiss),
                onPressed: _saving
                    ? null
                    : () async {
                        final navigator = Navigator.of(context);
                        if (await _dismiss(context, _item)) navigator.pop();
                      },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A small heading above each section of the medicine check.
class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(AppSpacing.xs, AppSpacing.lg, 0, AppSpacing.sm),
        child: Semantics(
          header: true,
          child: Text(
            text,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(color: AppColors.textSecondary),
          ),
        ),
      );
}

/// A. The record the medicine was read from: type, date, whose record and
/// page. Tap to open the record; "View original" opens it at the page.
class _SourceCard extends StatefulWidget {
  const _SourceCard({required this.document, required this.page, required this.onOwnerConfirmed});

  final MedicalDocument document;
  final int? page;
  final VoidCallback onOwnerConfirmed;

  @override
  State<_SourceCard> createState() => _SourceCardState();
}

class _SourceCardState extends State<_SourceCard> {
  Stream<List<Person>>? _people;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _people = AppScope.of(context).people?.watchAll();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final doc = widget.document;
    final page = widget.page;
    return StreamBuilder<List<Person>>(
      stream: _people,
      builder: (context, snapshot) {
        final id = doc.personId;
        final person = id == null ? null : snapshot.data?.where((p) => p.id == id).firstOrNull;
        final owner = id == null ? l.fndUnassignedGroup : l.detForName(person?.displayName ?? '');
        return Card(
          key: ValueKey('findingSource-${doc.id}-${page ?? 0}'),
          margin: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              InkWell(
                key: ValueKey('findingRecord-${doc.id}'),
                onTap: () => Navigator.of(context)
                    .push(MaterialPageRoute<void>(builder: (_) => DocumentDetailsScreen(document: doc))),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.sm, AppSpacing.sm),
                  child: Row(
                    children: [
                      const Icon(AppIcons.description, color: AppColors.primary),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(l.fndSourceTitle(doc.type.displayLabel, _docDate(doc, l)), style: theme.textTheme.titleSmall),
                            const SizedBox(height: 2),
                            Text(
                              page == null ? owner : l.fndOwnerAndPage(owner, page),
                              style: theme.textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                      ),
                      const Icon(AppIcons.chevronRight, color: AppColors.primary),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.md),
                child: OutlinedButton.icon(
                  key: ValueKey('findingViewPage-${doc.id}-${page ?? 0}'),
                  icon: const Icon(AppIcons.openInNew, size: 18),
                  label: Text(page == null ? l.fndViewOriginal : l.fndViewOriginalPage(page)),
                  onPressed: () => Navigator.of(context)
                      .push(MaterialPageRoute<void>(builder: (_) => DocumentViewerScreen(document: doc, page: page))),
                ),
              ),
              if (id == null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(l.fndOwnerFirst, key: const ValueKey('fndOwnerFirst'), style: theme.textTheme.titleSmall),
                      const SizedBox(height: AppSpacing.xs),
                      SecondaryButton(
                        label: l.idConfirmOwner,
                        icon: AppIcons.person,
                        onPressed: () async {
                          if (await confirmRecordOwnerFlow(context, doc.id)) widget.onOwnerConfirmed();
                        },
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// B. What the AI read, kept apart from the editable details: the name as
/// read, the exact text it came from, and why it needs checking.
class _ReadByAiCard extends StatelessWidget {
  const _ReadByAiCard({required this.finding, this.nameCheck});

  final DocumentFinding finding;

  /// The online name check line (shows nothing when not available).
  final Widget? nameCheck;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final f = finding;
    final flags = _flags(f, l);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.lightBlue,
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(AppIcons.warning, size: 18, color: AppColors.coral),
              const SizedBox(width: AppSpacing.sm),
              Expanded(child: Text(l.fndAiLabel, key: const ValueKey('fndAiLabel'), style: theme.textTheme.labelLarge)),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(f.name ?? l.fndNotWritten, style: theme.textTheme.titleMedium),
          ?nameCheck,
          if (f.evidenceText case final e?) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(l.fndWrittenOnPrescription, style: theme.textTheme.labelSmall?.copyWith(color: AppColors.textSecondary)),
            const SizedBox(height: 2),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.border),
              ),
              child: Text('“$e”', style: theme.textTheme.bodyMedium?.copyWith(fontStyle: FontStyle.italic)),
            ),
          ],
          if (flags.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                for (final flag in flags)
                  Chip(
                    label: Text(flag),
                    labelStyle: theme.textTheme.labelMedium?.copyWith(color: AppColors.coral),
                    visualDensity: VisualDensity.compact,
                    backgroundColor: AppColors.card,
                    side: const BorderSide(color: AppColors.border),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Opens a name-check source in the browser. Replaceable in tests.
@visibleForTesting
Future<bool> Function(Uri url) openNameCheckSource =
    (url) => launchUrl(url, mode: LaunchMode.externalApplication);

/// "Name check" inside "Read by AI": what the online look-up of the name as
/// read found. Only a hint: it never ticks the box or sets anything up;
/// "Use this name" only fills the name field. Nothing when cloud AI is off.
class _NameCheckLine extends StatefulWidget {
  const _NameCheckLine({required this.name, required this.onUseName});

  final String? name;
  final ValueChanged<String> onUseName;

  @override
  State<_NameCheckLine> createState() => _NameCheckLineState();
}

class _NameCheckLineState extends State<_NameCheckLine> {
  MedicineNameChecks? _checks;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final checks = AppScope.of(context).nameChecks;
    if (checks != _checks) {
      _checks = checks;
      checks?.request([widget.name]);
    }
  }

  @override
  Widget build(BuildContext context) {
    final checks = _checks;
    if (checks == null) return const SizedBox.shrink();
    return ListenableBuilder(listenable: checks, builder: (context, _) => _line(context, checks.stateOf(widget.name)));
  }

  Widget _line(BuildContext context, NameCheckState? state) {
    if (state == null) return const SizedBox.shrink();
    final l = context.l10n;
    final theme = Theme.of(context);
    final r = state.result;
    final asRead = widget.name?.trim() ?? '';
    final (IconData icon, Color color, String text) = switch (r?.status) {
      null => (AppIcons.search, AppColors.textSecondary, l.fndNameChecking),
      NameCheckStatus.found => (
          AppIcons.checkCircle,
          AppColors.success,
          r!.generic != null && r.generic!.toLowerCase() != (r.matchedName ?? asRead).toLowerCase()
              ? l.fndNameFoundGeneric(r.matchedName ?? asRead, r.generic!)
              : l.fndNameFound(r.matchedName ?? asRead),
        ),
      NameCheckStatus.differentSpelling => (AppIcons.spellcheck, AppColors.coral, l.fndNameDidYouMean(r!.matchedName!)),
      NameCheckStatus.notFound => (AppIcons.warning, AppColors.coral, l.fndNameNotFound),
      NameCheckStatus.unclear => (AppIcons.cloudOff, AppColors.textSecondary, l.fndNameUnclear),
    };
    final sources = r?.status == NameCheckStatus.found ? r!.sources.take(3).toList() : const <NameCheckSource>[];
    return Container(
      key: const ValueKey('fndNameCheck'),
      width: double.infinity,
      margin: const EdgeInsets.only(top: AppSpacing.sm),
      padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.sm, AppSpacing.md, AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l.fndNameCheck, style: theme.textTheme.labelSmall?.copyWith(color: AppColors.textSecondary)),
          const SizedBox(height: 2),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 3),
                child: ExcludeSemantics(child: Icon(icon, size: 16, color: color)),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  child: Text(text, key: const ValueKey('fndNameCheckText'), style: theme.textTheme.bodyMedium),
                ),
              ),
            ],
          ),
          if (sources.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(left: 16 + AppSpacing.sm),
              child: Wrap(
                spacing: AppSpacing.md,
                children: [
                  for (final (i, s) in sources.indexed)
                    Semantics(
                      link: true,
                      label: l.fndNameOpenSource(_site(s.url)),
                      excludeSemantics: true,
                      child: InkWell(
                        key: ValueKey('fndNameSource-$i'),
                        onTap: () async {
                          try {
                            await openNameCheckSource(s.url);
                          } catch (e) {
                            AppLogger.error('name_check_open_source', e);
                          }
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                          child: Text(
                            _site(s.url),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppColors.primary,
                              decoration: TextDecoration.underline,
                              decorationColor: AppColors.primary,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          if (r?.status == NameCheckStatus.differentSpelling)
            Padding(
              padding: const EdgeInsets.only(left: 16),
              child: TextButton.icon(
                key: const ValueKey('fndUseSuggestedName'),
                style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                icon: const Icon(AppIcons.edit, size: 18),
                label: Text(l.fndNameUseSuggestion),
                onPressed: () => widget.onUseName(r!.matchedName!),
              ),
            ),
          if (r != null && r.status != NameCheckStatus.unclear)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(l.fndNameHintOnly, style: theme.textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
            ),
        ],
      ),
    );
  }

  static String _site(Uri url) => url.host.startsWith('www.') ? url.host.substring(4) : url.host;
}

/// Check a written follow-up. "Schedule appointment" opens the usual
/// appointment form (an explicit written date is prefilled; otherwise the
/// user picks one there); only its Save creates the appointment.
class FollowUpReviewScreen extends StatefulWidget {
  const FollowUpReviewScreen({super.key, required this.item});

  final FindingForReview item;

  @override
  State<FollowUpReviewScreen> createState() => _FollowUpReviewScreenState();
}

class _FollowUpReviewScreenState extends State<FollowUpReviewScreen> {
  late FindingForReview _item = widget.item;

  Future<void> _schedule() async {
    final repo = findingReviewRecordsOf(context);
    final doc = _item.document;
    final f = _item.finding;
    if (repo == null || doc.personId == null) return;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final l = context.l10n;
    final notes = [f.department, f.text, f.timing].whereType<String>().join('\n');
    final appointment = await navigator.push<Appointment>(MaterialPageRoute(
      builder: (_) => AppointmentFormScreen.create(
        prefill: AppointmentPrefill(
          date: f.followUpDateKind == FollowUpDateKind.explicit ? f.followUpDate : null,
          doctor: f.doctor,
          hospital: f.hospital,
          personId: doc.personId,
          notes: notes.isEmpty ? null : notes,
          sourceDocumentId: doc.id,
          sourceDocumentLabel: sourceDocumentLabel(doc),
          sourceFindingId: f.id,
          sourcePage: f.page,
        ),
        sourceDocument: doc,
      ),
    ));
    if (appointment == null || !mounted) return;
    try {
      await repo.setFindingReviewStatus(f.id!, FindingReviewStatus.confirmed);
      messenger.showSnackBar(SnackBar(content: Text(l.fndScheduled)));
      navigator.pop();
    } catch (e) {
      AppLogger.error('finding_activate_follow_up', e);
      messenger.showSnackBar(SnackBar(content: Text(l.fndSaveFailed)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final f = _item.finding;
    Widget row(String label, String? value) => Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: theme.textTheme.labelLarge?.copyWith(color: AppColors.textSecondary)),
              Text(value ?? l.fndNotWritten, style: theme.textTheme.bodyLarge),
            ],
          ),
        );
    return Scaffold(
      appBar: AppBar(title: Text(l.fndFollowUpTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          _ReviewHeader(
            item: _item,
            onOwnerConfirmed: () async {
              final fresh = await _reload(context, _item);
              if (mounted && fresh != null) setState(() => _item = fresh);
            },
          ),
          const SizedBox(height: 8),
          Text(_followUpLine(f, l), key: const ValueKey('fndFollowUpLine'), style: theme.textTheme.titleMedium),
          if (f.followUpDateKind != FollowUpDateKind.explicit)
            Text(l.fndPickDateNote, style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
          row(l.fndFieldDoctor, f.doctor),
          row(l.fndFieldDepartment, f.department),
          row(l.fndFieldHospital, f.hospital),
          row(l.fndFieldInstructions, f.text),
          const SizedBox(height: 16),
          PrimaryButton(
            key: const ValueKey('fndSchedule'),
            label: l.fndScheduleVisit,
            icon: AppIcons.event,
            onPressed: _item.document.personId == null || AppScope.of(context).appointments == null ? null : _schedule,
          ),
          const SizedBox(height: 8),
          SecondaryButton(
            key: const ValueKey('fndDismiss'),
            label: l.fndDismiss,
            icon: AppIcons.close,
            onPressed: () async {
              final navigator = Navigator.of(context);
              if (await _dismiss(context, _item)) navigator.pop();
            },
          ),
        ],
      ),
    );
  }
}
