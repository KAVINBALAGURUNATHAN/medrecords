import 'dart:async';
import 'dart:ui';

import 'package:medrecords/features/emergency/data/emergency_actions.dart';
import 'package:medrecords/features/emergency/domain/emergency_details.dart';
import 'package:medrecords/features/emergency/domain/emergency_repository.dart';

/// In-memory emergency cards. Synthetic data only.
class FakeEmergencyRepository implements EmergencyRepository {
  FakeEmergencyRepository([Map<int, EmergencyDetails>? cards]) : cards = cards ?? {};

  final Map<int, EmergencyDetails> cards;
  final _changes = StreamController<void>.broadcast();
  DateTime now = DateTime(2026, 10, 5, 9, 30);

  @override
  Stream<Map<int, EmergencyDetails>> watchAll() async* {
    yield Map.of(cards);
    await for (final _ in _changes.stream) {
      yield Map.of(cards);
    }
  }

  @override
  Future<void> save(int personId, EmergencyDetails details) async {
    final d = details.normalized();
    if (d.isEmpty) {
      cards.remove(personId);
    } else {
      cards[personId] = EmergencyDetails(
        bloodGroup: d.bloodGroup,
        allergies: d.allergies,
        conditions: d.conditions,
        implantsDevices: d.implantsDevices,
        contact1: d.contact1,
        contact2: d.contact2,
        doctorName: d.doctorName,
        doctorPhone: d.doctorPhone,
        notes: d.notes,
        updatedAt: now,
      );
    }
    _changes.add(null);
  }

  @override
  Future<void> delete(int personId) async {
    cards.remove(personId);
    _changes.add(null);
  }
}

class FakeDialer implements PhoneDialer {
  final dialed = <Uri>[];
  bool result = true;

  @override
  Future<bool> dial(Uri tel) async {
    dialed.add(tel);
    return result;
  }
}

class FakeTextSharer implements TextSharer {
  final shared = <String>[];
  final copied = <String>[];

  @override
  bool get canShare => true;

  @override
  Future<void> share(String text, {required String subject, Rect? origin}) async => shared.add(text);

  @override
  Future<void> copy(String text) async => copied.add(text);
}
