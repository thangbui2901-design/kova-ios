import 'package:flutter_test/flutter_test.dart';
import 'package:kova/data/services/secure_crypto_service.dart';

void main() {
  group('SecureCryptoService', () {
    late Map<String, String> memoryStore;
    late SecureCryptoService crypto;

    setUp(() {
      memoryStore = <String, String>{};
      crypto = SecureCryptoService(memoryStoreForTests: memoryStore);
    });

    test('encrypts and decrypts vault JSON with AES-256 + HMAC integrity', () async {
      const sample = '{"owner":"Bui Duc Thang","balance":42850000}';
      final cipher = await crypto.encryptVaultJson(sample);
      expect(cipher, isNot(contains('42850000')));
      expect(cipher.split('.').length, equals(3));

      final decrypted = await crypto.decryptVaultJson(cipher);
      expect(decrypted, equals(sample));
    });

    test('detects tampered ciphertext via HMAC-SHA256 verification', () async {
      final cipher = await crypto.encryptVaultJson('{"balance":100}');
      final parts = cipher.split('.');
      final tampered = '${parts[0]}.${parts[1]}X.${parts[2]}';
      expect(
        () => crypto.decryptVaultJson(tampered),
        throwsA(isA<FormatException>()),
      );
    });

    test('initializes default password and supports changing passwords', () async {
      expect(await crypto.verifyPassword('123456'), isTrue);
      expect(await crypto.verifyPassword('wrong'), isFalse);

      await crypto.setPassword('kova2026');
      expect(await crypto.verifyPassword('123456'), isFalse);
      expect(await crypto.verifyPassword('kova2026'), isTrue);
    });

    test('exports and restores portable encrypted backup with passphrase', () {
      const payload = '{"wallets":["vcb","momo"],"version":1}';
      final bundle = crypto.encryptPortableBackup(payload, 'secret99');
      expect(bundle.startsWith('KOVA-VAULT-V1:'), isTrue);

      final restored = crypto.decryptPortableBackup(bundle, 'secret99');
      expect(restored, equals(payload));

      expect(
        () => crypto.decryptPortableBackup(bundle, 'wrongpass'),
        throwsA(isA<FormatException>()),
      );
    });
  });
}
