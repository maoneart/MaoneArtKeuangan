import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/category_model.dart';
import '../models/transaction_model.dart';
import '../models/debt_model.dart';
import '../models/saving_model.dart';
import '../models/credit_model.dart';
import '../models/financial_summary.dart';
import '../services/database_helper.dart';
import '../services/gemini_service.dart';
import '../services/phpmyadmin_service.dart';
import '../utils/category_resolver.dart';

// Database Instance Provider
final databaseProvider = Provider<DatabaseHelper>((ref) => DatabaseHelper.instance);

// Filter Periode Bulan (Format: 'YYYY-MM', default: bulan sekarang)
final selectedMonthProvider = StateProvider<String>((ref) {
  final now = DateTime.now();
  return '${now.year}-${now.month.toString().padLeft(2, '0')}';
});

// Filter Tipe Transaksi ('semua', 'pemasukan', 'pengeluaran')
final transactionTypeFilterProvider = StateProvider<String>((ref) => 'semua');

// Search Query Transaksi
final transactionSearchQueryProvider = StateProvider<String>((ref) => '');

// 1. Categories Provider
final categoriesProvider = FutureProvider<List<CategoryModel>>((ref) async {
  final db = ref.watch(databaseProvider);
  return await db.getCategories();
});

// 2. Financial Summary Provider
final financialSummaryProvider = FutureProvider<FinancialSummary>((ref) async {
  final db = ref.watch(databaseProvider);
  final month = ref.watch(selectedMonthProvider);
  return await db.getFinancialSummary(month: month);
});

// 3. Transactions Provider
final transactionsProvider = FutureProvider<List<TransactionModel>>((ref) async {
  final db = ref.watch(databaseProvider);
  final month = ref.watch(selectedMonthProvider);
  final type = ref.watch(transactionTypeFilterProvider);
  final query = ref.watch(transactionSearchQueryProvider);

  return await db.getTransactions(
    month: month,
    type: type,
    searchQuery: query,
  );
});

// 4. Debts Provider
final debtsProvider = FutureProvider<List<DebtModel>>((ref) async {
  final db = ref.watch(databaseProvider);
  return await db.getDebts();
});

// 5. Savings Provider
final savingsProvider = FutureProvider<List<SavingModel>>((ref) async {
  final db = ref.watch(databaseProvider);
  return await db.getSavings();
});

// 6. Paylater & Kartu Kredit Provider
final creditsProvider = FutureProvider<List<CreditModel>>((ref) async {
  final db = ref.watch(databaseProvider);
  return await db.getCredits();
});

// 7. Anggaran Bulanan (Budgeting) Provider
final budgetsProvider = FutureProvider<Map<int, double>>((ref) async {
  final db = ref.watch(databaseProvider);
  return await db.getBudgets();
});

// Notifier untuk memicu refresh data global
class FinancialController extends StateNotifier<AsyncValue<void>> {
  final Ref ref;

  FinancialController(this.ref) : super(const AsyncValue.data(null));

  bool _isSyncing = false;
  bool _syncPending = false;

  Future<void> addTransaction(TransactionModel tx) async {
    state = const AsyncValue.loading();
    try {
      final db = ref.read(databaseProvider);
      await db.insertTransaction(tx);
      _refreshAll();
      _autoSyncToPhpMyAdmin();
      state = const AsyncValue.data(null);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<Map<String, dynamic>> syncWithPhpMyAdmin() async {
    final db = ref.read(databaseProvider);
    final result = await PhpMyAdminService.pullFromServer(db);
    _refreshAll();
    return result;
  }

  void _autoSyncToPhpMyAdmin() async {
    if (_isSyncing) {
      _syncPending = true;
      return;
    }
    _isSyncing = true;
    _syncPending = false;
    try {
      final db = ref.read(databaseProvider);
      await PhpMyAdminService.syncFull(db);
      _refreshAll();
    } catch (_) {
    } finally {
      _isSyncing = false;
      if (_syncPending) {
        _syncPending = false;
        _autoSyncToPhpMyAdmin();
      }
    }
  }

  Future<int> saveBatchParsedTransactions({
    required List<ParsedTransaction> transactions,
    required List<CategoryModel> categories,
    required List<SavingModel> savings,
    required List<DebtModel> debts,
  }) async {
    state = const AsyncValue.loading();
    final db = ref.read(databaseProvider);
    int savedCount = 0;

    try {
      for (final tx in transactions) {
        if (tx.isSaved) continue;

        if (tx.type == 'pemasukan' || tx.type == 'pengeluaran') {
          final resolvedCat = CategoryResolver.resolveCategory(
            note: tx.note,
            categoryHint: tx.categoryName,
            categoryId: tx.categoryId,
            type: tx.type,
            categories: categories,
          );
          final catId = resolvedCat.id ?? 1;

          final exists = await db.transactionExists(
            date: tx.date,
            amount: tx.amount,
            note: tx.note,
          );

          if (!exists) {
            await db.insertTransaction(TransactionModel(
              date: tx.date,
              type: tx.type,
              categoryId: catId,
              amount: tx.amount,
              note: tx.note,
            ));
            savedCount++;
          }
          tx.isSaved = true;
        } else if (tx.type == 'bayar_hutang') {
          DebtModel? targetDebt;
          if (debts.isNotEmpty) {
            if (tx.personName != null && tx.personName!.isNotEmpty) {
              targetDebt = debts.firstWhere(
                (d) => d.isDebt && (d.debtorName.toLowerCase().contains(tx.personName!.toLowerCase()) ||
                    tx.personName!.toLowerCase().contains(d.debtorName.toLowerCase())),
                orElse: () => debts.firstWhere((d) => d.isDebt && !d.isSettled, orElse: () => debts.first),
              );
            } else {
              targetDebt = debts.firstWhere((d) => d.isDebt && !d.isSettled, orElse: () => debts.first);
            }
          }

          if (targetDebt != null && targetDebt.id != null) {
            await db.addDebtPayment(
              targetDebt.id!,
              tx.amount,
              tx.date,
              note: tx.note,
            );
            savedCount++;
          } else {
            final resolvedCat = CategoryResolver.resolveCategory(
              note: tx.note,
              categoryHint: 'Tagihan & Listrik',
              type: 'pengeluaran',
              categories: categories,
            );
            final exists = await db.transactionExists(
              date: tx.date,
              amount: tx.amount,
              note: tx.note,
            );
            if (!exists) {
              await db.insertTransaction(TransactionModel(
                date: tx.date,
                type: 'pengeluaran',
                categoryId: resolvedCat.id ?? 1,
                amount: tx.amount,
                note: tx.note,
              ));
              savedCount++;
            }
          }
          tx.isSaved = true;
        } else if (tx.type == 'hutang' || tx.type == 'piutang') {
          final personName = tx.personName != null && tx.personName!.isNotEmpty ? tx.personName! : 'Rekan / Pihak Lain';
          final exists = await db.debtExists(debtorName: personName, totalAmount: tx.amount);
          if (!exists) {
            await db.insertDebt(DebtModel(
              debtorName: personName,
              type: tx.type,
              totalAmount: tx.amount,
              remainingAmount: tx.amount,
              borrowDate: tx.date,
              dueDate: tx.dueDate,
              tenorMonths: tx.tenorMonths,
              dueDay: tx.dueDay,
              monthlyInstallment: tx.monthlyInstallment,
              note: tx.note,
            ));
            savedCount++;
          }
          tx.isSaved = true;
        } else if (tx.type == 'target_tabungan') {
          final targetName = tx.targetName != null && tx.targetName!.isNotEmpty ? tx.targetName! : 'Tabungan Impian';
          final exists = await db.savingExists(name: targetName);
          if (!exists) {
            await db.insertSaving(SavingModel(
              name: targetName,
              targetAmount: (tx.targetAmount != null && tx.targetAmount! > 0) ? tx.targetAmount! : tx.amount,
              collectedAmount: 0.0,
              note: tx.note,
            ));
            savedCount++;
          }
          tx.isSaved = true;
        } else if (tx.type == 'setoran_tabungan') {
          SavingModel? targetSaving;
          if (savings.isNotEmpty) {
            targetSaving = savings.firstWhere(
              (s) => tx.targetName != null && (s.name.toLowerCase().contains(tx.targetName!.toLowerCase()) ||
                  tx.targetName!.toLowerCase().contains(s.name.toLowerCase())),
              orElse: () => savings.first,
            );
          }

          if (targetSaving != null && targetSaving.id != null) {
            await db.addSavingDeposit(
              targetSaving.id!,
              tx.amount,
              tx.date,
              note: tx.note,
            );
            savedCount++;
          } else {
            final targetName = tx.targetName != null && tx.targetName!.isNotEmpty ? tx.targetName! : 'Tabungan Impian';
            final exists = await db.savingExists(name: targetName);
            if (!exists) {
              await db.insertSaving(SavingModel(
                name: targetName,
                targetAmount: tx.amount * 5,
                collectedAmount: tx.amount,
                note: tx.note,
              ));
              savedCount++;
            }
          }
          tx.isSaved = true;
        }
      }

      await db.removeDuplicateTransactions();
      _refreshAll();
      _autoSyncToPhpMyAdmin();
      state = const AsyncValue.data(null);
      return savedCount;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return savedCount;
    }
  }

  Future<void> updateTransaction(TransactionModel transaction) async {
    final db = ref.read(databaseProvider);
    await db.updateTransaction(transaction);
    PhpMyAdminService.updateTransactionRemote(transaction).ignore();
    _refreshAll();
    _autoSyncToPhpMyAdmin();
  }

  Future<void> deleteTransaction(int id) async {
    final db = ref.read(databaseProvider);
    await db.deleteTransaction(id);
    PhpMyAdminService.deleteTransactionRemote(id).ignore();
    _refreshAll();
    _autoSyncToPhpMyAdmin();
  }

  Future<void> addDebt(DebtModel debt) async {
    try {
      final db = ref.read(databaseProvider);
      await db.insertDebt(debt);
      ref.invalidate(debtsProvider);
      ref.invalidate(financialSummaryProvider);
      _autoSyncToPhpMyAdmin();
    } catch (_) {}
  }

  Future<void> payDebt(int debtId, double amount, DateTime paymentDate, {String? note}) async {
    final db = ref.read(databaseProvider);
    await db.addDebtPayment(debtId, amount, paymentDate, note: note);
    _refreshAll();
    try {
      await PhpMyAdminService.payDebtRemote(debtId, amount, paymentDate, note: note);
    } catch (_) {}
    _autoSyncToPhpMyAdmin();
  }

  Future<void> deleteDebt(int id) async {
    try {
      final db = ref.read(databaseProvider);
      await db.deleteDebt(id);
      _refreshAll();
      _autoSyncToPhpMyAdmin();
    } catch (_) {}
  }

  Future<void> addSaving(SavingModel saving) async {
    final db = ref.read(databaseProvider);
    await db.insertSaving(saving);
    _refreshAll();
    _autoSyncToPhpMyAdmin();
  }

  Future<void> depositSaving(int savingId, double amount, DateTime depositDate, {String? note}) async {
    final db = ref.read(databaseProvider);
    await db.addSavingDeposit(savingId, amount, depositDate, note: note);
    _refreshAll();
    _autoSyncToPhpMyAdmin();
  }

  Future<void> addSavingDeposit(SavingDepositModel deposit) async {
    return depositSaving(deposit.savingId, deposit.amount, deposit.depositDate, note: deposit.note);
  }

  Future<void> deleteSaving(int id) async {
    try {
      final db = ref.read(databaseProvider);
      await db.deleteSaving(id);
      _refreshAll();
      _autoSyncToPhpMyAdmin();
    } catch (_) {}
  }

  Future<void> addCategory(CategoryModel category) async {
    try {
      final db = ref.read(databaseProvider);
      await db.insertCategory(category);
      PhpMyAdminService.pushCategoryRemote(category).ignore();
      ref.invalidate(categoriesProvider);
      _autoSyncToPhpMyAdmin();
    } catch (_) {}
  }

  Future<void> deleteCategory(int id, {String? name, String? type}) async {
    try {
      final db = ref.read(databaseProvider);
      await db.deleteCategory(id);
      PhpMyAdminService.deleteCategoryRemote(id, name: name, type: type).ignore();
      ref.invalidate(categoriesProvider);
      _autoSyncToPhpMyAdmin();
    } catch (_) {}
  }

  void _refreshAll() {
    ref.invalidate(transactionsProvider);
    ref.invalidate(financialSummaryProvider);
    ref.invalidate(debtsProvider);
    ref.invalidate(savingsProvider);
    ref.invalidate(creditsProvider);
    ref.invalidate(budgetsProvider);
    ref.invalidate(categoriesProvider);
  }

  Future<void> saveBudget(int categoryId, double limit) async {
    final db = ref.read(databaseProvider);
    await db.upsertBudget(categoryId, limit);
    ref.invalidate(budgetsProvider);
  }

  Future<void> deleteBudget(int categoryId) async {
    final db = ref.read(databaseProvider);
    await db.deleteBudget(categoryId);
    ref.invalidate(budgetsProvider);
  }

  Future<void> addCredit(CreditModel credit) async {
    final db = ref.read(databaseProvider);
    await db.insertCredit(credit);
    _refreshAll();
    _autoSyncToPhpMyAdmin();
  }

  Future<void> useCreditLimit({
    required int idKredit,
    required double jumlah,
    required String tanggal,
    String? keterangan,
  }) async {
    final db = ref.read(databaseProvider);
    await db.useCreditLimit(
      idKredit: idKredit,
      jumlah: jumlah,
      tanggal: tanggal,
      keterangan: keterangan,
    );
    _refreshAll();
    _autoSyncToPhpMyAdmin();
  }

  Future<void> payCreditBill({
    required int idKredit,
    required double jumlah,
    required String tanggal,
    String? keterangan,
    bool catatTransaksi = true,
  }) async {
    final db = ref.read(databaseProvider);
    await db.payCreditBill(
      idKredit: idKredit,
      jumlah: jumlah,
      tanggal: tanggal,
      keterangan: keterangan,
      catatTransaksi: catatTransaksi,
    );
    _refreshAll();
    _autoSyncToPhpMyAdmin();
  }

  Future<void> updateCreditLimit({
    required int idKredit,
    required String namaAkun,
    required String tipe,
    required double totalLimitBaru,
    required int jatuhTempoHari,
    String? keterangan,
  }) async {
    final db = ref.read(databaseProvider);
    await db.updateCreditLimit(
      idKredit: idKredit,
      namaAkun: namaAkun,
      tipe: tipe,
      totalLimitBaru: totalLimitBaru,
      jatuhTempoHari: jatuhTempoHari,
      keterangan: keterangan,
    );
    _refreshAll();
    _autoSyncToPhpMyAdmin();
  }

  Future<void> deleteCredit(int idKredit) async {
    final db = ref.read(databaseProvider);
    await db.deleteCredit(idKredit);
    _refreshAll();
    _autoSyncToPhpMyAdmin();
  }

  Future<void> resetAllData() async {
    try {
      final db = ref.read(databaseProvider);
      await db.resetAllTransactionsData();
      try {
        await PhpMyAdminService.resetRemoteData();
      } catch (_) {}
      _refreshAll();
    } catch (_) {}
  }
}

final financialControllerProvider = StateNotifierProvider<FinancialController, AsyncValue<void>>((ref) {
  return FinancialController(ref);
});

// Gemini API Key State Management (Real-Time Synchronized Across All Screens)
class GeminiApiKeyNotifier extends StateNotifier<String> {
  GeminiApiKeyNotifier() : super('') {
    loadKey();
  }

  Future<void> loadKey() async {
    final key = await GeminiService.getApiKey();
    state = key ?? '';
  }

  Future<void> setKey(String key) async {
    await GeminiService.saveApiKey(key);
    state = key.trim();
  }

  Future<void> removeKey() async {
    await GeminiService.removeApiKey();
    state = '';
  }
}

final geminiApiKeyProvider = StateNotifierProvider<GeminiApiKeyNotifier, String>((ref) {
  return GeminiApiKeyNotifier();
});
