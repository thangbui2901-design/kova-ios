import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/finance_models.dart';
import 'secure_crypto_service.dart';

/// Persists the entire [VaultSnapshot] locally as AES-256 + HMAC-SHA256 ciphertext.
class LocalVaultService {
  LocalVaultService({
    required this._crypto,
    SharedPreferences? prefsForTests,
  }) : _prefsOverride = prefsForTests;

  static const _vaultCipherSlot = 'kova_encrypted_vault_blob_v1';

  final SecureCryptoService _crypto;
  final SharedPreferences? _prefsOverride;

  Future<SharedPreferences> _prefs() async {
    return _prefsOverride ?? await SharedPreferences.getInstance();
  }

  Future<VaultSnapshot> loadOrSeed() async {
    final prefs = await _prefs();
    final cipher = prefs.getString(_vaultCipherSlot);
    if (cipher != null && cipher.isNotEmpty) {
      try {
        final plain = await _crypto.decryptVaultJson(cipher);
        final decoded = jsonDecode(plain) as Map<String, dynamic>;
        return VaultSnapshot.fromJson(decoded);
      } catch (_) {
        // If key changed or blob corrupted, re-seed cleanly below.
      }
    }
    final seed = createDefaultSeed();
    await save(seed);
    return seed;
  }

  Future<void> save(VaultSnapshot snapshot) async {
    final prefs = await _prefs();
    final plain = jsonEncode(snapshot.toJson());
    final cipher = await _crypto.encryptVaultJson(plain);
    await prefs.setString(_vaultCipherSlot, cipher);
  }

  Future<VaultSnapshot> resetToSeed() async {
    final seed = createDefaultSeed();
    await save(seed);
    return seed;
  }

  static VaultSnapshot createDefaultSeed() {
    final now = DateTime(2026, 12, 31, 12, 10).millisecondsSinceEpoch;
    return VaultSnapshot(
      settings: const AppSettings(),
      budgets: const {
        CategoryId.food: 4500000,
        CategoryId.transport: 1500000,
        CategoryId.shopping: 2500000,
        CategoryId.bills: 2200000,
        CategoryId.fun: 1300000,
      },
      wallets: const [
        WalletAccount(
          id: 'vcb',
          name: 'Vietcombank',
          label: 'Tài khoản chính',
          cardNumber: '•••• 9012',
          balance: 28400000,
          badge: 'VCB',
          network: CardNetwork.visa,
          hasChip: true,
          colorValue: 0xFF007B40,
          gradientColors: [0xFF0A6E4B, 0xFF053E2B],
        ),
        WalletAccount(
          id: 'momo',
          name: 'MoMo',
          label: 'Ví điện tử',
          cardNumber: '098 ••• 421',
          balance: 3250000,
          badge: 'MM',
          network: CardNetwork.ewallet,
          hasChip: false,
          colorValue: 0xFFAE2070,
          gradientColors: [0xFFB91C6C, 0xFF680E3E],
        ),
        WalletAccount(
          id: 'vib',
          name: 'VIB Platinum',
          label: 'Thẻ tín dụng',
          cardNumber: '•••• 4829',
          balance: -2450000,
          badge: 'VIB',
          network: CardNetwork.mastercard,
          hasChip: true,
          creditLimit: 30000000,
          statementNote: 'Sao kê ngày 20',
          colorValue: 0xFF1E293B,
          gradientColors: [0xFF252832, 0xFF111318, 0xFF1A1D26],
        ),
        WalletAccount(
          id: 'cash',
          name: 'Tiền mặt',
          label: 'Ví cá nhân',
          cardNumber: 'VND',
          balance: 1200000,
          badge: 'TM',
          network: CardNetwork.ewallet,
          hasChip: false,
          colorValue: 0xFFD97706,
          gradientColors: [0xFFD97706, 0xFF92400E],
        ),
        WalletAccount(
          id: 'save',
          name: 'Quỹ tiết kiệm',
          label: 'Lãi 5,2%/năm',
          cardNumber: 'Tích lũy',
          balance: 12450000,
          badge: 'TK',
          network: CardNetwork.visa,
          hasChip: false,
          colorValue: 0xFF4F46E5,
          gradientColors: [0xFF4F46E5, 0xFF2E1065],
        ),
      ],
      goals: const [
        SavingGoal(
          id: 'g1',
          name: 'Quỹ dự phòng',
          subtitle: '6 tháng sinh hoạt',
          currentAmount: 34000000,
          targetAmount: 50000000,
          colorValue: 0xFF10B981,
        ),
        SavingGoal(
          id: 'g2',
          name: 'Phú Quốc',
          subtitle: 'Kỳ nghỉ tháng 4',
          currentAmount: 5400000,
          targetAmount: 8000000,
          colorValue: 0xFF0EA5E9,
        ),
        SavingGoal(
          id: 'g3',
          name: 'iPhone mới',
          subtitle: 'Lên đời cuối năm',
          currentAmount: 11200000,
          targetAmount: 28000000,
          colorValue: 0xFF8B5CF6,
        ),
      ],
      recurringBills: const [
        RecurringBill(
          id: 'r1',
          name: 'iCloud+ 200GB',
          brandLogo: 'icloud',
          gradientColors: [0xFF38BDF8, 0xFF0284C7],
          dueDateLabel: '03 Th1',
          amount: 69000,
          walletBadge: 'VIB',
        ),
        RecurringBill(
          id: 'r2',
          name: 'Tiền thuê nhà',
          brandLogo: 'homeRent',
          gradientColors: [0xFF10B981, 0xFF047857],
          dueDateLabel: '05 Th1',
          amount: 4500000,
          walletBadge: 'VCB',
        ),
        RecurringBill(
          id: 'r3',
          name: 'Spotify',
          brandLogo: 'spotify',
          gradientColors: [0xFF22C55E, 0xFF15803D],
          dueDateLabel: '10 Th1',
          amount: 59000,
          walletBadge: 'MoMo',
        ),
      ],
      dailyCurve: const [
        DailySpendPoint(dayLabel: '01', amount: 420000),
        DailySpendPoint(dayLabel: '05', amount: 680000),
        DailySpendPoint(dayLabel: '10', amount: 310000),
        DailySpendPoint(dayLabel: '14', amount: 940000),
        DailySpendPoint(dayLabel: '18', amount: 520000),
        DailySpendPoint(dayLabel: '22', amount: 1290000),
        DailySpendPoint(dayLabel: '26', amount: 640000),
        DailySpendPoint(dayLabel: '31', amount: 380000),
      ],
      calendarSpendK: const [
        120, 85, 310, 45, 620, 190, 95,
        240, 110, 75, 480, 130, 890, 210,
        150, 90, 340, 520, 160, 710, 140,
        1290, 230, 180, 95, 640, 580, 1850,
        320, 1450, 165,
      ],
      transactions: [
        FinanceTransaction(
          id: 'tx_1',
          title: 'Highlands Coffee',
          brandLogo: 'highlands',
          brandColorValue: 0xFF8B1E2D,
          amount: 55000,
          type: TransactionType.expense,
          categoryId: CategoryId.food,
          walletId: 'momo',
          dayLabel: 'Hôm nay',
          timeLabel: '09:15',
          createdAtMs: now - 1000,
        ),
        FinanceTransaction(
          id: 'tx_2',
          title: 'GrabCar',
          brandLogo: 'grab',
          brandColorValue: 0xFF00B14F,
          amount: 42000,
          type: TransactionType.expense,
          categoryId: CategoryId.transport,
          walletId: 'momo',
          dayLabel: 'Hôm nay',
          timeLabel: '08:20',
          createdAtMs: now - 2000,
        ),
        FinanceTransaction(
          id: 'tx_3',
          title: 'Cơm tấm Cali',
          brandLogo: 'food',
          brandColorValue: 0xFFD97706,
          amount: 68000,
          type: TransactionType.expense,
          categoryId: CategoryId.food,
          walletId: 'cash',
          dayLabel: 'Hôm nay',
          timeLabel: '12:10',
          createdAtMs: now - 3000,
        ),
        FinanceTransaction(
          id: 'tx_4',
          title: 'Uniqlo Vincom',
          brandLogo: 'uniqlo',
          brandColorValue: 0xFFE60012,
          amount: 1290000,
          type: TransactionType.expense,
          categoryId: CategoryId.shopping,
          walletId: 'vib',
          dayLabel: 'Hôm qua',
          timeLabel: '18:30',
          createdAtMs: now - 86400000,
        ),
        FinanceTransaction(
          id: 'tx_5',
          title: 'Điện lực EVN',
          brandLogo: 'evn',
          brandColorValue: 0xFF1D4ED8,
          amount: 1450000,
          type: TransactionType.expense,
          categoryId: CategoryId.bills,
          walletId: 'vcb',
          dayLabel: 'Hôm qua',
          timeLabel: '20:05',
          createdAtMs: now - 86401000,
        ),
        FinanceTransaction(
          id: 'tx_6',
          title: 'CGV Cinemas',
          brandLogo: 'cgv',
          brandColorValue: 0xFFDC2626,
          amount: 320000,
          type: TransactionType.expense,
          categoryId: CategoryId.fun,
          walletId: 'momo',
          dayLabel: '29 Th12',
          timeLabel: '19:45',
          createdAtMs: now - 172800000,
        ),
        FinanceTransaction(
          id: 'tx_7',
          title: 'WinMart+',
          brandLogo: 'cart',
          brandColorValue: 0xFFEA580C,
          amount: 1850000,
          type: TransactionType.expense,
          categoryId: CategoryId.food,
          walletId: 'vcb',
          dayLabel: '28 Th12',
          timeLabel: '17:20',
          createdAtMs: now - 259200000,
        ),
        FinanceTransaction(
          id: 'tx_8',
          title: 'Petrolimex',
          brandLogo: 'fuel',
          brandColorValue: 0xFF0284C7,
          amount: 580000,
          type: TransactionType.expense,
          categoryId: CategoryId.transport,
          walletId: 'cash',
          dayLabel: '27 Th12',
          timeLabel: '16:00',
          createdAtMs: now - 345600000,
        ),
        FinanceTransaction(
          id: 'tx_9',
          title: 'Lương tháng 12',
          brandLogo: 'salary',
          brandColorValue: 0xFF047857,
          amount: 24500000,
          type: TransactionType.income,
          categoryId: CategoryId.income,
          walletId: 'vcb',
          dayLabel: '25 Th12',
          timeLabel: '10:00',
          createdAtMs: now - 518400000,
        ),
      ],
    );
  }
}
