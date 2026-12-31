import 'dart:convert';

import '../../domain/models/finance_models.dart';
import '../services/biometric_auth_service.dart';
import '../services/local_vault_service.dart';
import '../services/secure_crypto_service.dart';

/// Single source of truth for Kova's offline encrypted vault & authentication.
class FinanceRepository {
  FinanceRepository({
    required this._vaultService,
    required this._cryptoService,
    required this._biometricService,
  });

  final LocalVaultService _vaultService;
  final SecureCryptoService _cryptoService;
  final BiometricAuthService _biometricService;

  Future<VaultSnapshot> loadVault() async {
    await _cryptoService.ensurePasswordInitialized();
    return _vaultService.loadOrCreateEmpty();
  }

  Future<void> saveVault(VaultSnapshot snapshot) => _vaultService.save(snapshot);

  Future<VaultSnapshot> clearVault({AppSettings? preserveSettings}) =>
      _vaultService.clearToEmpty(preserveSettings: preserveSettings);

  Future<bool> verifyPassword(String password) =>
      _cryptoService.verifyPassword(password);

  Future<bool> isUsingDefaultPassword() =>
      _cryptoService.isUsingDefaultPassword();

  Future<void> changePassword(String newPassword) =>
      _cryptoService.setPassword(newPassword);

  Future<BiometricAuthStatus> authenticateWithFaceId() =>
      _biometricService.authenticate();

  String exportEncryptedBackup(VaultSnapshot snapshot, String passphrase) {
    final jsonText = jsonEncode(snapshot.toJson());
    return _cryptoService.encryptPortableBackup(jsonText, passphrase);
  }

  Future<VaultSnapshot> importEncryptedBackup(
    String payload,
    String passphrase,
  ) async {
    final plain = _cryptoService.decryptPortableBackup(payload, passphrase);
    final decoded = jsonDecode(plain) as Map<String, dynamic>;
    final snapshot = VaultSnapshot.fromJson(decoded);
    await _vaultService.save(snapshot);
    return snapshot;
  }

  String exportTransactionsCsv(VaultSnapshot snapshot) {
    final walletNames = {for (final w in snapshot.wallets) w.id: w.name};
    final buffer = StringBuffer('Ngay,Gio,TieuDe,DanhMuc,Loai,Vi,SoTienVND\n');
    for (final tx in snapshot.transactions) {
      String esc(String v) => '"${v.replaceAll('"', '""')}"';
      buffer.writeln(
        [
          esc(tx.dayLabel),
          esc(tx.timeLabel),
          esc(tx.title),
          esc(tx.categoryId.displayName),
          tx.type == TransactionType.income ? 'Thu' : 'Chi',
          esc(walletNames[tx.walletId] ?? tx.walletId),
          tx.type == TransactionType.income ? tx.amount : -tx.amount,
        ].join(','),
      );
    }
    return buffer.toString();
  }
}
