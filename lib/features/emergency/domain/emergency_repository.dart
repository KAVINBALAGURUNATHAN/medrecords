import 'emergency_details.dart';

/// Emergency cards, one per person. Screens use only this interface.
abstract interface class EmergencyRepository {
  /// Every saved card by person id. Emits again on every change.
  Stream<Map<int, EmergencyDetails>> watchAll();

  /// Saves [details] for [personId] (trimmed, blanks cleared) and stamps
  /// the update time. A card with nothing filled in is removed.
  Future<void> save(int personId, EmergencyDetails details);

  Future<void> delete(int personId);
}
