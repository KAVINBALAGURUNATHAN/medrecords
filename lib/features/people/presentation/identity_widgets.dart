import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/motion.dart';
import '../../../l10n/l10n.dart';
import '../domain/patient_identity.dart';
import '../domain/person.dart';

/// Second step of "Keep it for (person) anyway": says plainly that the
/// document names someone else. True only on the explicit "Yes, it is ..."
/// (Cancel, Back and tapping outside are no).
Future<bool> confirmIdentityDespiteMismatch(
  BuildContext context, {
  required String documentName,
  required String personName,
}) async {
  final l = context.l10n;
  final ok = await showAppDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      icon: const Icon(AppIcons.warning, color: AppColors.amber),
      title: Text(l.idConfirmTitle(personName)),
      content: SingleChildScrollView(
        child: Text(l.idConfirmBody(documentName, personName), style: const TextStyle(fontSize: 16)),
      ),
      actions: [
        OutlinedButton(
          style: OutlinedButton.styleFrom(minimumSize: const Size(64, 48)),
          onPressed: () => Navigator.pop(context, false),
          child: Text(l.cancel),
        ),
        FilledButton(
          key: const ValueKey('identityConfirmYes'),
          style: FilledButton.styleFrom(minimumSize: const Size(64, 48)),
          onPressed: () => Navigator.pop(context, true),
          child: Text(l.idConfirmYes(personName)),
        ),
      ],
    ),
  );
  return ok ?? false;
}

/// Moving saved records to [person] (Assign records, the record's "For"
/// row): records whose patient name is another person's need the same two
/// steps as a new import (warning, then explicit confirmation). Resolves to
/// the decision to pass to `assignPerson`, or null when the user stopped.
Future<IdentityResolution?> resolveReassignment(
  BuildContext context, {
  required List<String?> patientNames,
  required Person? person,
}) async {
  if (person == null) return const IdentityResolution(IdentityDecision.userChoseOtherPerson, personId: null);
  final mismatched = [
    for (final n in patientNames)
      if (checkIdentity(n, person: person) == IdentityStatus.mismatch) n!,
  ];
  if (mismatched.isEmpty) {
    // Chosen in the picker: covers a record without a (clear) name.
    return IdentityResolution(IdentityDecision.userChoseOtherPerson, personId: person.id);
  }
  final l = context.l10n;
  final first = mismatched.first;
  final go = await showAppDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      icon: const Icon(AppIcons.warning, color: AppColors.coral),
      title: Text(l.idMismatchTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.idMoveBody(mismatched.length, person.name), style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 8),
            Text(l.idNameOnDocument(first), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            Text(l.idSelectedPerson(person.displayName), style: const TextStyle(fontSize: 16)),
          ],
        ),
      ),
      actions: [
        OutlinedButton(
          style: OutlinedButton.styleFrom(minimumSize: const Size(64, 48)),
          onPressed: () => Navigator.pop(context, false),
          child: Text(l.cancel),
        ),
        TextButton(
          key: const ValueKey('identityConfirmDespite'),
          style: TextButton.styleFrom(minimumSize: const Size(64, 48)),
          onPressed: () => Navigator.pop(context, true),
          child: Text(l.idMoveAnyway(person.name)),
        ),
      ],
    ),
  );
  if (go != true || !context.mounted) return null;
  final sure = await confirmIdentityDespiteMismatch(context, documentName: first, personName: person.name);
  if (!sure) return null;
  return IdentityResolution(IdentityDecision.userConfirmedDespiteMismatch, personId: person.id);
}

/// Review screen: whose record this is, compared with the patient name on
/// the document. Match: a quiet "Name on document: X" line. Mismatch: a
/// warning card with the ways out (no "Save anyway"). Unverified: a notice
/// asking the user to confirm the person.
class IdentityCheckCard extends StatelessWidget {
  const IdentityCheckCard({
    super.key,
    required this.status,
    required this.documentName,
    required this.uncertain,
    required this.person,
    required this.resolved,
    required this.editing,
    required this.enabled,
    required this.onChooseAnother,
    required this.onAddMember,
    required this.onCancel,
    required this.onConfirmDespite,
    required this.onConfirmPerson,
    this.candidates = const [],
    this.onSwitchTo,
  });

  final IdentityStatus status;

  /// The name as read (or as typed into the patient name field).
  final String? documentName;
  final bool uncertain;
  final Person? person;

  /// The user has settled it (confirmed the person or the mismatch).
  final bool resolved;
  final bool editing;
  final bool enabled;
  final VoidCallback onChooseAnother;
  final VoidCallback onAddMember;
  final VoidCallback onCancel;
  final VoidCallback onConfirmDespite;
  final VoidCallback onConfirmPerson;

  /// Other family members whose name is the document's name (mismatch
  /// only). One: "This document appears to belong to X" with "Switch to
  /// X" first. Several: each is listed and the user picks one. Never
  /// switched by itself.
  final List<Person> candidates;

  /// Saves this record for the member instead (never changes the person
  /// being viewed in the app).
  final ValueChanged<Person>? onSwitchTo;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final body = theme.textTheme.bodyLarge?.copyWith(fontSize: 16, color: AppColors.text);
    final p = person;
    final switchTo = onSwitchTo == null ? const <Person>[] : [for (final c in candidates) if (c.id != p?.id) c];
    switch (status) {
      case IdentityStatus.noPerson:
        return const SizedBox.shrink();
      case IdentityStatus.match:
        return Semantics(
          container: true,
          child: Padding(
            key: const ValueKey('identityMatch'),
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            child: Row(
              children: [
                const ExcludeSemantics(child: Icon(AppIcons.checkCircle, color: AppColors.success, size: 20)),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l.idNameOnDocument(documentName ?? ''), style: body),
                      Text(l.idMatchesProfile, style: body?.copyWith(color: AppColors.textSecondary)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      case IdentityStatus.mismatch:
        return _Frame(
          key: const ValueKey('identityMismatch'),
          color: AppColors.coralSoft,
          border: AppColors.coral,
          icon: AppIcons.warning,
          iconColor: AppColors.coral,
          title: l.idMismatchTitle,
          children: [
            Text(l.idNameOnDocument(documentName ?? ''), style: body?.copyWith(fontWeight: FontWeight.w600)),
            if (p != null) Text(l.idSelectedPerson(p.displayName), style: body),
            const SizedBox(height: 4),
            if (resolved && p != null)
              Text(l.idConfirmedDespite(p.name), style: body?.copyWith(color: AppColors.textSecondary))
            else if (switchTo.length == 1 && p != null)
              Text(
                l.idBelongsTo(switchTo.single.name, p.name),
                key: const ValueKey('identityBelongsTo'),
                style: body?.copyWith(fontWeight: FontWeight.w600),
              )
            else if (switchTo.length > 1)
              Text(l.idSeveralMatch, key: const ValueKey('identitySeveralMatch'), style: body?.copyWith(fontWeight: FontWeight.w600))
            else
              Text(l.idMismatchBody, style: body?.copyWith(color: AppColors.textSecondary)),
            const SizedBox(height: 8),
            for (final c in switchTo) ...[
              PrimaryButton(
                key: ValueKey('identitySwitchTo-${c.id}'),
                label: l.idSwitchTo(switchTo.length == 1 ? c.name : c.displayName),
                icon: AppIcons.personSearch,
                onPressed: enabled ? () => onSwitchTo!(c) : null,
              ),
              const SizedBox(height: 8),
            ],
            if (switchTo.isEmpty)
              PrimaryButton(
                key: const ValueKey('identityChooseAnother'),
                label: l.idChooseAnother,
                icon: AppIcons.personSearch,
                onPressed: enabled ? onChooseAnother : null,
              )
            else
              SecondaryButton(
                key: const ValueKey('identityChooseAnother'),
                label: l.idChooseAnother,
                icon: AppIcons.personSearch,
                onPressed: enabled ? onChooseAnother : null,
              ),
            const SizedBox(height: 8),
            SecondaryButton(
              key: const ValueKey('identityAddMember'),
              label: l.peopleAddTitle,
              icon: AppIcons.personAdd,
              onPressed: enabled ? onAddMember : null,
            ),
            const SizedBox(height: 8),
            SecondaryButton(
              key: const ValueKey('identityCancel'),
              label: editing ? l.cancel : l.idCancelImport,
              icon: AppIcons.close,
              onPressed: enabled ? onCancel : null,
            ),
            if (!resolved && p != null) ...[
              const SizedBox(height: 4),
              Align(
                alignment: Alignment.center,
                child: TextButton(
                  key: const ValueKey('identityConfirmDespite'),
                  style: TextButton.styleFrom(minimumSize: const Size(48, 48), foregroundColor: AppColors.textSecondary),
                  onPressed: enabled ? onConfirmDespite : null,
                  child: Text(l.idConfirmDespite(p.name), textAlign: TextAlign.center, style: const TextStyle(fontSize: 16)),
                ),
              ),
            ],
          ],
        );
      case IdentityStatus.unverified:
        final unclear = uncertain && (documentName?.trim().isNotEmpty ?? false);
        return _Frame(
          key: const ValueKey('identityUnverified'),
          color: AppColors.amberSoft,
          border: AppColors.amber,
          icon: AppIcons.help,
          iconColor: AppColors.amber,
          title: unclear ? l.idUnclearTitle : l.idNotFoundTitle,
          children: [
            if (unclear) Text(l.idReadAs(documentName!.trim()), style: body?.copyWith(fontWeight: FontWeight.w600)),
            if (p != null) Text(l.idSelectedPerson(p.displayName), style: body),
            const SizedBox(height: 4),
            Text(
              resolved && p != null ? l.idConfirmedFor(p.name) : l.idCheckPersonHint,
              style: body?.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 8),
            if (!resolved && p != null) ...[
              PrimaryButton(
                key: const ValueKey('identityThisIsFor'),
                label: l.idThisIsFor(p.name),
                icon: AppIcons.check,
                onPressed: enabled ? onConfirmPerson : null,
              ),
              const SizedBox(height: 8),
            ],
            SecondaryButton(
              key: const ValueKey('identityChooseAnother'),
              label: l.idChooseAnother,
              icon: AppIcons.personSearch,
              onPressed: enabled ? onChooseAnother : null,
            ),
          ],
        );
    }
  }
}

class _Frame extends StatelessWidget {
  const _Frame({
    super.key,
    required this.color,
    required this.border,
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.children,
  });

  final Color color;
  final Color border;
  final IconData icon;
  final Color iconColor;
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(AppTheme.radius),
          border: Border.all(color: border, width: 1.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                ExcludeSemantics(child: Icon(icon, color: iconColor)),
                const SizedBox(width: 8),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(color: AppColors.navy, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ...children,
          ],
        ),
      ),
    );
  }
}
