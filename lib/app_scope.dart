import 'package:flutter/widgets.dart';

import 'features/documents/data/document_picker.dart';
import 'features/documents/domain/document_repository.dart';
import 'features/documents/domain/document_search.dart';
import 'features/people/domain/person_repository.dart';
import 'features/processing/application/document_processing_service.dart';
import 'features/processing/data/on_device_model_manager.dart';
import 'features/share_in/application/incoming_share_service.dart';

/// Hands app-wide dependencies to widgets. Screens only see the
/// repository interface, never Drift or the file system.
class AppScope extends InheritedWidget {
  const AppScope({
    super.key,
    required this.documents,
    required this.search,
    this.people,
    this.processing,
    this.onDeviceModels,
    this.shares,
    this.picker = const DocumentPicker(),
    required super.child,
  });

  final DocumentRepository documents;
  final DocumentSearch search;
  final DocumentPicker picker;

  /// Family members. Null hides the family-member switcher and picker.
  final PersonRepository? people;

  /// Text extraction + analysis for new imports. Null disables automatic
  /// extraction (the review screen then works as manual entry).
  final DocumentProcessingService? processing;

  /// Download/delete of the on-device AI model (Settings). Null in tests.
  final OnDeviceModelManager? onDeviceModels;

  /// Files shared from other apps ("Share → Medical Records"). Null where
  /// receiving shares is not set up (iOS, desktop, tests).
  final IncomingShareService? shares;

  static AppScope of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!;

  @override
  bool updateShouldNotify(AppScope oldWidget) =>
      documents != oldWidget.documents ||
      search != oldWidget.search ||
      people != oldWidget.people ||
      processing != oldWidget.processing ||
      onDeviceModels != oldWidget.onDeviceModels ||
      shares != oldWidget.shares ||
      picker != oldWidget.picker;
}
