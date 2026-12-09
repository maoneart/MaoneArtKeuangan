import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/transaction_model.dart';
import '../providers/financial_provider.dart';
import '../utils/currency_formatter.dart';
import '../widgets/month_picker_modal.dart';
import '../widgets/wallet_hero_illustration.dart';
import 'add_transaction_screen.dart';
import 'category_management_screen.dart';
import 'debts_screen.dart';
import 'savings_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  final Function(int) onNavigateTab;

  const HomeScreen({super.key, required this.onNavigateTab});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  bool _hideBalance = false;
  bool _isSyncing = false;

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
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600, fontSize: 12),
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
    final currentMonth = ref.watch(selectedMonthProvider);

    String periodLabel = 'Semua Periode';
    if (currentMonth != 'all' && currentMonth.contains('-')) {
      final parts = currentMonth.split('-');
      final monthDate = DateTime(int.parse(parts[0]), int.parse(parts[1]));
      periodLabel = AppDateFormatter.formatMonthYear(monthDate);
    }

    final safePadding = MediaQuery.of(context).padding;
    final isLandscape = MediaQuery.of(context).orientation == Orientation.landscape;
    final bottomPadding = safePadding.bottom + (isLandscape ? 24 : 104);

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FF),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFEEF4FF),
              Color(0xFFF4F7FF),
              Color(0xFFFFFFFF),
            ],
            stops: [0.0, 0.45, 1.0],
          ),
        ),
        child: RefreshIndicator(
          color: const Color(0xFF0066FF),
          onRefresh: _handleSync,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(16, safePadding.top + (isLandscape ? 10 : 14), 16, bottomPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // ==================== 1. TOP HEADER BAR ====================
                Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F172A),
                        borderRadius: BorderRadius.circular(13),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF0066FF).withValues(alpha: 0.14),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      padding: const EdgeInsets.all(5),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.asset(
                          'assets/images/logo.png',
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => const Icon(Icons.account_balance_wallet_rounded, color: Colors.white, size: 22),
                        ),
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'MaoneArt Keuangan',
                            style: GoogleFonts.plusJakartaSans(
                              color: const Color(0xFF101B3A),
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                              letterSpacing: -0.3,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            'Catatan Keuangan Cerdas',
                            style: GoogleFonts.plusJakartaSans(
                              color: const Color(0xFF64748B),
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Period Switcher Pill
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
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.9),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFE0EDFF), width: 1),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF0F172A).withValues(alpha: 0.05),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.calendar_month_rounded, color: Color(0xFF0066FF), size: 14),
                            const SizedBox(width: 5),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 105),
                              child: Text(
                                periodLabel,
                                style: GoogleFonts.plusJakartaSans(
                                  color: const Color(0xFF101B3A),
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 2),
                            const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF64748B), size: 15),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Sync Button
                    InkWell(
                      onTap: _handleSync,
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.9),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFE0EDFF), width: 1),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF0F172A).withValues(alpha: 0.05),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: _isSyncing
                            ? const Padding(
                                padding: EdgeInsets.all(10),
                                child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF0066FF)),
                              )
                            : const Icon(Icons.sync_rounded, color: Color(0xFF0066FF), size: 19),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // ==================== 2. HERO BALANCE CARD (iOS 3D WALLET) ====================
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(28),
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFF3B82F6),
                        Color(0xFF006CFF),
                        Color(0xFF0052E0),
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF0066FF).withValues(alpha: 0.30),
                        blurRadius: 24,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(28),
                    child: Stack(
                      children: [
                        // Soft cyan radial highlight
                        Positioned(
                          right: -30,
                          top: -40,
                          child: Container(
                            width: 180,
                            height: 180,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [
                                  const Color(0xFF00C6FF).withValues(alpha: 0.40),
                                  const Color(0xFF00C6FF).withValues(alpha: 0.0),
                                ],
                              ),
                            ),
                          ),
                        ),
                        // Bottom soft wave glow
                        Positioned(
                          left: -40,
                          bottom: -60,
                          child: Container(
                            width: 220,
                            height: 140,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [
                                  Colors.white.withValues(alpha: 0.14),
                                  Colors.white.withValues(alpha: 0.0),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Padding(
                          padding: EdgeInsets.fromLTRB(18, isLandscape ? 16 : 18, 14, isLandscape ? 16 : 18),
                          child: summaryAsync.when(
                            data: (summary) => Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.all(4),
                                            decoration: BoxDecoration(
                                              color: Colors.white.withValues(alpha: 0.2),
                                              borderRadius: BorderRadius.circular(7),
                                            ),
                                            child: const Icon(Icons.account_balance_wallet_outlined, color: Colors.white, size: 13),
                                          ),
                                          const SizedBox(width: 7),
                                          Flexible(
                                            child: Text(
                                              'Total Balance • Saldo Kas',
                                              style: GoogleFonts.plusJakartaSans(
                                                color: Colors.white.withValues(alpha: 0.88),
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w600,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 10),
                                      Row(
                                        crossAxisAlignment: CrossAxisAlignment.center,
                                        children: [
                                          Flexible(
                                            child: Text(
                                              _hideBalance ? 'Rp ••••••••' : summary.formattedBalance,
                                              style: GoogleFonts.plusJakartaSans(
                                                color: Colors.white,
                                                fontSize: isLandscape ? 26 : 29,
                                                fontWeight: FontWeight.w900,
                                                letterSpacing: -0.6,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          InkWell(
                                            onTap: () => setState(() => _hideBalance = !_hideBalance),
                                            borderRadius: BorderRadius.circular(20),
                                            child: Container(
                                              padding: const EdgeInsets.all(6),
                                              decoration: BoxDecoration(
                                                color: Colors.white.withValues(alpha: 0.18),
                                                shape: BoxShape.circle,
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
                                      const SizedBox(height: 14),
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 6,
                                        children: [
                                          _buildSummaryPill(
                                            icon: Icons.arrow_downward_rounded,
                                            iconColor: const Color(0xFF6EE7B7),
                                            text: _hideBalance ? 'Rp ••••' : summary.formattedIncome,
                                          ),
                                          _buildSummaryPill(
                                            icon: Icons.arrow_upward_rounded,
                                            iconColor: const Color(0xFFFCA5A5),
                                            text: _hideBalance ? 'Rp ••••' : summary.formattedExpense,
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                WalletHeroIllustration(size: isLandscape ? 96 : 102),
                              ],
                            ),
                            loading: () => const SizedBox(
                              height: 116,
                              child: Center(child: CircularProgressIndicator(color: Colors.white)),
                            ),
                            error: (_, __) => const SizedBox(
                              height: 100,
                              child: Center(child: Text('Gagal memuat saldo', style: TextStyle(color: Colors.white))),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // ==================== 3. QUICK ACTIONS (4 SEPARATE WHITE CARDS) ====================
                Row(
                  children: [
                    Expanded(
                      child: _buildQuickActionCard(
                        label: 'Top Up',
                        icon: Icons.add_rounded,
                        gradient: const [Color(0xFF60A5FA), Color(0xFF0066FF)],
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
                        gradient: const [Color(0xFFA78BFA), Color(0xFF7C3AED)],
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
                        gradient: const [Color(0xFFFBBF24), Color(0xFFF59E0B)],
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
                        gradient: const [Color(0xFFF472B6), Color(0xFFEC4899)],
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const SavingsScreen()),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),

                // ==================== 4. APP FEATURES GRID ====================
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'App Features',
                      style: GoogleFonts.plusJakartaSans(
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
                              style: GoogleFonts.plusJakartaSans(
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
                    final expenseCats = cats.where((c) => c.type == 'pengeluaran').toList()
                      ..sort((a, b) => (a.id ?? 999).compareTo(b.id ?? 999));
                    final featured = (expenseCats.length >= 4 ? expenseCats : cats).take(8).toList();
                    final pastelBg = [
                      const Color(0xFFFEE2E2), // pink/rose soft
                      const Color(0xFFFEF3C7), // amber soft
                      const Color(0xFFDBEAFE), // blue soft
                      const Color(0xFFFEF9C3), // yellow soft
                      const Color(0xFFEDE9FE), // violet soft
                      const Color(0xFFD1FAE5), // mint/emerald soft
                      const Color(0xFFE0E7FF), // indigo soft
                      const Color(0xFFF1F5F9), // slate soft
                    ];

                    return GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: featured.length,
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: isLandscape ? 8 : 4,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        childAspectRatio: isLandscape ? 0.95 : 0.80,
                      ),
                      itemBuilder: (ctx, i) {
                        final cat = featured[i];
                        final pastel = pastelBg[i % pastelBg.length];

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
                              border: Border.all(color: Colors.white, width: 1.2),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF0F172A).withValues(alpha: 0.05),
                                  blurRadius: 14,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [
                                        pastel,
                                        pastel.withValues(alpha: 0.65),
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Icon(cat.iconData, color: cat.color, size: 22),
                                ),
                                const SizedBox(height: 7),
                                Text(
                                  cat.name,
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.plusJakartaSans(
                                    color: const Color(0xFF101B3A),
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600,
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
                  loading: () => const SizedBox(height: 90, child: Center(child: CircularProgressIndicator())),
                  error: (_, __) => const SizedBox.shrink(),
                ),
                const SizedBox(height: 24),

                // ==================== 5. TRANSAKSI TERAKHIR ====================
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Transaksi Terakhir',
                      style: GoogleFonts.plusJakartaSans(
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
                              style: GoogleFonts.plusJakartaSans(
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
                              style: GoogleFonts.plusJakartaSans(
                                color: const Color(0xFF101B3A),
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Transaksi yang kamu lakukan akan muncul di sini.',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.plusJakartaSans(
                                color: const Color(0xFF64748B),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    final recent = txs.take(6).toList();
                    return ListView.separated(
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
            style: GoogleFonts.plusJakartaSans(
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
              style: GoogleFonts.plusJakartaSans(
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
                  style: GoogleFonts.plusJakartaSans(
                    color: const Color(0xFF101B3A),
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${tx.formattedShortDate} • ${tx.category?.name ?? "Umum"}',
                  style: GoogleFonts.plusJakartaSans(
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
            style: GoogleFonts.plusJakartaSans(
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
