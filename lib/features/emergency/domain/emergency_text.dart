// Wording shared by the card screen, the share preview and the clipboard
// copy, so all of them say exactly the same thing.

import '../../../core/utils/date_format.dart';
import '../../people/domain/person.dart';
import '../../summary/domain/doctor_summary.dart';
import '../../summary/domain/summary_text.dart';
import 'emergency_card.dart';

const currentMedicinesSource = 'From medicine plans set up in MedRecords';

const recentlyPrescribedSource = 'Recently prescribed (last ${EmergencyCard.recentDays} days), '
    'from saved prescriptions';

const emergencyFooter = 'Entered by the user in MedRecords. Not checked by a doctor.';

/// People with relation "Me" first, otherwise in the order they were added.
List<Person> meFirst(List<Person> people) {
  bool isMe(Person p) => p.relation?.trim().toLowerCase() == 'me';
  return [...people.where(isMe), ...people.where((p) => !isMe(p))];
}

String lastUpdatedText(DateTime d) => 'Last updated ${formatLongDate(d)}';

/// "Metformin 500 mg — 1 tablet · after food (as prescribed on 3 Sep 2026)".
String recentMedicineLine(SummaryMedicine m) {
  final details = medicineDetails(m);
  return '${m.name}${details.isEmpty ? '' : ' — $details'} '
      '(as prescribed on ${formatShortDate(m.prescribedOn)})';
}

String currentMedicineLine(CardMedicine m) => m.details.isEmpty ? m.name : '${m.name} — ${m.details}';

/// A plain-text card for sharing or pasting. Empty fields are left out.
String emergencyCardText(EmergencyCard card) {
  final d = card.details;
  final lines = <String>['EMERGENCY INFORMATION', card.displayName];
  void field(String label, String? value) {
    if (value != null) lines.add('$label: $value');
  }

  if (card.age case final age?) field('Age', writtenValueText(age));
  if (card.sex case final sex?) field('Sex', writtenValueText(sex));
  field('Blood group', d.bloodGroup?.label);
  field('ALLERGIES', d.allergies);
  field('Conditions', d.conditions);
  if (card.currentMedicines.isNotEmpty) {
    lines.add('Current medicines (from medicine plans set up in MedRecords):');
    for (final m in card.currentMedicines) {
      lines.add('- ${currentMedicineLine(m)}');
    }
  }
  if (card.recentlyPrescribed.isNotEmpty) {
    lines.add('$recentlyPrescribedSource:');
    for (final m in card.recentlyPrescribed) {
      lines.add('- ${recentMedicineLine(m)}');
    }
  }
  field('Implants / devices', d.implantsDevices);
  if (d.contacts.isNotEmpty) {
    lines.add('Emergency contacts:');
    for (final c in d.contacts) {
      lines.add('- ${[?c.title, ?c.phone].join(': ')}');
    }
  }
  if (d.doctorName != null || d.doctorPhone != null) {
    field('Doctor', [?d.doctorName, ?d.doctorPhone].join(': '));
  }
  field('Notes', d.notes);
  if (d.updatedAt case final u?) lines.add(lastUpdatedText(u));
  lines.add(emergencyFooter);
  return lines.join('\n');
}

/// Steps shown with "Copy to phone's emergency info". The app cannot set
/// the phone's emergency information itself; the user pastes it.
const phoneEmergencyInfoSteps = [
  'Tap Copy below.',
  'Open the phone\'s Settings → Safety & emergency → Medical information '
      '(on some phones: Settings → About phone → Emergency information, '
      'or the Health app\'s Medical ID on iPhone).',
  'Paste into the field you want, for example Medical notes, and save.',
];
