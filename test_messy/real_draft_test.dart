// TESTING/BENCHMARK ONLY: answer-key drafts for PRIVATE real documents.
//
// For every document in test_messy/real/ (or REAL_DIR) that has no
// <name>.answers.json yet, runs the production rule-based extractor and
// writes <name>.answers.draft.json pre-filled from it, every entry marked
// "review": true. The owner checks each value against the document, fixes
// it, then renames the file to <name>.answers.json.
// Existing drafts are kept unless REAL_DRAFT_OVERWRITE=1.
//
// Refuses to run when the folder is not git-ignored. Prints only file names
// and counts, never document text or values.
//
// Run: flutter test test_messy/real_draft_test.dart
// Guide: test_messy/REAL_DOCS_README.md

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'real_corpus.dart';

void main() {
  test('write answer-key drafts for real documents', () async {
    final dir = realDir();
    if (!Directory(dir).existsSync()) {
      markTestSkipped('No folder "$dir": copy your documents there first (see test_messy/REAL_DOCS_README.md)');
      return;
    }
    await writeDrafts(dir: dir, overwrite: Platform.environment['REAL_DRAFT_OVERWRITE'] == '1');
  }, timeout: const Timeout(Duration(minutes: 10)));
}
