import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/documents/data/document_picker.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/share_in/application/incoming_share_service.dart';
import 'package:medrecords/features/share_in/data/share_source.dart';

/// Stands in for the share plugin. Synthetic file names only.
class FakeShareSource implements ShareSource {
  FakeShareSource([this.initial = const []]);

  List<SharedFile> initial;
  final updates = StreamController<List<SharedFile>>.broadcast();
  int resets = 0;

  @override
  Future<List<SharedFile>> initialFiles() async => initial;

  @override
  Stream<List<SharedFile>> fileUpdates() => updates.stream;

  @override
  Future<void> reset() async {
    resets++;
    initial = const [];
  }
}

void main() {
  late Directory temp; // plays the app cache (getTemporaryDirectory)
  late Directory outside; // a folder that is not the app cache
  late FakeShareSource source;
  late IncomingShareService service;

  setUp(() {
    temp = Directory.systemTemp.createTempSync('share_cache_');
    outside = Directory.systemTemp.createTempSync('share_outside_');
    source = FakeShareSource();
    service = IncomingShareService(source: source, temporaryDirectory: () async => temp);
  });

  tearDown(() {
    service.dispose();
    for (final d in [temp, outside]) {
      if (d.existsSync()) d.deleteSync(recursive: true);
    }
  });

  /// A file the plugin copied into the cache.
  SharedFile cached(String name, {String? mime, String content = 'synthetic'}) {
    final f = File('${temp.path}${Platform.pathSeparator}$name')..writeAsStringSync(content);
    return SharedFile(path: f.path, mimeType: mime);
  }

  String importFolder() => '${temp.path}${Platform.pathSeparator}${IncomingShareService.importFolderName}';

  group('kindOf', () {
    DocumentFileKind? kind(String path, [String? mime]) =>
        IncomingShareService.kindOf(SharedFile(path: path, mimeType: mime));

    test('uses a specific MIME type first', () {
      expect(kind('/c/report', 'application/pdf'), DocumentFileKind.pdf);
      expect(kind('/c/scan.bin', 'image/jpeg'), DocumentFileKind.image);
      expect(kind('/c/scan', 'image/png'), DocumentFileKind.image);
      expect(kind('/c/scan', 'IMAGE/WEBP; charset=binary'), DocumentFileKind.image);
    });

    test('falls back to the extension for missing or generic MIME types', () {
      expect(kind('/c/report.PDF'), DocumentFileKind.pdf);
      expect(kind('/c/scan.jpeg', 'application/octet-stream'), DocumentFileKind.image);
      expect(kind('/c/scan.png', 'image/*'), DocumentFileKind.image);
      expect(kind('/c/scan.webp', '*/*'), DocumentFileKind.image);
    });

    test('rejects other formats', () {
      expect(kind('/c/photo.heic', 'image/heic'), isNull);
      expect(kind('/c/photo.jpg', 'image/heic'), isNull, reason: 'a specific unsupported MIME type wins');
      expect(kind('/c/clip.mp4', 'video/mp4'), isNull);
      expect(kind('/c/notes.docx'), isNull);
      expect(kind('/c/noextension'), isNull);
      expect(kind('', 'text/plain'), isNull, reason: 'shared text is not a file');
    });
  });

  group('importFiles', () {
    test('copies a PDF into the import folder under a neutral name and deletes the plugin copy', () async {
      final shared = cached('Report of Test Person.pdf', mime: 'application/pdf', content: 'pdf-bytes');

      final share = await service.importFiles([shared]);

      expect(share.unsupported, 0);
      expect(share.failed, 0);
      expect(share.documents, hasLength(1));
      final doc = share.documents.single;
      expect(doc.kind, DocumentFileKind.pdf);
      expect(doc.path, startsWith(importFolder()));
      expect(doc.path, endsWith('.pdf'));
      expect(doc.path, isNot(contains('Test Person')));
      expect(File(doc.path).readAsStringSync(), 'pdf-bytes');
      expect(File(shared.path).existsSync(), isFalse, reason: 'plugin cache copy removed');
    });

    test('names image copies by their MIME type', () async {
      final share = await service.importFiles([
        cached('IMG_1', mime: 'image/jpeg'),
        cached('b.PNG'),
        cached('c.webp', mime: 'image/webp'),
      ]);
      expect([for (final d in share.documents) d.path.split('.').last], ['jpg', 'png', 'webp']);
      expect(share.documents.every((d) => d.kind == DocumentFileKind.image), isTrue);
      expect(share.documents.map((d) => d.path).toSet(), hasLength(3), reason: 'unique names');
    });

    test('handles several files and counts unsupported and unreadable ones', () async {
      final heic = cached('photo.heic', mime: 'image/heic');
      final share = await service.importFiles([
        cached('one.pdf', mime: 'application/pdf'),
        heic,
        const SharedFile(path: '', mimeType: 'text/plain'),
        SharedFile(path: '${temp.path}${Platform.pathSeparator}gone.pdf', mimeType: 'application/pdf'),
        cached('two.jpg', mime: 'image/jpeg'),
      ]);

      expect(share.documents.map((d) => d.kind), [DocumentFileKind.pdf, DocumentFileKind.image]);
      expect(share.unsupported, 2);
      expect(share.failed, 1);
      expect(File(heic.path).existsSync(), isFalse, reason: 'unsupported cache copy removed too');
    });

    test('never deletes files outside the app cache', () async {
      final original = File('${outside.path}${Platform.pathSeparator}original.pdf')..writeAsStringSync('x');
      final share = await service.importFiles([SharedFile(path: original.path, mimeType: 'application/pdf')]);

      expect(share.documents, hasLength(1));
      expect(original.existsSync(), isTrue);
    });

    test('refuses paths that climb out of a folder', () async {
      final victim = File('${outside.path}${Platform.pathSeparator}keep.pdf')..writeAsStringSync('x');
      final sneaky = '${temp.path}${Platform.pathSeparator}..${Platform.pathSeparator}'
          '${outside.path.split(RegExp(r'[/\\]')).last}${Platform.pathSeparator}keep.pdf';
      final share = await service.importFiles([SharedFile(path: sneaky, mimeType: 'application/pdf')]);

      expect(share.documents, isEmpty);
      expect(share.failed, 1);
      expect(victim.existsSync(), isTrue);
    });

    test('discarding a shared copy deletes it (same path as camera photos)', () async {
      final share = await service.importFiles([cached('a.pdf', mime: 'application/pdf')]);
      final doc = share.documents.single;
      expect(File(doc.path).existsSync(), isTrue);

      await const DocumentPicker().discard(doc);

      expect(File(doc.path).existsSync(), isFalse);
    });
  });

  group('start', () {
    test('delivers the share that launched the app (cold start) and resets it', () async {
      source.initial = [cached('cold.pdf', mime: 'application/pdf')];
      final received = <IncomingShare>[];
      service.shares.listen(received.add);

      await service.start();
      await service.start(); // idempotent

      expect(received, hasLength(1));
      expect(received.single.documents.single.kind, DocumentFileKind.pdf);
      expect(source.resets, 1);
    });

    test('delivers shares that arrive while running (warm start)', () async {
      final received = <IncomingShare>[];
      service.shares.listen(received.add);
      await service.start();
      expect(received, isEmpty);
      expect(source.resets, 0);

      Future<void> share(List<SharedFile> files) async {
        final next = service.shares.first;
        source.updates.add(files);
        await next.timeout(const Duration(seconds: 5));
      }

      await share([cached('a.jpg', mime: 'image/jpeg'), cached('b.pdf', mime: 'application/pdf')]);
      await share([cached('c.gif', mime: 'image/gif')]);
      source.updates.add(const []); // empty events are ignored
      await pumpEventQueue();

      expect(received, hasLength(2));
      expect(received[0].documents, hasLength(2));
      expect(received[1].documents, isEmpty);
      expect(received[1].unsupported, 1);
    });

    test('removes copies left over from a previous run', () async {
      final leftover = File('${importFolder()}${Platform.pathSeparator}shared_old.pdf')
        ..createSync(recursive: true);

      await service.start();

      expect(leftover.existsSync(), isFalse);
    });
  });
}
