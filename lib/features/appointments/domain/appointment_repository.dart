import 'appointment.dart';

/// Doctor appointments. Screens use only this interface.
abstract interface class AppointmentRepository {
  /// Every appointment, soonest first (by date, then time; no time last
  /// within a day). Emits again on every change.
  Stream<List<Appointment>> watchAll();

  Future<Appointment?> findById(int id);

  Future<Appointment> add(AppointmentDraft draft);

  /// Replaces everything the user can edit.
  Future<Appointment> update(int id, AppointmentDraft draft);

  Future<void> delete(int id);
}

/// Soonest first; on the same day, a set time before "time not set".
int compareAppointments(Appointment a, Appointment b) {
  final byDate = dateOnly(a.date).compareTo(dateOnly(b.date));
  if (byDate != 0) return byDate;
  if (a.time != b.time) {
    if (a.time == null) return 1;
    if (b.time == null) return -1;
    return a.time!.compareTo(b.time!);
  }
  return a.id.compareTo(b.id);
}
