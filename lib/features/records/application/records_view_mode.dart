import 'package:flutter/foundation.dart';

import '../../../core/security/app_logger.dart';
import '../../../core/security/secret_store.dart';

/// How the Records tab shows records.
enum RecordsView {
  /// Patient -> Category -> Hospital -> Date (the default).
  byCategory,

  /// The original timeline, newest first.
  timeline,
}

/// The Records tab's "By category | Timeline" choice, remembered (with the
/// other preferences in the OS secure store) for the next start.
class RecordsViewMode extends ChangeNotifier {
  RecordsViewMode(SecretStore this._store);

  /// Not saved anywhere (tests).
  RecordsViewMode.inMemory() : _store = null;

  static const key = 'records.view';

  final SecretStore? _store;
  RecordsView _value = RecordsView.byCategory;

  RecordsView get value => _value;

  Future<void> load() async {
    final store = _store;
    if (store == null) return;
    try {
      _value = decode(await store.read(key));
    } catch (e) {
      AppLogger.error('records_view_load', e);
    }
    notifyListeners();
  }

  Future<void> select(RecordsView view) async {
    if (view == _value) return;
    _value = view;
    notifyListeners();
    try {
      await _store?.write(key, view.name);
    } catch (e) {
      AppLogger.error('records_view_save', e);
    }
  }

  static RecordsView decode(String? s) =>
      RecordsView.values.where((v) => v.name == s).firstOrNull ?? RecordsView.byCategory;
}
