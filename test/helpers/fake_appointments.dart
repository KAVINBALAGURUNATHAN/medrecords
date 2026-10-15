import 'dart:async';

import 'package:medrecords/core/utils/clock_time.dart';
import 'package:medrecords/features/appointments/domain/appointment.dart';
import 'package:medrecords/features/appointments/domain/appointment_repository.dart';

/// In-memory appointments. Synthetic data only.
class FakeAppointmentRepository implements AppointmentRepository {
  FakeAppointmentRepository([List<Appointment>? appointments]) : appointments = appointments ?? [];

  final List<Appointment> appointments;
  final _changes = StreamController<void>.broadcast();
  int _nextId = 1;

  /// Every draft saved through [add], in order.
  final added = <AppointmentDraft>[];

  void _changed() => _changes.add(null);

  @override
  Stream<List<Appointment>> watchAll() async* {
    yield _sorted();
    await for (final _ in _changes.stream) {
      yield _sorted();
    }
  }

  List<Appointment> _sorted() => List.of(appointments)..sort(compareAppointments);

  @override
  Future<Appointment?> findById(int id) async => appointments.where((a) => a.id == id).firstOrNull;

  static Appointment fromDraft(int id, AppointmentDraft d) => Appointment(
        id: id,
        date: dateOnly(d.date),
        time: normalizeClockTime(d.time),
        doctor: _blank(d.doctor),
        hospital: _blank(d.hospital),
        notes: _blank(d.notes),
        personId: d.personId,
        sourceDocumentId: d.sourceDocumentId,
        sourceDocumentLabel: d.sourceDocumentLabel,
        reminderEnabled: d.reminderEnabled && d.reminderOffset != null,
        reminderOffset: d.reminderEnabled ? d.reminderOffset : null,
        reminderTime: d.reminderEnabled && d.reminderOffset != ReminderOffset.custom ? d.reminderTime : null,
        reminderAt: d.reminderEnabled && d.reminderOffset == ReminderOffset.custom ? d.reminderAt : null,
        dateOrigin: d.dateOrigin,
        reminderMorningOf: d.reminderEnabled && d.reminderOffset != null && d.reminderMorningOf,
        createdAt: DateTime(2026, 10, 1),
        updatedAt: DateTime(2026, 10, 1),
      );

  static String? _blank(String? s) => s == null || s.trim().isEmpty ? null : s.trim();

  @override
  Future<Appointment> add(AppointmentDraft draft) async {
    while (appointments.any((a) => a.id == _nextId)) {
      _nextId++;
    }
    final a = fromDraft(_nextId++, draft);
    added.add(draft);
    appointments.add(a);
    _changed();
    return a;
  }

  @override
  Future<Appointment> update(int id, AppointmentDraft draft) async {
    final i = appointments.indexWhere((a) => a.id == id);
    appointments[i] = fromDraft(id, draft);
    _changed();
    return appointments[i];
  }

  @override
  Future<void> delete(int id) async {
    appointments.removeWhere((a) => a.id == id);
    _changed();
  }
}
