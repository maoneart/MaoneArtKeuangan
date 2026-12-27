import 'dart:math';
import 'package:flutter/material.dart';
import '../widgets/ios_mesh_background.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/category_model.dart';
import '../models/transaction_model.dart';
import '../providers/financial_provider.dart';
import '../utils/currency_formatter.dart';
import '../widgets/month_picker_modal.dart';
import 'add_transaction_screen.dart';
import 'category_management_screen.dart';
import 'debts_screen.dart';
import 'savings_screen.dart';
import 'credits_screen.dart';
import 'budget_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  final Function(int) onNavigateTab;

  const HomeScreen({super.key, required this.onNavigateTab});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  bool _hideBalance = false;
  bool _isSyncing = false;
  final PageController _featurePageController = PageController();
  int _featurePage = 0;

  @override
  void dispose() {
    _featurePageController.dispose();
    super.dispose();
  }

  Future<void> _handleSync() async {
    if (_isSyncing) return;
    setState(() => _isSyncing = true);
    final res = await ref.read(financialControllerProvider.notifier).syncWithPhpMyAdmin();
    if (!mounted) return;
    setState(() => _isSyncing = false);

    final ok = res['status'] == 'success';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          res['message']?.toString() ?? (ok ? 'Sinkronisasi berhasil' : 'Gagal sinkronisasi'),
          style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 12),
        ),
        backgroundColor: ok ? const Color(0xFF059669) : const Color(0xFFE11D48),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 92),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final summaryAsync = ref.watch(financialSummaryProvider);
    final transactionsAsync = ref.watch(transactionsProvider);
    final categoriesAsync = ref.watch(categoriesProvider);
    final creditsAsync = ref.watch(creditsProvider);
    final currentMonth = ref.watch(selectedMonthProvider);

    final periodLabel = MonthPickerModal.formatPeriodLabel(currentMonth);

    final safePadding = MediaQuery.of(context).padding;
    final isLandscape = MediaQuery.of(context).orientation == Orientation.landscape;
    final bottomPadding = safePadding.bottom + (isLandscape ? 20 : 20);

    return Scaffold(
      backgroundColor: const Color(0xFFF3F6FC),
      body: IosMeshBackground(
        child: RefreshIndicator(
          color: const Color(0xFF0066FF),
          onRefresh: _handleSync,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(20, safePadding.top + (isLandscape ? 10 : 12), 20, bottomPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // ==================== 1. TOP HEADER BAR ====================
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F172A),
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.10),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      padding: const EdgeInsets.all(5),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(9),
                        child: Image.asset(
                          'assets/images/logo.png',
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => const Center(
                            child: Text(
                              'M',
                              style: TextStyle(
                                color: Color(0xFFFBBF24),
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'MaoneArt Keuangan',
                            style: GoogleFonts.inter(
                              color: const Color(0xFF0F172A),
                              fontWeight: FontWeight.w700,
                              fontSize: 17,
                              letterSpacing: -0.3,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Catatan Keuangan Cerdas',
                            style: GoogleFonts.inter(
                              color: const Color(0xFF1E293B),
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Sync Button
                    InkWell(
                      onTap: _handleSync,
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.92),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 1.5),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF0F172A).withValues(alpha: 0.05),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: _isSyncing
                            ? const Padding(
                                padding: EdgeInsets.all(10),
                                child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF0066FF)),
                              )
                            : const Icon(Icons.sync_rounded, color: Color(0xFF0066FF), size: 20),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Period Filter Row right above Total Balance Card
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Ringkasan Saldo',
                      style: GoogleFonts.inter(
                        color: const Color(0xFF0F172A),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    InkWell(
                      onTap: () {
                        MonthPickerModal.show(
                          context,
                          currentMonth: currentMonth,
                          onMonthSelected: (newMonth) {
                            ref.read(selectedMonthProvider.notifier).state = newMonth;
                          },
                        );
                      },
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.92),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.white, width: 1.5),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF0F172A).withValues(alpha: 0.045),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.calendar_month_rounded, color: Color(0xFF0066FF), size: 14),
                            const SizedBox(width: 6),
                            Text(
                              periodLabel,
                              style: GoogleFonts.inter(
                                color: const Color(0xFF0F172A),
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(width: 3),
                            const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF64748B), size: 16),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // ==================== 2. HERO BALANCE CARD (ASSET BG 3D WALLET) ====================
                Container(
                  width: double.infinity,
                  height: isLandscape ? 168 : 178,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFF0052D4),
                        Color(0xFF0072FF),
                        Color(0xFF38BDF8),
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF0066FF).withValues(alpha: 0.32),
                        blurRadius: 24,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: Image.asset(
                            'assets/images/wallet_card_bg.png',
                            fit: BoxFit.cover,
                            alignment: Alignment.centerRight,
                            errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                          ),
                        ),
                        // Subtle left scrim for crisp balance text contrast
                        Positioned.fill(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.centerLeft,
                                end: Alignment.centerRight,
                                colors: [
                                  const Color(0xFF0052D4).withValues(alpha: 0.55),
                                  const Color(0xFF0052D4).withValues(alpha: 0.10),
                                  Colors.transparent,
                                ],
                                stops: const [0.0, 0.52, 0.85],
                              ),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(20),
                          child: summaryAsync.when(
                            data: (summary) => Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      Icons.account_balance_wallet_outlined,
                                      color: Colors.white.withValues(alpha: 0.92),
                                      size: 16,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      'Total Balance  •  Saldo Kas',
                                      style: GoogleFonts.inter(
                                        color: Colors.white.withValues(alpha: 0.92),
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        _hideBalance ? 'Rp ••••••' : summary.formattedBalance,
                                        style: GoogleFonts.inter(
                                          color: Colors.white,
                                          fontSize: 32,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: -0.6,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    GestureDetector(
                                      onTap: () => setState(() => _hideBalance = !_hideBalance),
                                      child: Container(
                                        padding: const EdgeInsets.all(7),
                                        decoration: BoxDecoration(
                                          color: Colors.white.withValues(alpha: 0.18),
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: Colors.white.withValues(alpha: 0.30),
                                            width: 1,
                                          ),
                                        ),
                                        child: Icon(
                                          _hideBalance ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                                          color: Colors.white,
                                          size: 16,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                Row(
                                  children: [
                                    _buildSummaryPill(
                                      icon: Icons.arrow_downward_rounded,
                                      iconColor: const Color(0xFF4ADE80),
                                      text: _hideBalance ? '•••' : summary.formattedIncome,
                                    ),
                                    const SizedBox(width: 10),
                                    _buildSummaryPill(
                                      icon: Icons.arrow_upward_rounded,
                                      iconColor: const Color(0xFFFB7185),
                                      text: _hideBalance ? '•••' : summary.formattedExpense,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            loading: () => const Center(child: CircularProgressIndicator(color: Colors.white)),
                            error: (_, __) => const Center(child: Text('Gagal memuat saldo', style: TextStyle(color: Colors.white))),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),

                // ==================== 3. QUICK ACTIONS (4 SEPARATE WHITE CARDS) ====================
                Row(
                  children: [
                    Expanded(
                      child: _buildQuickActionCard(
                        label: 'Top Up',
                        icon: Icons.add_rounded,
                        gradient: const [Color(0xFF0066FF), Color(0xFF3B82F6)],
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const AddTransactionScreen(initialType: 'pemasukan')),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _buildQuickActionCard(
                        label: 'Bayar',
                        icon: Icons.send_rounded,
                        gradient: const [Color(0xFF7C3AED), Color(0xFF6366F1)],
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const AddTransactionScreen(initialType: 'pengeluaran')),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _buildQuickActionCard(
                        label: 'Hutang',
                        icon: Icons.receipt_long_rounded,
                        gradient: const [Color(0xFFF59E0B), Color(0xFFFB923C)],
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const DebtsScreen()),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _buildQuickActionCard(
                        label: 'Tabungan',
                        icon: Icons.savings_rounded,
                        gradient: const [Color(0xFFEC4899), Color(0xFFF43F5E)],
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const SavingsScreen()),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // ==================== 3B. PAYLATER & KARTU KREDIT CARD (Simple Compact Pill) ====================
                creditsAsync.when(
                  data: (credits) {
                    final totLimit = credits.fold<double>(0.0, (s, c) => s + c.totalLimit);
                    final totTerpakai = credits.fold<double>(0.0, (s, c) => s + c.limitTerpakai);
                    final totSisa = (totLimit - totTerpakai).clamp(0.0, double.infinity);

                    return InkWell(
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const CreditsScreen()),
                      ),
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.90),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.white, width: 1.5),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF0F172A).withValues(alpha: 0.045),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: const Color(0xFFEFF6FF),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(Icons.credit_card_rounded, color: Color(0xFF0066FF), size: 19),
                            ),
                            const SizedBox(width: 11),
                            Expanded(
                              child: Text(
                                'Paylater & Kartu Kredit',
                                style: GoogleFonts.inter(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF0F172A),
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (credits.isNotEmpty) ...[
                              Text(
                                _hideBalance ? 'Rp ••••••' : CurrencyFormatter.formatRupiah(totTerpakai),
                                style: GoogleFonts.inter(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: totTerpakai > 0 ? const Color(0xFFE11D48) : const Color(0xFF059669),
                                ),
                              ),
                              const SizedBox(width: 4),
                            ],
                            const Icon(Icons.chevron_right_rounded, color: Color(0xFF64748B), size: 20),
                          ],
                        ),
                      ),
                    );
                  },
                  loading: () => const SizedBox.shrink(),
                  error: (_, __) => const SizedBox.shrink(),
                ),
                const SizedBox(height: 10),

                // ==================== 3B. BANNER ANGGARAN BULANAN ====================
                Builder(
                  builder: (context) {
                    final budgets = ref.watch(budgetsProvider).valueOrNull ?? {};
                    final txs = ref.watch(transactionsProvider).valueOrNull ?? [];
                    int warnCount = 0;
                    int overCount = 0;
                    if (budgets.isNotEmpty) {
                      final spentByCat = <int, double>{};
                      for (final tx in txs) {
                        if (tx.isExpense) {
                          spentByCat[tx.categoryId] = (spentByCat[tx.categoryId] ?? 0.0) + tx.amount;
                        }
                      }
                      for (final e in budgets.entries) {
                        final ratio = (spentByCat[e.key] ?? 0.0) / e.value;
                        if (ratio >= 1.0) {
                          overCount++;
                        } else if (ratio >= 0.8) {
                          warnCount++;
                        }
                      }
                    }

                    final badgeText = budgets.isEmpty
                        ? 'Atur'
                        : (overCount > 0
                            ? '$overCount Lewat Batas'
                            : (warnCount > 0 ? '$warnCount Hampir Batas' : '${budgets.length} Aktif'));
                    final badgeColor = overCount > 0
                        ? const Color(0xFFE11D48)
                        : (warnCount > 0 ? const Color(0xFFD97706) : const Color(0xFF059669));

                    return InkWell(
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const BudgetScreen()),
                      ),
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.88),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.white, width: 1.2),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF0066FF).withValues(alpha: 0.05),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: const Color(0xFF059669).withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(11),
                              ),
                              child: const Icon(Icons.pie_chart_rounded, color: Color(0xFF059669), size: 19),
                            ),
                            const SizedBox(width: 11),
                            Expanded(
                              child: Text(
                                'Anggaran Bulanan',
                                style: GoogleFonts.inter(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF0F172A),
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                              decoration: BoxDecoration(
                                color: badgeColor.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(9),
                              ),
                              child: Text(
                                badgeText,
                                style: GoogleFonts.inter(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  color: badgeColor,
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(Icons.chevron_right_rounded, color: Color(0xFF64748B), size: 20),
                          ],
                        ),
                      ),
                    );
                  },
                ),

                // ==================== 3C. PENGINGAT JATUH TEMPO OTOMATIS ====================
                Builder(
                  builder: (context) {
                    final credits = ref.watch(creditsProvider).valueOrNull ?? [];
                    final debts = ref.watch(debtsProvider).valueOrNull ?? [];
                    final now = DateTime.now();
                    final today = DateTime(now.year, now.month, now.day);

                    int daysUntilDay(int dueDay) {
                      final safeDay = dueDay.clamp(1, 28);
                      var target = DateTime(now.year, now.month, safeDay);
                      if (target.isBefore(today)) {
                        target = DateTime(now.year, now.month + 1, safeDay);
                      }
                      return target.difference(today).inDays;
                    }

                    final reminders = <({String title, String sub, double amount, int daysLeft, bool isCredit})>[];
                    for (final c in credits) {
                      if (c.limitTerpakai > 0 && c.jatuhTempoHari > 0) {
                        final d = daysUntilDay(c.jatuhTempoHari);
                        if (d <= 7) {
                          reminders.add((
                            title: '${c.isKartuKredit ? "Kartu Kredit" : "Paylater"} ${c.namaAkun}',
                            sub: 'Jatuh tempo tgl ${c.jatuhTempoHari}',
                            amount: c.limitTerpakai,
                            daysLeft: d,
                            isCredit: true,
                          ));
                        }
                      }
                    }
                    for (final debt in debts) {
                      if (debt.isDebt && !debt.isSettled && debt.dueDay > 0) {
                        final d = daysUntilDay(debt.dueDay);
                        if (d <= 7) {
                          final amt = debt.monthlyInstallment > 0 ? debt.monthlyInstallment : debt.remainingAmount;
                          reminders.add((
                            title: debt.debtorName,
                            sub: 'Cicilan jatuh tempo tgl ${debt.dueDay}',
                            amount: amt,
                            daysLeft: d,
                            isCredit: false,
                          ));
                        }
                      }
                    }
                    reminders.sort((a, b) => a.daysLeft.compareTo(b.daysLeft));
                    if (reminders.isEmpty) return const SizedBox.shrink();

                    return Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFFBEB),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: const Color(0xFFFDE68A), width: 1.2),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFFF59E0B).withValues(alpha: 0.08),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.notifications_active_rounded, color: Color(0xFFD97706), size: 18),
                                const SizedBox(width: 7),
                                Text(
                                  'Pengingat Jatuh Tempo',
                                  style: GoogleFonts.inter(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color: const Color(0xFF92400E),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            ...reminders.take(3).map((r) {
                              final badge = r.daysLeft == 0
                                  ? 'Hari Ini!'
                                  : (r.daysLeft == 1 ? 'Besok' : 'H-${r.daysLeft}');
                              return InkWell(
                                onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => r.isCredit ? const CreditsScreen() : const DebtsScreen(),
                                  ),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 5),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              r.title,
                                              style: GoogleFonts.inter(
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.w700,
                                                color: const Color(0xFF0F172A),
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                            Text(
                                              r.sub,
                                              style: GoogleFonts.inter(fontSize: 11, color: const Color(0xFF78350F)),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Column(
                                        crossAxisAlignment: CrossAxisAlignment.end,
                                        children: [
                                          Text(
                                            _hideBalance ? 'Rp ••••••' : CurrencyFormatter.formatRupiah(r.amount),
                                            style: GoogleFonts.inter(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w800,
                                              color: const Color(0xFF0F172A),
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: r.daysLeft <= 1 ? const Color(0xFFE11D48) : const Color(0xFFD97706),
                                              borderRadius: BorderRadius.circular(6),
                                            ),
                                            child: Text(
                                              badge,
                                              style: GoogleFonts.inter(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w800,
                                                color: Colors.white,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 18),

                // ==================== 4. APP FEATURES GRID ====================
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'App Features',
                      style: GoogleFonts.inter(
                        color: const Color(0xFF101B3A),
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                    InkWell(
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const CategoryManagementScreen()),
                      ),
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Lihat Semua',
                              style: GoogleFonts.inter(
                                color: const Color(0xFF0066FF),
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(width: 2),
                            const Icon(Icons.chevron_right_rounded, color: Color(0xFF0066FF), size: 17),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                categoriesAsync.when(
                  data: (cats) {
                    // Urutkan kategori pengeluaran utama (id 5..12) di halaman 1, lalu sisanya di slide berikutnya
                    final expenseMain = cats.where((c) => c.type == 'pengeluaran').toList()
                      ..sort((a, b) => (a.id ?? 999).compareTo(b.id ?? 999));
                    final incomeCats = cats.where((c) => c.type == 'pemasukan').toList()
                      ..sort((a, b) => (a.id ?? 999).compareTo(b.id ?? 999));
                    final ordered = [...expenseMain, ...incomeCats];

                    final pastelBg = [
                      const Color(0xFFFEE2E2),
                      const Color(0xFFFEF3C7),
                      const Color(0xFFE0F2FE),
                      const Color(0xFFFEF9C3),
                      const Color(0xFFEDE9FE),
                      const Color(0xFFD1FAE5),
                      const Color(0xFFDBEAFE),
                      const Color(0xFFE2E8F0),
                    ];
                    final iconColors = [
                      const Color(0xFFEF4444),
                      const Color(0xFFF59E0B),
                      const Color(0xFF0284C7),
                      const Color(0xFFEAB308),
                      const Color(0xFF7C3AED),
                      const Color(0xFF10B981),
                      const Color(0xFF2563EB),
                      const Color(0xFF475569),
                    ];

                    final perPage = isLandscape ? 8 : 8;
                    final pages = <List<CategoryModel>>[];
                    for (var i = 0; i < ordered.length; i += perPage) {
                      pages.add(ordered.sublist(i, min(i + perPage, ordered.length)));
                    }
                    if (pages.isEmpty) return const SizedBox.shrink();

                    final safePage = _featurePage.clamp(0, pages.length - 1);
                    final screenWidth = MediaQuery.of(context).size.width - 40;
                    final cols = isLandscape ? 8 : 4;
                    final tileWidth = (screenWidth - (10 * (cols - 1))) / cols;
                    final aspect = isLandscape ? 0.95 : 0.88;
                    final tileHeight = tileWidth / aspect;
                    final rowsCount = isLandscape ? 1 : (pages[safePage].length > 4 ? 2 : 1);
                    final pageHeight = (tileHeight * rowsCount) + (rowsCount == 2 ? 10 : 0) + 6;

                    return Column(
                      children: [
                        SizedBox(
                          height: pageHeight,
                          child: PageView.builder(
                            controller: _featurePageController,
                            itemCount: pages.length,
                            onPageChanged: (idx) => setState(() => _featurePage = idx),
                            itemBuilder: (ctx, pageIdx) {
                              final pageCats = pages[pageIdx];
                              return GridView.builder(
                                padding: EdgeInsets.zero,
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: pageCats.length,
                                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: cols,
                                  crossAxisSpacing: 10,
                                  mainAxisSpacing: 10,
                                  childAspectRatio: aspect,
                                ),
                                itemBuilder: (ctx, i) {
                                  final cat = pageCats[i];
                                  final globalIdx = pageIdx * perPage + i;
                                  final pastel = pastelBg[globalIdx % pastelBg.length];
                                  final icColor = iconColors[globalIdx % iconColors.length];

                                  return InkWell(
                                    onTap: () => Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => AddTransactionScreen(
                                          preSelectedCategory: cat,
                                          initialType: cat.type,
                                        ),
                                      ),
                                    ),
                                    borderRadius: BorderRadius.circular(18),
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: Colors.white.withValues(alpha: 0.92),
                                        borderRadius: BorderRadius.circular(18),
                                        border: Border.all(color: Colors.white, width: 1.5),
                                        boxShadow: [
                                          BoxShadow(
                                            color: const Color(0xFF0F172A).withValues(alpha: 0.045),
                                            blurRadius: 14,
                                            offset: const Offset(0, 5),
                                          ),
                                        ],
                                      ),
                                      padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 8),
                                      child: Column(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Container(
                                            width: 40,
                                            height: 40,
                                            decoration: BoxDecoration(
                                              color: pastel,
                                              borderRadius: BorderRadius.circular(13),
                                            ),
                                            child: Icon(cat.iconData, color: icColor, size: 20),
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            cat.name,
                                            textAlign: TextAlign.center,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: GoogleFonts.inter(
                                              color: const Color(0xFF1E293B),
                                              fontSize: 9.8,
                                              fontWeight: FontWeight.w600,
                                              letterSpacing: -0.2,
                                              height: 1.15,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              );
                            },
                          ),
                        ),
                        if (pages.length > 1) ...[
                          const SizedBox(height: 10),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: List.generate(pages.length, (i) {
                              final active = i == safePage;
                              return AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                margin: const EdgeInsets.symmetric(horizontal: 3),
                                width: active ? 20 : 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  color: active ? const Color(0xFF007AFF) : const Color(0xFFCBD5E1),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              );
                            }),
                          ),
                        ],
                      ],
                    );
                  },
                  loading: () => const SizedBox(height: 90, child: Center(child: CircularProgressIndicator())),
                  error: (_, __) => const SizedBox.shrink(),
                ),
                const SizedBox(height: 18),

                // ==================== 5. TRANSAKSI TERAKHIR ====================
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Transaksi Terakhir',
                      style: GoogleFonts.inter(
                        color: const Color(0xFF101B3A),
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                    InkWell(
                      onTap: () => widget.onNavigateTab(1),
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Lihat Semua',
                              style: GoogleFonts.inter(
                                color: const Color(0xFF0066FF),
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(width: 2),
                            const Icon(Icons.chevron_right_rounded, color: Color(0xFF0066FF), size: 17),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                transactionsAsync.when(
                  data: (txs) {
                    if (txs.isEmpty) {
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.92),
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: Colors.white, width: 1.2),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF0F172A).withValues(alpha: 0.05),
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        alignment: Alignment.center,
                        child: Column(
                          children: [
                            Container(
                              width: 52,
                              height: 52,
                              decoration: BoxDecoration(
                                color: const Color(0xFFE0EDFF),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: const Icon(Icons.receipt_long_rounded, color: Color(0xFF64748B), size: 26),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Belum ada transaksi',
                              style: GoogleFonts.inter(
                                color: const Color(0xFF101B3A),
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Transaksi yang kamu lakukan akan muncul di sini.',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.inter(
                                color: const Color(0xFF1E293B),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    final recent = txs.take(6).toList();
                    return ListView.separated(
                      padding: EdgeInsets.zero,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: recent.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (ctx, i) => _buildTransactionItem(context, recent[i]),
                    );
                  },
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (_, __) => const Center(child: Text('Gagal memuat transaksi')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryPill({
    required IconData icon,
    required Color iconColor,
    required String text,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.20), width: 0.8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: iconColor, size: 13),
          const SizedBox(width: 4),
          Text(
            text,
            style: GoogleFonts.inter(
              color: Colors.white,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionCard({
    required String label,
    required IconData icon,
    required List<Color> gradient,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.94),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white, width: 1.2),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0F172A).withValues(alpha: 0.05),
              blurRadius: 14,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: gradient,
                ),
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: gradient.last.withValues(alpha: 0.30),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Icon(icon, color: Colors.white, size: 22),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(
                color: const Color(0xFF101B3A),
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTransactionItem(BuildContext context, TransactionModel tx) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.045),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: (tx.category?.color ?? const Color(0xFF0066FF)).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              tx.category?.iconData ?? Icons.receipt_rounded,
              color: tx.category?.color ?? const Color(0xFF0066FF),
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tx.note != null && tx.note!.isNotEmpty
                      ? tx.note!
                      : (tx.category?.name ?? (tx.isIncome ? 'Pemasukan' : 'Pengeluaran')),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    color: const Color(0xFF101B3A),
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${tx.formattedShortDate} • ${tx.category?.name ?? "Umum"}',
                  style: GoogleFonts.inter(
                    color: const Color(0xFF64748B),
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${tx.isIncome ? '+' : '-'} ${tx.formattedAmount}',
            style: GoogleFonts.inter(
              color: tx.isIncome ? const Color(0xFF10B981) : const Color(0xFFE11D48),
              fontWeight: FontWeight.w800,
              fontSize: 13.5,
            ),
          ),
        ],
      ),
    );
  }
}
