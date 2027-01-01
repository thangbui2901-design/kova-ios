import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:kova/data/repositories/finance_repository.dart';
import 'package:kova/data/services/biometric_auth_service.dart';
import 'package:kova/data/services/cloud_sync_service.dart';
import 'package:kova/data/services/cloud_sync_transport.dart';
import 'package:kova/data/services/local_vault_service.dart';
import 'package:kova/data/services/secure_crypto_service.dart';
import 'package:kova/domain/models/finance_models.dart';
import 'package:kova/domain/use_cases/vault_merger.dart';
import 'package:kova/ui/core/state/kova_view_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Simulates a live Firebase Realtime Database with SSE broadcast across devices.
class FakeFirebaseHub {
  final Map<String, Map<String, dynamic>> store = {};
  final Map<String, List<StreamController<CloudSseEvent>>> listeners = {};

  CloudSyncTransport createClient() => _FakeTransport(this);

  void put(String key, Map<String, dynamic> body) {
    store[key] = Map<String, dynamic>.from(body);
    final subs = listeners[key] ?? const [];
    final sseJson = jsonEncode({'path': '/', 'data': body});
    for (final ctrl in subs.toList()) {
      if (!ctrl.isClosed) {
        ctrl.add(CloudSseEvent(event: 'put', data: sseJson));
      }
    }
  }
}

class _FakeTransport implements CloudSyncTransport {
  _FakeTransport(this.hub);

  final FakeFirebaseHub hub;
  final List<StreamController<CloudSseEvent>> _mine = [];

  @override
  bool get isSupported => true;

  @override
  Future<Map<String, dynamic>?> getJson(Uri uri) async {
    return hub.store[uri.toString()];
  }

  @override
  Future<void> putJson(Uri uri, Map<String, dynamic> body) async {
    hub.put(uri.toString(), body);
  }

  @override
  Stream<CloudSseEvent> openSseStream(Uri uri) {
    final key = uri.toString();
    final ctrl = StreamController<CloudSseEvent>.broadcast();
    _mine.add(ctrl);
    hub.listeners.putIfAbsent(key, () => []).add(ctrl);
    return ctrl.stream;
  }

  @override
  void dispose() {
    for (final c in _mine) {
      c.close();
    }
    _mine.clear();
  }
}

Future<KovaViewModel> _createDeviceVm(FakeFirebaseHub hub) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final crypto = SecureCryptoService(memoryStoreForTests: {});
  final vault = LocalVaultService(crypto: crypto, prefsForTests: prefs);
  final repo = FinanceRepository(
    vaultService: vault,
    cryptoService: crypto,
    biometricService: BiometricAuthService(),
  );
  final sync = CloudSyncService(crypto: crypto, transport: hub.createClient());
  final vm = KovaViewModel(repository: repo, cloudSyncService: sync);
  await vm.initialize();
  return vm;
}

void main() {
  group('E2EE Cloud Sync & VaultMerger', () {
    test('encodes/decodes 1-tap pairing code and encrypts cloud payload opaquely', () {
      final crypto = SecureCryptoService(memoryStoreForTests: {});
      final key = crypto.generateRandomSyncKey();
      expect(key, startsWith('KOVA-'));
      expect(key.length, equals(19));

      final code = crypto.encodeSyncPairingCode(
        databaseUrl: 'https://kova-demo-default-rtdb.asia-southeast1.firebasedatabase.app',
        syncKey: key,
      );
      final decoded = crypto.decodeSyncPairingCode(code);
      expect(
        decoded.databaseUrl,
        equals('https://kova-demo-default-rtdb.asia-southeast1.firebasedatabase.app'),
      );
      expect(decoded.syncKey, equals(key));

      final cipher = crypto.encryptSyncPayload('{"title":"Highlands 55k"}', key);
      expect(cipher.contains('Highlands'), isFalse);
      expect(crypto.decryptSyncPayload(cipher, key), equals('{"title":"Highlands 55k"}'));
      expect(
        () => crypto.decryptSyncPayload(cipher, 'WRONG-SYNC-KEY'),
        throwsFormatException,
      );
    });

    test('syncs realtime via SSE from iPhone A to iPhone B with zero plaintext on cloud', () async {
      final hub = FakeFirebaseHub();
      final phoneA = await _createDeviceVm(hub);
      final phoneB = await _createDeviceVm(hub);
      addTearDown(() {
        phoneA.dispose();
        phoneB.dispose();
      });

      final syncKey = phoneA.generateRandomSyncKey();
      const dbUrl = 'https://kova-personal-default-rtdb.asia-southeast1.firebasedatabase.app';

      // Connect Phone A
      final okA = await phoneA.configureAndStartCloudSync(
        databaseUrl: dbUrl,
        syncKey: syncKey,
        enabled: true,
      );
      expect(okA, isTrue);

      // Pair Phone B via 1-tap pairing code
      final pairingCode = phoneA.encodeSyncPairingCode();
      final okB = await phoneB.applySyncPairingCode(pairingCode);
      expect(okB, isTrue);

      // Phone A logs a wallet + expense
      final vcb = await phoneA.addWallet(
        name: 'Vietcombank',
        label: 'Chính',
        initialBalance: 10000000,
        network: CardNetwork.visa,
        colorValue: 0xFF0A6E4B,
        gradientColors: const [0xFF0A6E4B, 0xFF053E2B],
      );
      await phoneA.addTransaction(
        amount: 55000,
        type: TransactionType.expense,
        categoryId: CategoryId.food,
        walletId: vcb.id,
        title: 'Highlands Coffee',
      );

      // Wait for 350ms debounce + SSE realtime delivery to Phone B
      await Future<void>.delayed(const Duration(milliseconds: 550));

      // Cloud storage contains ONLY encrypted ciphertext (zero plaintext leakage!)
      expect(hub.store.values.length, equals(1));
      final cloudRaw = jsonEncode(hub.store.values.first);
      expect(cloudRaw.contains('Highlands'), isFalse);
      expect(cloudRaw.contains('Vietcombank'), isFalse);
      expect(hub.store.values.first['ciphertext'], startsWith('KOVA-VAULT-V1:'));

      // Phone B automatically received the wallet and transaction in realtime!
      expect(phoneB.wallets.length, equals(1));
      expect(phoneB.wallets.first.name, equals('Vietcombank'));
      expect(phoneB.transactions.length, equals(1));
      expect(phoneB.transactions.first.title, equals('Highlands Coffee'));
      expect(phoneB.totalBalance, equals(9945000));
    });

    test('VaultMerger merges concurrent offline edits without losing items and respects tombstones', () {
      const txOld = FinanceTransaction(
        id: 'tx_old',
        title: 'Cũ bị xoá',
        brandLogo: 'food',
        brandColorValue: 0xFFF59E0B,
        amount: 20000,
        type: TransactionType.expense,
        categoryId: CategoryId.food,
        walletId: 'w1',
        dayLabel: 'Hôm nay',
        timeLabel: '08:00',
        createdAtMs: 1000,
      );
      const txA = FinanceTransaction(
        id: 'tx_a',
        title: 'Cà phê trên máy A',
        brandLogo: 'highlands',
        brandColorValue: 0xFFB22830,
        amount: 55000,
        type: TransactionType.expense,
        categoryId: CategoryId.food,
        walletId: 'w1',
        dayLabel: 'Hôm nay',
        timeLabel: '09:00',
        createdAtMs: 2000,
      );
      const txB = FinanceTransaction(
        id: 'tx_b',
        title: 'Grab trên máy B',
        brandLogo: 'grab',
        brandColorValue: 0xFF00B14F,
        amount: 42000,
        type: TransactionType.expense,
        categoryId: CategoryId.transport,
        walletId: 'w1',
        dayLabel: 'Hôm nay',
        timeLabel: '09:30',
        createdAtMs: 3000,
      );

      final local = VaultSnapshot(
        wallets: const [],
        transactions: const [txA],
        budgets: const {},
        goals: const [],
        recurringBills: const [],
        deletedIds: {'tx_old': DateTime.now().millisecondsSinceEpoch},
        updatedAtMs: 5000,
        settings: const AppSettings(isDarkMode: true),
      );
      final remote = const VaultSnapshot(
        wallets: [],
        transactions: [txB, txOld],
        budgets: {},
        goals: [],
        recurringBills: [],
        updatedAtMs: 6000,
        settings: AppSettings(isDarkMode: false, ownerName: 'Thang Bui'),
      );

      final merged = VaultMerger.merge(
        local: local,
        remote: remote,
        hasUnsyncedLocalChanges: true,
      );

      final ids = merged.transactions.map((t) => t.id).toSet();
      expect(ids, containsAll({'tx_a', 'tx_b'}));
      expect(ids.contains('tx_old'), isFalse);
      // Preserves device-local dark mode while syncing ownerName
      expect(merged.settings.isDarkMode, isTrue);
      expect(merged.settings.ownerName, equals('Thang Bui'));
    });
  });
}
