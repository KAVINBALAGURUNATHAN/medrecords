import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/security/app_logger.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/states.dart';
import '../../../l10n/l10n.dart';
import '../../documents/domain/medical_document.dart';
import '../../documents/presentation/widgets/document_card.dart';
import '../domain/person.dart';
import 'identity_widgets.dart';
import 'person_widgets.dart';

/// A gentle note on Records (everyone shown): "3 records are not assigned
/// to anyone · Assign". Closable.
class UnassignedRecordsBanner extends StatelessWidget {
  const UnassignedRecordsBanner({super.key, required this.count, required this.onAssign, required this.onClose});

  final int count;
  final VoidCallback onAssign;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 4, AppSpacing.screen, 4),
      child: Container(
        key: const ValueKey('unassignedBanner'),
        decoration: BoxDecoration(
          color: AppColors.lightBlue,
          borderRadius: BorderRadius.circular(AppTheme.radius),
          border: Border.all(color: AppColors.border),
        ),
        padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const ExcludeSemantics(child: Icon(AppIcons.info, color: AppColors.primary)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l.peopleUnassignedBanner(count),
                    style: theme.textTheme.bodyLarge?.copyWith(color: AppColors.navy),
                  ),
                ),
                IconButton(
                  tooltip: l.close,
                  icon: const Icon(AppIcons.close, color: AppColors.textSecondary),
                  onPressed: onClose,
                ),
              ],
            ),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton.icon(
                style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                icon: const Icon(AppIcons.personAdd),
                label: Text(l.peopleAssign),
                onPressed: onAssign,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Assign" on one unassigned record: choose the family member (members
/// matching the name on the record are suggested), then the same identity
/// checks as everywhere else (a record naming someone else needs the
/// warning and an explicit confirmation). True when it was assigned.
Future<bool> assignRecordFlow(BuildContext context, int documentId) async {
  final scope = AppScope.of(context);
  final repo = scope.people;
  if (repo == null) return false;
  final messenger = ScaffoldMessenger.of(context);
  final l = context.l10n;
  final doc = await scope.documents.findById(documentId);
  if (doc == null || !context.mounted) return false;
  final choice = await showPersonPicker(
    context,
    repository: repo,
    current: PersonFilter.forDocument(doc),
    documentName: doc.patientName,
  );
  final id = choice?.personId;
  if (id == null || id == doc.personId || !context.mounted) return false;
  final people = await repo.watchAll().first;
  if (!context.mounted) return false;
  final person = people.where((p) => p.id == id).firstOrNull;
  final identity = await resolveReassignment(context, patientNames: [doc.patientName], person: person);
  if (identity == null || !context.mounted) return false;
  try {
    await scope.documents.assignPerson(doc.id, id, identity: identity);
    messenger.showSnackBar(SnackBar(content: Text(l.peopleAssigned(1, person?.name ?? l.peopleUnknown))));
    return true;
  } catch (e) {
    AppLogger.error('assign_record', e);
    messenger.showSnackBar(SnackBar(content: Text(l.peopleAssignFailed)));
    return false;
  }
}

/// Quick assign: tick records that are not assigned to anyone, then choose
/// whose they are.
class AssignRecordsScreen extends StatefulWidget {
  const AssignRecordsScreen({super.key});

  @override
  State<AssignRecordsScreen> createState() => _AssignRecordsScreenState();
}

class _AssignRecordsScreenState extends State<AssignRecordsScreen> {
  Stream<List<MedicalDocument>>? _documents;
  final _selected = <int>{};
  bool _busy = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The screen lists only records without a person: only those are
    // loaded (filtered in SQL).
    _documents ??= AppScope.of(context).documents.watchSummaries(person: PersonFilter.unassigned);
  }

  Future<void> _assign(List<MedicalDocument> unassigned) async {
    final scope = AppScope.of(context);
    final repo = scope.people;
    if (repo == null) return;
    final messenger = ScaffoldMessenger.of(context);
    final l = context.l10n;
    final chosenDocs = [for (final d in unassigned) if (_selected.contains(d.id)) d];
    final names = {for (final d in chosenDocs) d.patientName}.toList();
    final choice = await showPersonPicker(
      context,
      repository: repo,
      current: PersonFilter.unassigned,
      // One name across the selection: suggest the members it matches.
      documentName: names.length == 1 ? names.single : null,
    );
    final id = choice?.personId;
    if (id == null || !mounted) return;
    final people = await repo.watchAll().first;
    if (!mounted) return;
    // Records naming someone else need the warning and explicit confirmation.
    final identity = await resolveReassignment(
      context,
      patientNames: [for (final d in chosenDocs) d.patientName],
      person: people.where((p) => p.id == id).firstOrNull,
    );
    if (identity == null || !mounted) return;
    setState(() => _busy = true);
    final ids = [for (final d in chosenDocs) d.id];
    try {
      for (final docId in ids) {
        await scope.documents.assignPerson(docId, id, identity: identity);
      }
      final name = people.where((p) => p.id == id).firstOrNull?.name ?? l.peopleUnknown;
      messenger.showSnackBar(SnackBar(content: Text(l.peopleAssigned(ids.length, name))));
      if (!mounted) return;
      setState(() {
        _selected.removeAll(ids);
        _busy = false;
      });
      if (ids.length == unassigned.length) Navigator.of(context).pop();
    } catch (e) {
      AppLogger.error('assign_records', e);
      messenger.showSnackBar(SnackBar(content: Text(l.peopleAssignFailed)));
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    return StreamBuilder<List<MedicalDocument>>(
      stream: _documents,
      builder: (context, snapshot) {
        final unassigned = snapshot.data?.where((d) => d.personId == null).toList();
        _selected.retainWhere((id) => unassigned?.any((d) => d.id == id) ?? true);
        final allSelected = unassigned != null && unassigned.isNotEmpty && _selected.length == unassigned.length;
        return Scaffold(
          appBar: AppBar(title: Text(l.peopleAssignTitle)),
          body: unassigned == null
              ? const LoadingState()
              : unassigned.isEmpty
              ? EmptyState(icon: AppIcons.check, title: l.peopleNothingToAssign, message: l.peopleAssignHint)
              : ListView(
                  padding: const EdgeInsets.only(bottom: 16),
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 12, AppSpacing.screen, 4),
                      child: Text(
                        l.peopleAssignHint,
                        style: theme.textTheme.bodyLarge?.copyWith(color: AppColors.textSecondary),
                      ),
                    ),
                    CheckboxListTile(
                      value: allSelected,
                      title: Text(l.peopleSelectAll),
                      controlAffinity: ListTileControlAffinity.leading,
                      onChanged: _busy
                          ? null
                          : (v) => setState(() {
                              if (v == true) {
                                _selected.addAll(unassigned.map((d) => d.id));
                              } else {
                                _selected.clear();
                              }
                            }),
                    ),
                    const Divider(height: 1),
                    for (final d in unassigned)
                      CheckboxListTile(
                        value: _selected.contains(d.id),
                        controlAffinity: ListTileControlAffinity.leading,
                        title: Text(DocumentCardContent.of(d).title),
                        subtitle: Text('${d.type.displayLabel} · ${DocumentCardContent.of(d).date}'),
                        onChanged: _busy
                            ? null
                            : (v) => setState(() => v == true ? _selected.add(d.id) : _selected.remove(d.id)),
                      ),
                  ],
                ),
          bottomNavigationBar: unassigned == null || unassigned.isEmpty
              ? null
              : SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                    child: PrimaryButton(
                      label: l.peopleAssignCount(_selected.length),
                      loading: _busy,
                      onPressed: _selected.isEmpty || _busy ? null : () => _assign(unassigned),
                    ),
                  ),
                ),
        );
      },
    );
  }
}
