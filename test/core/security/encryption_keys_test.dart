import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/core/security/encryption_keys.dart';

import '../../helpers/memory_secret_store.dart';

void main() {
  test('generates a random 256-bit key once and then reuses it', () async {
    final store = MemorySecretStore();
    final keys = EncryptionKeyManager(store);
    expect(await keys.readDatabaseKey(), isNull);

    final first = await keys.getOrCreateDatabaseKey();
    expect(first, hasLength(32));
    expect(store.values[EncryptionKeyManager.databaseKeyName], base64Encode(first));
    expect(await keys.getOrCreateDatabaseKey(), first);
    expect(await EncryptionKeyManager(store).readDatabaseKey(), first);
  });

  test('database and file keys are independent', () async {
    final keys = EncryptionKeyManager(MemorySecretStore());
    final db = await keys.getOrCreateDatabaseKey();
    final file = await keys.getOrCreateFileKey();
    expect(db, isNot(equals(file)));
  });

  test('a secure-store read error is never treated as "no key yet"', () async {
    final store = MemorySecretStore();
    final keys = EncryptionKeyManager(store);
    final original = await keys.getOrCreateDatabaseKey();
    store.failReads = true;
    await expectLater(keys.getOrCreateDatabaseKey(), throwsStateError);
    store.failReads = false;
    expect(await keys.readDatabaseKey(), original);
  });

  test('a corrupt stored key is reported, not replaced', () async {
    final store = MemorySecretStore()..values[EncryptionKeyManager.fileKeyName] = base64Encode([1, 2, 3]);
    final keys = EncryptionKeyManager(store);
    await expectLater(keys.getOrCreateFileKey(), throwsA(isA<CorruptKeyException>()));
    expect(store.values[EncryptionKeyManager.fileKeyName], base64Encode([1, 2, 3]));
  });

  test('SQLCipher raw key literal', () {
    final literal = sqlCipherKeyLiteral(Uint8List.fromList(List.filled(32, 0xab)));
    expect(literal, "x'${'ab' * 32}'");
    expect(() => sqlCipherKeyLiteral(Uint8List.fromList([1])), throwsArgumentError);
  });
}

