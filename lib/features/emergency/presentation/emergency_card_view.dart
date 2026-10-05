import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../summary/domain/summary_text.dart';
import '../domain/emergency_card.dart';
import '../domain/emergency_text.dart';

/// The card itself: a red "Emergency" header, then only the fields that
/// have a value. User-entered values are shown as entered; app-derived
/// ones (age, sex, medicines) say where they come from.
class EmergencyCardView extends StatelessWidget {
  const EmergencyCardView({super.key, required this.card, required this.onCall});

  final EmergencyCard card;
  final ValueChanged<String> onCall;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final d = card.details;
    final person = card.person;
    final relation = person.relation?.trim();
    final showRelation =
        relation != null && relation.isNotEmpty && relation.toLowerCase() != person.name.toLowerCase();

    return Container(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Container(
              color: AppColors.errorStrong,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  const Icon(Icons.emergency_outlined, color: Colors.white, size: 28),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Emergency',
                      style: theme.textTheme.titleLarge?.copyWith(color: Colors.white, fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  person.name,
                  style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
                if (showRelation)
                  Text(relation, style: theme.textTheme.titleMedium?.copyWith(color: AppColors.textSecondary)),
                if (card.age case final age?)
                  _Field(label: 'Age', value: age.text, source: _writtenSource(age.date)),
                if (card.sex case final sex?)
                  _Field(label: 'Sex', value: sex.text, source: _writtenSource(sex.date)),
                if (d.bloodGroup case final g?) _Field(label: 'Blood group', value: g.label, large: true),
                if (d.allergies case final a?) _Allergies(text: a),
                if (d.conditions case final c?) _Field(label: 'Conditions', value: c),
                if (card.currentMedicines.isNotEmpty)
                  _ListField(
                    label: 'Current medicines',
                    source: currentMedicinesSource,
                    items: [for (final m in card.currentMedicines) currentMedicineLine(m)],
                  ),
                if (card.recentlyPrescribed.isNotEmpty)
                  _ListField(
                    label: 'Recently prescribed',
                    source: 'From saved prescriptions (last ${EmergencyCard.recentDays} days)',
                    items: [for (final m in card.recentlyPrescribed) recentMedicineLine(m)],
                  ),
                if (d.implantsDevices case final i?) _Field(label: 'Implants / devices', value: i),
                for (final (n, c) in d.contacts.indexed)
                  _PhoneField(
                    label: d.contacts.length > 1 ? 'Emergency contact ${n + 1}' : 'Emergency contact',
                    title: c.title,
                    phone: c.phone,
                    onCall: onCall,
                  ),
                if (d.doctorName != null || d.doctorPhone != null)
                  _PhoneField(label: 'Doctor', title: d.doctorName, phone: d.doctorPhone, onCall: onCall),
                if (d.notes case final n?) _Field(label: 'Notes', value: n),
                if (d.updatedAt case final u?)
                  Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: Text(
                      lastUpdatedText(u),
                      style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
                    ),
                  ),
                if (d.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: Text(
                      'No emergency information entered yet.',
                      style: theme.textTheme.bodyLarge?.copyWith(color: AppColors.textSecondary),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static String _writtenSource(DateTime? date) =>
      date == null ? 'As written on an undated document' : 'As written on ${summaryDate(date)}';
}

TextStyle? _labelStyle(ThemeData theme) =>
    theme.textTheme.labelLarge?.copyWith(color: AppColors.textSecondary, fontWeight: FontWeight.w600);

TextStyle? _valueStyle(ThemeData theme, {bool large = false}) => (large
        ? theme.textTheme.headlineSmall
        : theme.textTheme.titleLarge)
    ?.copyWith(color: AppColors.navy, fontWeight: FontWeight.w600);

class _Field extends StatelessWidget {
  const _Field({required this.label, required this.value, this.source, this.large = false});

  final String label;
  final String value;
  final String? source;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: MergeSemantics(
        child: Semantics(
          label: '$label: $value${source == null ? '' : '. $source'}',
          excludeSemantics: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: _labelStyle(theme)),
              const SizedBox(height: 2),
              Text(value, style: _valueStyle(theme, large: large)),
              if (source != null)
                Text(source!, style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Allergies stand out: warning icon, red edge, bold and larger text.
class _Allergies extends StatelessWidget {
  const _Allergies({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Semantics(
        container: true,
        label: 'Allergy: $text',
        excludeSemantics: true,
        child: Container(
          key: const ValueKey('emergency-allergies'),
          decoration: BoxDecoration(
            color: AppColors.lightBlue,
            borderRadius: BorderRadius.circular(12),
            border: const Border(left: BorderSide(color: AppColors.errorStrong, width: 6)),
          ),
          padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.warning_amber_rounded, color: AppColors.errorStrong),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'ALLERGIES',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: AppColors.errorStrong,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                text,
                style: theme.textTheme.headlineSmall?.copyWith(color: AppColors.navy, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ListField extends StatelessWidget {
  const _ListField({required this.label, required this.source, required this.items});

  final String label;
  final String source;
  final List<String> items;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Semantics(
        container: true,
        label: '$label. $source',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExcludeSemantics(child: Text(label, style: _labelStyle(theme))),
            ExcludeSemantics(
              child: Text(source, style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
            ),
            const SizedBox(height: 4),
            for (final item in items)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ExcludeSemantics(child: Text('•  ', style: theme.textTheme.titleMedium)),
                    Expanded(
                      child: Text(item, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w500)),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A contact or the doctor: who, the number as large selectable text, and
/// a Call button that opens the phone app with the number filled in.
class _PhoneField extends StatelessWidget {
  const _PhoneField({required this.label, required this.title, required this.phone, required this.onCall});

  final String label;
  final String? title;
  final String? phone;
  final ValueChanged<String> onCall;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final who = title ?? label;
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: _labelStyle(theme)),
          if (title case final t?) Text(t, style: _valueStyle(theme)),
          if (phone case final p?) ...[
            Semantics(
              label: 'Phone number of $who: $p',
              child: SelectableText(
                p,
                style: theme.textTheme.headlineSmall?.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 6),
            FilledButton.icon(
              style: FilledButton.styleFrom(minimumSize: const Size(120, 48)),
              onPressed: () => onCall(p),
              icon: const Icon(Icons.call),
              label: Text('Call', semanticsLabel: 'Call $who, $p'),
            ),
          ],
        ],
      ),
    );
  }
}
