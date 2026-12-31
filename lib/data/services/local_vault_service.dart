import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/finance_models.dart';
import 'secure_crypto_service.dart';

/// Persists the entire [VaultSnapshot] locally as AES-256 + HMAC-SHA256 ciphertext.
/// Starts completely empty with ZERO pre-populated sample data.
class LocalVaultService {
  LocalVaultService({
    required this._crypto,
    SharedPreferences? prefsForTests,
  }) : _prefsOverride = prefsForTests;

  // Bumped to v2 so upgrading devices start cleanly with zero old mock data.
  static const _vaultCipherSlot = 'kova_encrypted_vault_blob_v2';

  final SecureCryptoService _crypto;
  final SharedPreferences? _prefsOverride;

  Future<SharedPreferences> _prefs() async {
    return _prefsOverride ?? await SharedPreferences.getInstance();
  }

  Future<VaultSnapshot> loadOrCreateEmpty() async {
    final prefs = await _prefs();
    final cipher = prefs.getString(_vaultCipherSlot);
    if (cipher != null && cipher.isNotEmpty) {
      try {
        final plain = await _crypto.decryptVaultJson(cipher);
        final decoded = jsonDecode(plain) as Map<String, dynamic>;
        return VaultSnapshot.fromJson(decoded);
      } catch (_) {
        // Re-initialize cleanly if corrupted or key changed.
      }
    }
    final empty = createEmptyVault();
    await save(empty);
    return empty;
  }

  Future<void> save(VaultSnapshot snapshot) async {
    final prefs = await _prefs();
    final plain = jsonEncode(snapshot.toJson());
    final cipher = await _crypto.encryptVaultJson(plain);
    await prefs.setString(_vaultCipherSlot, cipher);
  }

  Future<VaultSnapshot> clearToEmpty({AppSettings? preserveSettings}) async {
    final empty = createEmptyVault(settings: preserveSettings);
    await save(empty);
    return empty;
  }

  static VaultSnapshot createEmptyVault({AppSettings? settings}) {
    return VaultSnapshot(
      wallets: const [],
      transactions: const [],
      budgets: const {},
      goals: const [],
      recurringBills: const [],
      settings: settings ?? const AppSettings(),
    );
  }
}
