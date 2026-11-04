import 'page_verification.dart';

/// One page in the cloud check queue / cache.
class StoredPageCheck {
  const StoredPageCheck({
    required this.documentId,
    required this.page,
    required this.pageHash,
    required this.scope,
    required this.mode,
    required this.status,
    this.attempts = 0,
    this.errorCode,
    this.model,
    this.result,
    this.targetsJson,
    this.updatedAt,
  });

  final int documentId;
  final int page;
  final String pageHash;
  final String scope;
  final VerificationMode mode;

  /// pending, running, done or failed.
  final String status;
  final int attempts;
  final String? errorCode;
  final String? model;
  final PageCheck? result;
  final String? targetsJson;
  final DateTime? updatedAt;

  bool get done => status == PageCheckState.done;
}

abstract final class PageCheckState {
  static const pending = 'pending';
  static const running = 'running';
  static const done = 'done';
  static const failed = 'failed';
}

/// Queue and cache of page checks (page_verifications, v22). Results are
/// keyed by page hash + pipeline version + scope: an unchanged page is
/// never sent twice.
abstract interface class PageVerificationStore {
  /// A finished check of the same page content (any record), for reuse.
  /// A whole-page check answers any scope.
  Future<StoredPageCheck?> cached({required String pageHash, required String scope});

  /// Adds or resets a page to pending (with what to ask).
  Future<void> enqueue({
    required int documentId,
    required int page,
    required String pageHash,
    required String scope,
    required VerificationMode mode,
    required String targetsJson,
  });

  Future<void> markRunning(int documentId, int page, String scope);

  Future<void> saveResult({
    required int documentId,
    required int page,
    required String pageHash,
    required String scope,
    required VerificationMode mode,
    required PageCheck result,
    required String model,
    String? targetsJson,
  });

  /// Counts an attempt; [give up] marks the page failed (no more tries).
  Future<void> markFailed(int documentId, int page, String scope, VerificationFailure failure, {required bool giveUp});

  /// Pages still to send (pending), oldest first.
  Future<List<StoredPageCheck>> pending();

  /// Every page check of a record.
  Future<List<StoredPageCheck>> ofDocument(int documentId);

  /// Pages left "running" (the app was closed mid-check) go back to
  /// pending. Returns how many.
  Future<int> resetRunning();
}
