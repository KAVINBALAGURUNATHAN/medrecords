// Wording shared by the card screen, the share preview and the clipboard
// copy, so all of them say exactly the same thing.

import '../../../core/utils/date_format.dart';
import '../../people/domain/person.dart';
import '../../summary/domain/doctor_summary.dart';
import '../../summary/domain/summary_text.dart';
import 'emergency_card.dart';
import '../../../l10n/l10n.dart';

// All texts follow the app's language ([currentL10n]), so the shared and
// copied card is in the language the user reads.

String get currentMedicinesSource => currentL10n.emergCurrentSource;

String get recentlyPrescribedSource => currentL10n.emergRecentlyPrescribedSource(EmergencyCard.recentDays);

String get emergencyFooter => currentL10n.emergFooter;

/// People with relation "Me" first, otherwise in the order they were added.
List<Person> meFirst(List<Person> people) {
  return [...people.where((p) => p.isMe), ...people.where((p) => !p.isMe)];
}

String lastUpdatedText(DateTime d) => currentL10n.emergLastUpdated(formatLongDate(d));

/// "Metformin 500 mg — 1 tablet · after food (as prescribed on 3 Sep 2026)".
String recentMedicineLine(SummaryMedicine m) {
  final details = medicineDetails(m);
  return '${m.name}${details.isEmpty ? '' : ' — $details'} '
      '${currentL10n.emergAsPrescribedOn(formatShortDate(m.prescribedOn))}';
}

String currentMedicineLine(CardMedicine m) => m.details.isEmpty ? m.name : '${m.name} — ${m.details}';

/// A plain-text card for sharing or pasting. Empty fields are left out.
String emergencyCardText(EmergencyCard card) {
  final l = currentL10n;
  final d = card.details;
  final lines = <String>[l.emergTextHeading, card.displayName];
  void field(String label, String? value) {
    if (value != null) lines.add('$label: $value');
  }

  if (card.age case final age?) field(l.emergAge, writtenValueText(age));
  if (card.sex case final sex?) field(l.emergSex, writtenValueText(sex));
  field(l.emergBloodGroup, d.bloodGroup?.displayLabel);
  field(l.emergTextAllergies, d.allergies);
  field(l.emergConditions, d.conditions);
  if (card.currentMedicines.isNotEmpty) {
    lines.add(l.emergTextCurrent);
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
  field(l.emergImplants, d.implantsDevices);
  if (d.contacts.isNotEmpty) {
    lines.add(l.emergTextContacts);
    for (final c in d.contacts) {
      lines.add('- ${[?c.title, ?c.phone].join(': ')}');
    }
  }
  if (d.doctorName != null || d.doctorPhone != null) {
    field(l.emergDoctor, [?d.doctorName, ?d.doctorPhone].join(': '));
  }
  field(l.emergNotes, d.notes);
  if (d.updatedAt case final u?) lines.add(lastUpdatedText(u));
  lines.add(emergencyFooter);
  return lines.join('\n');
}

/// Steps shown with "Copy to phone's emergency info". The app cannot set
/// the phone's emergency information itself; the user pastes it.
List<String> get phoneEmergencyInfoSteps => [currentL10n.emergStep1, currentL10n.emergStep2, currentL10n.emergStep3];
