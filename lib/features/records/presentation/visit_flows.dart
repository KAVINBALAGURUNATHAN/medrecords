import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/security/app_logger.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/confirmation_dialog.dart';
import '../../../core/widgets/icon_well.dart';
import '../../../l10n/l10n.dart';
import '../domain/hospital.dart';
import '../domain/record_browse.dart';
import 'record_labels.dart';
import 'visit_screen.dart';

void _snack(BuildContext context, String message) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));

/// Opens a hospital visit.
Future<void> openVisit(BuildContext context, int visitId) =>
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => HospitalVisitScreen(visitId: visitId)));

/// "Apollo Hospital 12 Jan 2026" for each of [visitIds] that exists.
Future<Map<int, String>> loadVisitNames(AppScope scope, Iterable<int> visitIds, AppLocalizations l) async {
  final visits = scope.hospitalVisits;
  if (visits == null) return const {};
  final names = <int, String>{};
  final hospitalNames = <int, String?>{};
  for (final id in visitIds.toSet()) {
    final v = await visits.findById(id);
    if (v == null) continue;
    final hid = v.hospitalId;
    String? hospital;
    if (hid != null) {
      hospital = hospitalNames.containsKey(hid)
          ? hospitalNames[hid]
          : (hospitalNames[hid] = (await scope.hospitals?.findById(hid))?.name);
    }
    names[id] = visitShortName(hospital, v.visitDate, l);
  }
  return names;
}

/// Links [entries] to [visitId]; returns false and tells the user when a
/// record belongs to someone else.
Future<bool> _linkAll(BuildContext context, int visitId, Iterable<RecordEntry> entries) async {
  final visits = AppScope.of(context).hospitalVisits!;
  final l = context.l10n;
  try {
    for (final e in entries) {
      if (e.source == RecordSource.document) {
        await visits.linkDocument(visitId, e.id);
      } else {
        await visits.linkAppointment(visitId, e.id);
      }
    }
    return true;
  } on CrossPatientLinkException catch (e) {
    AppLogger.error('visit_link_cross_patient', e);
    if (context.mounted) _snack(context, l.recCrossPatient);
    return false;
  } catch (e) {
    AppLogger.error('visit_link', e);
    if (context.mounted) _snack(context, l.recVisitFailed);
    return false;
  }
}

/// "Create visit from these records" on a Hospital screen date group:
/// one new visit of [personId] at the hospital on [date] with the records
/// not yet in a visit.
Future<void> createVisitFromEntries(
  BuildContext context, {
  required int personId,
  required int? hospitalId,
  required DateTime? date,
  required List<RecordEntry> entries,
}) async {
  final visits = AppScope.of(context).hospitalVisits;
  if (visits == null) return;
  final l = context.l10n;
  try {
    final visit = await visits.create(personId: personId, hospitalId: hospitalId, visitDate: date);
    if (!context.mounted) return;
    final ok = await _linkAll(context, visit.id, entries.where((e) => e.hospitalVisitId == null));
    if (ok && context.mounted) _snack(context, l.recVisitCreated);
  } catch (e) {
    AppLogger.error('visit_create', e);
    if (context.mounted) _snack(context, l.recVisitFailed);
  }
}

/// The "look like one visit" suggestion, confirmed by the user (records
/// are never linked without asking).
Future<bool> confirmVisitSuggestion(BuildContext context, VisitSuggestion s) async {
  final scope = AppScope.of(context);
  final visits = scope.hospitalVisits;
  if (visits == null) return false;
  final l = context.l10n;
  final ok = await showConfirmationDialog(
    context,
    title: l.recLinkConfirmTitle,
    message: l.recLinkConfirmBody,
    confirmLabel: l.recLink,
  );
  if (!ok || !context.mounted) return false;
  try {
    final visit = await visits.create(personId: s.personId, hospitalId: s.hospitalId, visitDate: s.date);
    for (final id in s.documentIds) {
      await visits.linkDocument(visit.id, id);
    }
    for (final id in s.appointmentIds) {
      await visits.linkAppointment(visit.id, id);
    }
    if (context.mounted) _snack(context, l.recVisitLinked);
    return true;
  } on CrossPatientLinkException catch (e) {
    AppLogger.error('visit_suggestion_cross_patient', e);
    if (context.mounted) _snack(context, l.recCrossPatient);
  } catch (e) {
    AppLogger.error('visit_suggestion', e);
    if (context.mounted) _snack(context, l.recVisitFailed);
  }
  return false;
}

/// What "Add to a visit…" works on.
class VisitTarget {
  const VisitTarget.document(this.id, {required this.personId, this.hospitalId, this.date}) : isDocument = true;
  const VisitTarget.appointment(this.id, {required this.personId, this.hospitalId, this.date}) : isDocument = false;

  final bool isDocument;
  final int id;

  /// Owner of the record; null = unassigned (cannot be in a visit).
  final int? personId;

  /// Used for a new visit.
  final int? hospitalId;
  final DateTime? date;
}

/// "Add to a visit…": choose one of the person's visits or start a new
/// one (at the record's hospital and date). A record of someone else is
/// refused with a message.
Future<void> addToVisit(BuildContext context, VisitTarget target) async {
  final scope = AppScope.of(context);
  final visits = scope.hospitalVisits;
  final l = context.l10n;
  if (visits == null) return;
  final personId = target.personId;
  if (personId == null) {
    _snack(context, l.recNeedsPerson);
    return;
  }
  final List<HospitalVisit> list;
  final Map<int, String> names;
  try {
    list = await visits.watchForPerson(personId).first;
    if (!context.mounted) return;
    names = await loadVisitNames(scope, list.map((v) => v.id), l);
  } catch (e) {
    AppLogger.error('visit_list', e);
    if (context.mounted) _snack(context, l.recVisitFailed);
    return;
  }
  if (!context.mounted) return;
  const newVisit = -1;
  final choice = await showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    sheetAnimationStyle: AppMotion.sheetStyle,
    builder: (context) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(0, AppSpacing.lg, 0, AppSpacing.lg),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
            child: Semantics(
              header: true,
              child: Text(l.recAddToVisitTitle, style: Theme.of(context).textTheme.titleLarge),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          if (list.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen, vertical: AppSpacing.sm),
              child: Text(l.recNoVisitsYet, style: Theme.of(context).textTheme.bodyLarge),
            ),
          for (final v in list)
            ListTile(
              key: ValueKey('visitOption-${v.id}'),
              leading: const IconWell(icon: AppIcons.localHospital),
              title: Text(names[v.id] ?? l.recVisitUnnamed),
              subtitle: v.notes == null ? null : Text(v.notes!, maxLines: 2, overflow: TextOverflow.ellipsis),
              onTap: () => Navigator.pop(context, v.id),
            ),
          ListTile(
            key: const ValueKey('visitOption-new'),
            leading: const IconWell(icon: AppIcons.add),
            title: Text(l.recNewVisit),
            onTap: () => Navigator.pop(context, newVisit),
          ),
        ],
      ),
    ),
  );
  if (choice == null || !context.mounted) return;
  try {
    final visitId = choice == newVisit
        ? (await visits.create(personId: personId, hospitalId: target.hospitalId, visitDate: target.date)).id
        : choice;
    if (target.isDocument) {
      await visits.linkDocument(visitId, target.id);
    } else {
      await visits.linkAppointment(visitId, target.id);
    }
    if (context.mounted) _snack(context, l.recAddedToVisit);
  } on CrossPatientLinkException catch (e) {
    AppLogger.error('visit_add_cross_patient', e);
    if (context.mounted) _snack(context, l.recCrossPatient);
  } catch (e) {
    AppLogger.error('visit_add', e);
    if (context.mounted) _snack(context, l.recVisitFailed);
  }
}

/// On record details: "Same visit: 3 records · View" when the record is
/// in a visit, and an "Add to a visit…" button. Reads the record's
/// current visit itself, so it updates after "Add to a visit…".
class RecordVisitSection extends StatefulWidget {
  const RecordVisitSection({super.key, required this.target});

  final VisitTarget target;

  @override
  State<RecordVisitSection> createState() => _RecordVisitSectionState();
}

class _RecordVisitSectionState extends State<RecordVisitSection> {
  Future<(int, int)?>? _visit;

  /// (visit id, records in it), or null when not in a visit.
  Future<(int, int)?> _find() async {
    final scope = AppScope.of(context);
    final visits = scope.hospitalVisits;
    if (visits == null) return null;
    final t = widget.target;
    final visitId = t.isDocument
        ? (await scope.documents.findById(t.id))?.hospitalVisitId
        : (await scope.appointments?.findById(t.id))?.hospitalVisitId;
    if (visitId == null) return null;
    final c = await visits.contents(visitId);
    return c == null ? null : (visitId, c.documents.length + c.appointments.length);
  }

  void _refresh() {
    if (mounted) setState(() => _visit = _find());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _visit ??= _find();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return FutureBuilder<(int, int)?>(
      future: _visit,
      builder: (context, snap) {
        final visit = snap.data;
        return Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (visit != null)
              ActionChip(
                key: const ValueKey('sameVisitChip'),
                avatar: const Icon(AppIcons.localHospital, size: 18),
                label: Text('${l.recSameVisit(visit.$2)} · ${l.apptView}'),
                onPressed: () async {
                  await openVisit(context, visit.$1);
                  _refresh();
                },
                materialTapTargetSize: MaterialTapTargetSize.padded,
              ),
            TextButton.icon(
              key: const ValueKey('addToVisit'),
              onPressed: () async {
                await addToVisit(context, widget.target);
                _refresh();
              },
              icon: const Icon(AppIcons.add),
              label: Text(l.recAddToVisit),
            ),
          ],
        );
      },
    );
  }
}

/// "12 January 2026" or "Date not known".
String visitDateLabel(DateTime? d, AppLocalizations l) => d == null ? l.recDateUnknown : formatLongDate(d);
