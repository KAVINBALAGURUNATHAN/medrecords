import 'package:flutter/material.dart';

import '../../documents/domain/medical_document.dart';
import '../domain/appointment.dart';
import '../domain/appointment_prefill.dart';
import 'appointment_details_screen.dart';
import 'appointment_form_screen.dart';

// Entry points shared by the document details screen, the "Set reminders"
// sheet, the Appointments screen and the timeline.

/// [Schedule appointment] from a document's follow-up. Opens the form
/// pre-filled from this document only; the document is not changed and
/// nothing is saved unless the user taps Save.
Future<Appointment?> scheduleAppointmentFromDocument(BuildContext context, MedicalDocument doc) =>
    Navigator.of(context).push<Appointment>(MaterialPageRoute(
      builder: (_) => AppointmentFormScreen.create(prefill: appointmentPrefillFrom(doc), sourceDocument: doc),
    ));

/// [+ New appointment] without a document.
Future<Appointment?> createManualAppointment(BuildContext context, {int? personId}) =>
    Navigator.of(context).push<Appointment>(MaterialPageRoute(
      builder: (_) => AppointmentFormScreen.create(personId: personId),
    ));

Future<void> openAppointment(BuildContext context, int appointmentId) =>
    Navigator.of(context).push<void>(MaterialPageRoute(
      builder: (_) => AppointmentDetailsScreen(appointmentId: appointmentId),
    ));
