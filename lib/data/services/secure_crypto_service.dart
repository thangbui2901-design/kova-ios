import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:encrypt/encrypt.dart' as enc;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Offline AES-256-CBC + HMAC-SHA256 vault cryptography and password hashing.
///
/// Keys are persisted in iOS Keychain / Android Keystore / WebCrypto via
/// [FlutterSecureStorage]. An optional in-memory map can be supplied in tests.
class SecureCryptoService {
  SecureCryptoService({
    FlutterSecureStorage? secureStorage,
    Map<String, String>? memoryStoreForTests,
  }) : _secureStorage =
           secureStorage ??
           const FlutterSecureStorage(
             iOptions: IOSOptions(
               accessibility: KeychainAccessibility.first_unlock_this_device,
             ),
           ),
       _memoryStore = memoryStoreForTests;

  static const _masterKeySlot = 'kova_vault_master_key_v1';
  static const _passwordHashSlot = 'kova_vault_password_hash_v1';
  static const _passwordSaltSlot = 'kova_vault_password_salt_v1';
  static const _syncConfigSlot = 'kova_cloud_sync_config_v1';
  static const _deviceIdSlot = 'kova_device_id_v1';
  static const _defaultPassword = '123456';
  static const _backupHeader = 'KOVA-VAULT-V1:';
  static const _syncPairingHeader = 'KOVA-SYNC-V1:';

  final FlutterSecureStorage _secureStorage;
  final Map<String, String>? _memoryStore;
  final Random _secureRandom = Random.secure();

  Future<String?> _readSecret(String key) async {
    if (_memoryStore != null) return _memoryStore[key];
    try {
      return await _secureStorage.read(key: key);
    } catch (_) {
      return null;
    }
  }

  Future<void> _writeSecret(String key, String value) async {
    if (_memoryStore != null) {
      _memoryStore[key] = value;
      return;
    }
    try {
      await _secureStorage.write(key: key, value: value);
    } catch (_) {
      // Fallback gracefully on hosts without native keystore access.
    }
  }

  Uint8List _randomBytes(int length) {
    final out = Uint8List(length);
    for (var i = 0; i < length; i++) {
      out[i] = _secureRandom.nextInt(256);
    }
    return out;
  }

  Future<Uint8List> _getOrCreateMasterKey() async {
    final existing = await _readSecret(_masterKeySlot);
    if (existing != null) {
      try {
        final decoded = base64Decode(existing);
        if (decoded.length == 32) return Uint8List.fromList(decoded);
      } catch (_) {
        // Re-generate below if corrupted.
      }
    }
    final generated = _randomBytes(32);
    await _writeSecret(_masterKeySlot, base64Encode(generated));
    return generated;
  }

  /// Encrypts [plainJson] using AES-256-CBC with a random IV and appends an
  /// HMAC-SHA256 integrity tag (Encrypt-then-MAC).
  Future<String> encryptVaultJson(String plainJson) async {
    final keyBytes = await _getOrCreateMasterKey();
    return _encryptWithKeyBytes(plainJson, keyBytes);
  }

  /// Verifies HMAC-SHA256 authenticity and decrypts the vault payload.
  Future<String> decryptVaultJson(String envelope) async {
    final keyBytes = await _getOrCreateMasterKey();
    return _decryptWithKeyBytes(envelope, keyBytes);
  }

  /// Creates a portable password-encrypted backup string for offline storage.
  String encryptPortableBackup(String plainJson, String passphrase) {
    final salt = _randomBytes(16);
    final derivedKey = _deriveKey(passphrase, salt);
    final sealed = _encryptWithKeyBytes(plainJson, derivedKey);
    return '$_backupHeader${base64Encode(salt)}.$sealed';
  }

  /// Decrypts a portable backup string created by [encryptPortableBackup].
  String decryptPortableBackup(String backupPayload, String passphrase) {
    final trimmed = backupPayload.trim();
    if (!trimmed.startsWith(_backupHeader)) {
      throw const FormatException('Định dạng file sao lưu Kova không hợp lệ.');
    }
    final body = trimmed.substring(_backupHeader.length);
    final firstDot = body.indexOf('.');
    if (firstDot <= 0) {
      throw const FormatException('Dữ liệu sao lưu bị thiếu muối mã hóa.');
    }
    final salt = Uint8List.fromList(base64Decode(body.substring(0, firstDot)));
    final sealed = body.substring(firstDot + 1);
    final derivedKey = _deriveKey(passphrase, salt);
    return _decryptWithKeyBytes(sealed, derivedKey);
  }

  String _encryptWithKeyBytes(String plainText, Uint8List keyBytes) {
    final ivBytes = _randomBytes(16);
    final encrypter = enc.Encrypter(
      enc.AES(enc.Key(keyBytes), mode: enc.AESMode.cbc),
    );
    final encrypted = encrypter.encrypt(plainText, iv: enc.IV(ivBytes));
    final ivB64 = base64Encode(ivBytes);
    final cipherB64 = encrypted.base64;
    final mac = _computeMac(keyBytes, '$ivB64.$cipherB64');
    return '$ivB64.$cipherB64.$mac';
  }

  String _decryptWithKeyBytes(String envelope, Uint8List keyBytes) {
    final parts = envelope.split('.');
    if (parts.length != 3) {
      throw const FormatException('Gói dữ liệu mã hóa không đúng cấu trúc.');
    }
    final ivB64 = parts[0];
    final cipherB64 = parts[1];
    final expectedMac = parts[2];
    final actualMac = _computeMac(keyBytes, '$ivB64.$cipherB64');
    if (!_constantTimeEquals(actualMac, expectedMac)) {
      throw const FormatException('Sai mật khẩu hoặc dữ liệu đã bị thay đổi.');
    }
    final ivBytes = Uint8List.fromList(base64Decode(ivB64));
    final encrypter = enc.Encrypter(
      enc.AES(enc.Key(keyBytes), mode: enc.AESMode.cbc),
    );
    return encrypter.decrypt64(cipherB64, iv: enc.IV(ivBytes));
  }

  String _computeMac(Uint8List keyBytes, String message) {
    final macKey = sha256.convert([...keyBytes, 0x4B, 0x4F, 0x56, 0x41]).bytes;
    final hmac = Hmac(sha256, macKey);
    return base64Encode(hmac.convert(utf8.encode(message)).bytes);
  }

  Uint8List _deriveKey(String passphrase, Uint8List salt) {
    var digest = sha256.convert([...salt, ...utf8.encode(passphrase)]).bytes;
    for (var i = 0; i < 4000; i++) {
      digest = sha256.convert([...digest, ...salt, i & 0xFF]).bytes;
    }
    return Uint8List.fromList(digest);
  }

  bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }

  /// Ensures a salted password hash exists (defaults to `123456` on first run).
  Future<void> ensurePasswordInitialized() async {
    final existingHash = await _readSecret(_passwordHashSlot);
    if (existingHash != null && existingHash.isNotEmpty) return;
    await setPassword(_defaultPassword);
  }

  Future<void> setPassword(String newPassword) async {
    final salt = _randomBytes(16);
    final derived = _deriveKey(newPassword, salt);
    await _writeSecret(_passwordSaltSlot, base64Encode(salt));
    await _writeSecret(_passwordHashSlot, base64Encode(derived));
  }

  Future<bool> isUsingDefaultPassword() async {
    return verifyPassword(_defaultPassword);
  }

  Future<bool> verifyPassword(String candidate) async {
    await ensurePasswordInitialized();
    final saltB64 = await _readSecret(_passwordSaltSlot);
    final hashB64 = await _readSecret(_passwordHashSlot);
    if (saltB64 == null || hashB64 == null) {
      return candidate == _defaultPassword;
    }
    final salt = Uint8List.fromList(base64Decode(saltB64));
    final derived = base64Encode(_deriveKey(candidate, salt));
    return _constantTimeEquals(derived, hashB64);
  }

  // MARK: - E2EE Cloud Sync Keychain & Pairing Helpers

  Future<String?> readSyncConfigJson() => _readSecret(_syncConfigSlot);

  Future<void> writeSyncConfigJson(String json) =>
      _writeSecret(_syncConfigSlot, json);

  Future<String> getOrCreateDeviceId() async {
    final existing = await _readSecret(_deviceIdSlot);
    if (existing != null && existing.isNotEmpty) return existing;
    final bytes = _randomBytes(8);
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    final created = 'dev_$hex';
    await _writeSecret(_deviceIdSlot, created);
    return created;
  }

  /// Generates a human-friendly high-entropy E2EE Sync Key (`KOVA-XXXX-XXXX-XXXX`).
  String generateRandomSyncKey() {
    const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    String group() => List.generate(
      4,
      (_) => alphabet[_secureRandom.nextInt(alphabet.length)],
    ).join();
    return 'KOVA-${group()}-${group()}-${group()}';
  }

  /// Derives a deterministic opaque 32-char hex room path from [syncKey]
  /// (domain-separated from the encryption key so server paths leak zero key bits).
  String deriveSyncRoomId(String syncKey) {
    final digest = sha256.convert(
      utf8.encode('kova:sync:room:v1:${syncKey.trim()}'),
    );
    return digest.toString().substring(0, 32);
  }

  /// Encrypts vault JSON for zero-knowledge cloud sync (AES-256-CBC + HMAC-SHA256).
  String encryptSyncPayload(String plainJson, String syncKey) {
    return encryptPortableBackup(plainJson, 'kova:sync:e2ee:${syncKey.trim()}');
  }

  /// Verifies HMAC-SHA256 and decrypts a cloud sync payload.
  String decryptSyncPayload(String ciphertext, String syncKey) {
    return decryptPortableBackup(ciphertext, 'kova:sync:e2ee:${syncKey.trim()}');
  }

  /// Encodes Database URL + Sync Key into a single 1-tap pairing code for Phone 2.
  String encodeSyncPairingCode({
    required String databaseUrl,
    required String syncKey,
  }) {
    final payload = jsonEncode({
      'u': databaseUrl.trim(),
      'k': syncKey.trim(),
    });
    return '$_syncPairingHeader${base64UrlEncode(utf8.encode(payload))}';
  }

  /// Decodes a pairing code created by [encodeSyncPairingCode].
  ({String databaseUrl, String syncKey}) decodeSyncPairingCode(String raw) {
    final trimmed = raw.trim();
    if (!trimmed.startsWith(_syncPairingHeader)) {
      throw const FormatException(
        'Mã ghép nối không hợp lệ (cần bắt đầu bằng KOVA-SYNC-V1:).',
      );
    }
    final encoded = trimmed.substring(_syncPairingHeader.length).trim();
    final decodedStr = utf8.decode(base64Url.decode(encoded));
    final map = jsonDecode(decodedStr) as Map<String, dynamic>;
    final url = (map['u'] as String? ?? '').trim();
    final key = (map['k'] as String? ?? '').trim();
    if (url.isEmpty || key.length < 6) {
      throw const FormatException('Mã ghép nối thiếu URL hoặc Sync Key.');
    }
    return (databaseUrl: url, syncKey: key);
  }
}
