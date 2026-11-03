import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/security/app_logger.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/icon_well.dart';
import '../../../core/widgets/motion.dart';
import '../../../core/widgets/states.dart';
import '../../../l10n/l10n.dart';
import '../../appointments/presentation/appointment_flows.dart';
import '../../documents/presentation/document_details_screen.dart';
import '../../documents/presentation/widgets/document_card.dart';
import '../../documents/presentation/widgets/page_thumbnail.dart';
import '../../people/domain/person.dart';
import '../../people/presentation/assign_records_screen.dart';
import '../domain/record_browse.dart';
import 'record_labels.dart';

/// Runs [load] and runs it again whenever records, hospitals or visits
/// change. Shows a skeleton the first time, a friendly error on failure.
class RecordsLoader<T> extends StatefulWidget {
  const RecordsLoader({
    super.key,
    required this.load,
    required this.builder,
    this.skeletonCount = 4,
    this.reloadOn,
  });

  final Future<T> Function() load;

  /// Loads again (keeping the shown value meanwhile) when this changes,
  /// e.g. the filters.
  final Object? reloadOn;
  final Widget Function(BuildContext context, T value) builder;
  final int skeletonCount;

  @override
  State<RecordsLoader<T>> createState() => _RecordsLoaderState<T>();
}

class _RecordsLoaderState<T> extends State<RecordsLoader<T>> {
  StreamSubscription<void>? _changes;
  T? _value;
  bool _loaded = false;
  bool _failed = false;
  int _run = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_changes == null) {
      _changes = AppScope.of(context).recordsBrowser?.changes.listen((_) => _reload());
      _reload();
    }
  }

  @override
  void didUpdateWidget(RecordsLoader<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.reloadOn != widget.reloadOn) _reload();
  }

  Future<void> _reload() async {
    final run = ++_run;
    try {
      final value = await widget.load();
      if (!mounted || run != _run) return;
      setState(() {
        _value = value;
        _loaded = true;
        _failed = false;
      });
    } catch (e) {
      AppLogger.error('records_browse_load', e);
      if (!mounted || run != _run) return;
      setState(() => _failed = true);
    }
  }

  @override
  void dispose() {
    _changes?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_failed && !_loaded) {
      return ErrorState(message: context.l10n.tlLoadError, onRetry: _reload);
    }
    if (!_loaded) return CardListSkeleton(count: widget.skeletonCount);
    return widget.builder(context, _value as T);
  }
}

/// A tappable soft card row: icon well, title, lines under it, chevron.
/// With [count], a record count line comes last: navy semibold after a
/// small blue dot when there are records; "No records" stays muted and the
/// icon well is greyed so empty tiles step back (still tappable).
class BrowseTile extends StatelessWidget {
  const BrowseTile({
    super.key,
    required this.icon,
    required this.title,
    this.lines = const [],
    this.trailing,
    this.onTap,
    this.iconColor = AppColors.primary,
    this.iconBackground = AppColors.lightBlue,
    this.footer,
    this.count,
    this.leading,
  });

  /// Shown in place of the icon well (a page thumbnail).
  final Widget? leading;

  final IconData icon;
  final String title;
  final List<String> lines;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Color iconColor;
  final Color iconBackground;

  /// Extra content under the lines (chips, actions).
  final Widget? footer;

  /// Records in this tile (shown as "3 records" / "No records").
  final int? count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final empty = count == 0;
    return PressScale(
      enabled: onTap != null,
      child: Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 72),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  leading ??
                      IconWell(
                        icon: icon,
                        color: empty ? AppColors.textSecondary : iconColor,
                        background: empty ? AppColors.hairline : iconBackground,
                      ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: theme.textTheme.titleMedium?.copyWith(color: AppColors.navy)),
                        for (final line in lines) ...[
                          const SizedBox(height: 2),
                          Text(line, style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
                        ],
                        if (count != null) ...[
                          const SizedBox(height: 2),
                          _CountLine(count: count!),
                        ],
                        if (footer != null) ...[const SizedBox(height: AppSpacing.sm), footer!],
                      ],
                    ),
                  ),
                  if (trailing != null) ...[const SizedBox(width: AppSpacing.sm), trailing!],
                  if (onTap != null && trailing == null)
                    const Padding(
                      padding: EdgeInsets.only(left: AppSpacing.xs, top: AppSpacing.sm),
                      child: Icon(AppIcons.chevronRight, color: AppColors.textSecondary),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "3 records" (navy, semibold, after a decorative blue dot) or "No
/// records" (muted). The words differ too, so colour is never the only cue.
class _CountLine extends StatelessWidget {
  const _CountLine({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium;
    final label = context.l10n.recCount(count);
    if (count == 0) {
      return Text(label, key: const ValueKey('recordCount'), style: style?.copyWith(color: AppColors.textSecondary));
    }
    return Row(
      children: [
        ExcludeSemantics(
          child: Container(
            key: const ValueKey('recordCountDot'),
            width: AppSpacing.sm,
            height: AppSpacing.sm,
            decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Flexible(
          child: Text(
            label,
            key: const ValueKey('recordCount'),
            style: style?.copyWith(color: AppColors.navy, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}

/// A list of tiles with screen gutters and a one-time staggered entrance.
/// The bottom padding clears the extended "Add record" button (and the
/// safe area under it) so the last tile can scroll fully above it.
class BrowseList extends StatelessWidget {
  const BrowseList({super.key, required this.children, this.header});

  final List<Widget> children;
  final List<Widget>? header;

  @override
  Widget build(BuildContext context) {
    final head = header ?? const [];
    return StaggerScope(
      child: ListView.separated(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.screen,
          AppSpacing.sm,
          AppSpacing.screen,
          AppSpacing.fabClearance + MediaQuery.paddingOf(context).bottom,
        ),
        itemCount: head.length + children.length,
        separatorBuilder: (_, i) => SizedBox(height: i < head.length ? AppSpacing.sm : AppSpacing.md),
        itemBuilder: (context, i) => i < head.length
            ? head[i]
            : StaggerItem(index: i - head.length, child: children[i - head.length]),
      ),
    );
  }
}

/// A small label with an icon, so meaning never rests on colour alone.
class InfoTag extends StatelessWidget {
  const InfoTag({super.key, required this.icon, required this.label, this.color = AppColors.textSecondary});

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: AppSpacing.xs),
        Flexible(child: Text(label, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: color))),
      ],
    );
  }
}

/// "20 October 2026 · Report date" or "Date not known".
String entryDateLine(RecordEntry e, AppLocalizations l) {
  final date = e.relevantDate.date;
  if (date == null) return l.recDateUnknown;
  final time = e.appointmentTime == null ? '' : ' · ${e.appointmentTime}';
  return '${formatLongDate(date)}$time · ${dateKindLabel(e.relevantDate.kind, l)}';
}

/// One record in a browse list: what it is, where, the date it is filed
/// under (and which kind of date), when it was added, how it was read,
/// and the visit it belongs to.
class RecordEntryCard extends StatelessWidget {
  const RecordEntryCard({
    super.key,
    required this.entry,
    this.visitName,
    this.onOpenVisit,
    this.inHospitalDateContext = false,
    this.showCategory = false,
  });

  final RecordEntry entry;

  /// Adds the record's category (a list across every category).
  final bool showCategory;

  /// Shown on a screen that already names the hospital and the date: the
  /// hospital and date lines are left out (an appointment keeps its time).
  final bool inHospitalDateContext;

  /// "Apollo Hospital 12 Jan 2026" when the record is in a visit.
  final String? visitName;
  final VoidCallback? onOpenVisit;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final e = entry;
    final isDoc = e.source == RecordSource.document;
    final hospital = e.hospitalName ?? e.printedHospital ?? l.recHospitalUnknown;
    final source = isDoc ? extractionLabel(e.extractionSource, e.extractionEngine, l) : null;
    final title = isDoc ? e.documentType!.displayTitle(e.title) : e.title;
    return BrowseTile(
      key: ValueKey('recordEntry-${e.source.name}-${e.id}'),
      icon: isDoc ? e.documentType!.icon : AppIcons.event,
      // A record of several photos shows its first page.
      leading: isDoc && e.pageCount > 1 && e.firstPageIsImage
          ? PageThumbnail(documentId: e.id, icon: e.documentType!.icon, revision: e.pageCount)
          : null,
      title: title,
      lines: [
        if (!isDoc) l.apptTitle,
        // The document type, unless the title already is just the type.
        if (isDoc && title != e.documentType!.displayLabel) e.documentType!.displayLabel,
        if (showCategory) e.category.label(l),
        if (isDoc && e.pageCount > 1) l.pagesCount(e.pageCount),
        if (!inHospitalDateContext) ...[hospital, entryDateLine(e, l)],
        if (inHospitalDateContext && e.appointmentTime != null) e.appointmentTime!,
        if (e.addedAt != null) l.recAddedOn(formatShortDate(e.addedAt!)),
        // Unassigned: whose name is printed on it, to help choose the person.
        if (isDoc && e.personId == null && (e.patientName?.trim().isNotEmpty ?? false))
          l.recNameOnDocument(e.patientName!.trim()),
      ],
      onTap: () => openRecordEntry(context, e),
      footer: Wrap(
        spacing: AppSpacing.md,
        runSpacing: AppSpacing.xs,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (source != null) InfoTag(icon: AppIcons.findInPage, label: source),
          // Only when there were details to check (not "Save file only").
          if (isDoc && e.openReviews > 0)
            InfoTag(icon: AppIcons.warning, label: l.frValuesToCheck(e.openReviews), color: AppColors.amber)
          else if (isDoc && e.hasDetails)
            InfoTag(icon: AppIcons.checkCircle, label: l.recCheckedByYou, color: AppColors.success),
          // Not assigned to anyone yet: assign it from here (the usual
          // person picker and identity checks).
          if (isDoc && e.personId == null && AppScope.of(context).people != null)
            Semantics(
              button: true,
              label: l.recAssignRecord(title),
              excludeSemantics: true,
              child: TextButton.icon(
                key: ValueKey('assignRecord-${e.id}'),
                style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                icon: const Icon(AppIcons.personAdd),
                label: Text(l.peopleAssign),
                onPressed: () => assignRecordFlow(context, e.id),
              ),
            ),
          if (visitName != null)
            ActionChip(
              avatar: const Icon(AppIcons.localHospital, size: 18),
              label: Text(l.recPartOfVisit(visitName!)),
              onPressed: onOpenVisit,
              materialTapTargetSize: MaterialTapTargetSize.padded,
            ),
        ],
      ),
    );
  }
}

/// Opens the records of one date at one hospital: a single record opens
/// straight away (its details), several open [openList].
Future<void> openRecordsOrSingle(BuildContext context, List<RecordEntry> records, VoidCallback openList) async {
  if (records.length == 1) return openRecordEntry(context, records.single);
  openList();
}

/// A breadcrumb app-bar title ("Kanimozhi · Lab reports · Apollo Hospital")
/// that wraps to two lines, the bar growing to fit. [truncated] tells the
/// screen the crumb still did not fit, so it can show it in full below.
class CrumbTitle {
  CrumbTitle._(this.text, this.height, this.truncated);

  /// [actions]: icon buttons the bar shows after the title.
  factory CrumbTitle.of(BuildContext context, String text, {int actions = 0}) {
    final theme = Theme.of(context);
    final style = theme.appBarTheme.titleTextStyle ?? theme.textTheme.titleLarge;
    final width = MediaQuery.sizeOf(context).width - kToolbarHeight * (1 + actions) - 2 * AppSpacing.screen;
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      locale: Localizations.maybeLocaleOf(context),
      maxLines: 2,
      ellipsis: '…',
    )..layout(maxWidth: math.max(width, 1));
    final result = CrumbTitle._(
      text,
      math.max(kToolbarHeight, painter.height + AppSpacing.lg),
      painter.didExceedMaxLines,
    );
    painter.dispose();
    return result;
  }

  final String text;
  final double height;
  final bool truncated;

  PreferredSizeWidget appBar({List<Widget>? actions}) => AppBar(
        toolbarHeight: height,
        title: Text(text, maxLines: 2, overflow: TextOverflow.ellipsis),
        actions: actions,
      );
}

/// Opens a document's details (loaded in full) or an appointment's.
Future<void> openRecordEntry(BuildContext context, RecordEntry e) async {
  if (e.source == RecordSource.appointment) {
    await openAppointment(context, e.id);
    return;
  }
  // Only while it still belongs to the person it was listed for.
  await openOwnedDocument(context, e.id, PersonFilter.ofOwner(e.personId));
}
