import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/debt_model.dart';
import '../providers/financial_provider.dart';
import '../utils/app_theme.dart';
import '../utils/currency_formatter.dart';
import '../widgets/debt_modals.dart';
import '../widgets/maoneart_modal.dart';

class DebtsScreen extends ConsumerStatefulWidget {
  const DebtsScreen({super.key});

  @override
  ConsumerState<DebtsScreen> createState() => _DebtsScreenState();
}

class _DebtsScreenState extends ConsumerState<DebtsScreen> {
  String _selectedType = 'hutang'; // 'hutang' atau 'piutang'
  String _statusFilter = 'belum_lunas'; // 'belum_lunas', 'lunas', 'all'
  bool _showSearch = false;
  bool _sortByRemainingDesc = false;
  final TextEditingController _searchController = TextEditingController();
  final Map<int, String> _photoPaths = {};

  @override
  void initState() {
    super.initState();
    _loadSavedPhotos();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadSavedPhotos() async {
    final prefs = await SharedPreferences.getInstance();
    final keys = prefs.getKeys().where((k) => k.startsWith('debt_photo_'));
    final loaded = <int, String>{};
    for (final k in keys) {
      final id = int.tryParse(k.replaceFirst('debt_photo_', ''));
      final path = prefs.getString(k);
      if (id != null && path != null && path.isNotEmpty && File(path).existsSync()) {
        loaded[id] = path;
      }
    }
    if (mounted && loaded.isNotEmpty) {
      setState(() => _photoPaths.addAll(loaded));
    }
  }

  Future<void> _pickDebtPhoto(DebtModel item) async {
    if (item.id == null) return;
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(source: ImageSource.gallery, imageQuality: 85, maxWidth: 800);
      if (picked == null) return;

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('debt_photo_${item.id}', picked.path);
      if (mounted) {
        setState(() => _photoPaths[item.id!] = picked.path);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Foto untuk "${item.debtorName}" berhasil diperbarui!'),
            backgroundColor: const Color(0xFF007AFF),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memilih foto: $e'), backgroundColor: const Color(0xFFFF3B30)),
        );
      }
    }
  }

  IconData _getCategoryIcon(String category) {
    final c = category.toLowerCase();
    if (c.contains('kredit')) return Icons.credit_card_rounded;
    if (c.contains('bank')) return Icons.account_balance_rounded;
    if (c.contains('kendaraan') || c.contains('motor') || c.contains('mobil')) return Icons.two_wheeler_rounded;
    if (c.contains('elektronik') || c.contains('hp') || c.contains('online')) return Icons.smartphone_rounded;
    if (c.contains('teman') || c.contains('perorangan')) return Icons.person_rounded;
    return Icons.inventory_2_rounded;
  }

  void _showPaymentHistoryModal(BuildContext context, DebtModel debt) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: AppTheme.cardBg,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          top: false,
          bottom: true,
          child: Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 20,
              bottom: MediaQuery.of(context).padding.bottom + 24,
            ),
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(color: AppTheme.borderLight, borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Riwayat Cicilan & Pembayaran',
                        style: GoogleFonts.inter(color: AppTheme.textDark, fontWeight: FontWeight.w700, fontSize: 16),
                      ),
                      Text(
                        '${debt.payments.length} Kali',
                        style: GoogleFonts.inter(color: const Color(0xFF007AFF), fontWeight: FontWeight.w700, fontSize: 13),
                      ),
                    ],
                  ),
                  Text(
                    '${debt.debtorName} • Total: ${debt.formattedTotal}',
                    style: GoogleFonts.inter(color: AppTheme.textMuted, fontSize: 12),
                  ),
                  const SizedBox(height: 16),
                  if (debt.payments.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(24),
                      alignment: Alignment.center,
                      child: Text(
                        'Belum ada riwayat pembayaran/cicilan.',
                        style: GoogleFonts.inter(color: AppTheme.textMuted, fontSize: 13),
                      ),
                    )
                  else
                    ...debt.payments.map((p) => Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppTheme.borderLight),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      p.formattedDate,
                                      style: GoogleFonts.inter(color: AppTheme.textDark, fontWeight: FontWeight.w700, fontSize: 13),
                                    ),
                                    if (p.note != null && p.note!.isNotEmpty)
                                      Text(
                                        p.note!,
                                        style: GoogleFonts.inter(color: AppTheme.textMuted, fontSize: 11),
                                      ),
                                  ],
                                ),
                              ),
                              Text(
                                p.formattedAmount,
                                style: GoogleFonts.inter(color: const Color(0xFF34C759), fontWeight: FontWeight.w800, fontSize: 14),
                              ),
                            ],
                          ),
                        )),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => Navigator.pop(ctx),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF007AFF),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: Text('Tutup', style: GoogleFonts.inter(fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDeleteDebt(BuildContext context, DebtModel item) async {
    final isDebt = item.isDebt;
    final confirm = await MaoneArtModal.showConfirmModal(
      context: context,
      title: 'Hapus Catatan?',
      message: 'Yakin ingin menghapus catatan ${isDebt ? 'hutang' : 'piutang'} "${item.debtorName}"?',
      confirmText: 'Hapus',
      cancelText: 'Batal',
      accentColor: const Color(0xFFFF3B30),
      icon: Icons.delete_outline_rounded,
    );
    if (confirm == true && item.id != null) {
      await ref.read(financialControllerProvider.notifier).deleteDebt(item.id!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final debtsAsync = ref.watch(debtsProvider);
    final summaryAsync = ref.watch(financialSummaryProvider);

    final safePadding = MediaQuery.of(context).padding;
    final isLandscape = MediaQuery.of(context).orientation == Orientation.landscape;
    final bottomPadding = safePadding.bottom + (isLandscape ? 20 : 28);

    final isDebtTab = _selectedType == 'hutang';

    return Scaffold(
      backgroundColor: const Color(0xFFEEF4FC),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFEEF4FC),
              Color(0xFFF6F8FD),
              Color(0xFFEBF1FA),
            ],
          ),
        ),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(16, safePadding.top + (isLandscape ? 8 : 12), 16, bottomPadding),
          physics: const BouncingScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ==================== 1. CUSTOM iOS GLASS HEADER ====================
              Row(
                children: [
                  InkWell(
                    onTap: () => Navigator.of(context).pop(),
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.92),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 1.5),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF0F172A).withValues(alpha: 0.05),
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: const Icon(Icons.arrow_back_rounded, color: Color(0xFF0F172A), size: 20),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Debt & Credit Manager',
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.w800,
                            fontSize: 17.5,
                            color: const Color(0xFF0F172A),
                            letterSpacing: -0.3,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          'Catat kartu kredit, bank, pinjaman & pelunasan',
                          style: GoogleFonts.inter(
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
                  InkWell(
                    onTap: () => setState(() => _sortByRemainingDesc = !_sortByRemainingDesc),
                    borderRadius: BorderRadius.circular(13),
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(color: Colors.white, width: 1.5),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF0F172A).withValues(alpha: 0.05),
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: const Icon(Icons.tune_rounded, color: Color(0xFF007AFF), size: 20),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // ==================== 2. SEGMENTED TAB SWITCHER ====================
              Container(
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: Colors.white, width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF0F172A).withValues(alpha: 0.045),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                padding: const EdgeInsets.all(4),
                child: Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _selectedType = 'hutang'),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            gradient: isDebtTab
                                ? const LinearGradient(colors: [Color(0xFFFF3B30), Color(0xFFD9261C)])
                                : null,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: isDebtTab
                                ? [
                                    BoxShadow(
                                      color: const Color(0xFFFF3B30).withValues(alpha: 0.28),
                                      blurRadius: 10,
                                      offset: const Offset(0, 3),
                                    ),
                                  ]
                                : null,
                          ),
                          alignment: Alignment.center,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.layers_rounded, size: 16, color: isDebtTab ? Colors.white : const Color(0xFF475569)),
                              const SizedBox(width: 6),
                              Text(
                                'Hutang Saya',
                                style: GoogleFonts.inter(
                                  color: isDebtTab ? Colors.white : const Color(0xFF475569),
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _selectedType = 'piutang'),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            gradient: !isDebtTab
                                ? const LinearGradient(colors: [Color(0xFF34C759), Color(0xFF24A847)])
                                : null,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: !isDebtTab
                                ? [
                                    BoxShadow(
                                      color: const Color(0xFF34C759).withValues(alpha: 0.28),
                                      blurRadius: 10,
                                      offset: const Offset(0, 3),
                                    ),
                                  ]
                                : null,
                          ),
                          alignment: Alignment.center,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.volunteer_activism_rounded, size: 16, color: !isDebtTab ? Colors.white : const Color(0xFF475569)),
                              const SizedBox(width: 6),
                              Text(
                                'Piutang (Di Orang)',
                                style: GoogleFonts.inter(
                                  color: !isDebtTab ? Colors.white : const Color(0xFF475569),
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // ==================== 3. DUAL SUMMARY CARDS ====================
              summaryAsync.when(
                data: (summary) {
                  final allDebts = debtsAsync.valueOrNull ?? [];
                  final activeHutangCount = allDebts.where((d) => d.type == 'hutang' && !d.isSettled).length;
                  final activePiutangCount = allDebts.where((d) => d.type == 'piutang' && !d.isSettled).length;

                  return IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: _buildDualSummaryCard(
                            title: 'TOTAL HUTANG SAYA',
                            amount: summary.formattedDebt,
                            subtitle: activeHutangCount > 0 ? '$activeHutangCount Hutang Aktif' : 'Tidak ada hutang',
                            icon: Icons.account_balance_wallet_outlined,
                            accentColor: const Color(0xFFFF3B30),
                            bgTint: const Color(0xFFFFF1F0),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _buildDualSummaryCard(
                            title: 'TOTAL PIUTANG SAYA',
                            amount: summary.formattedReceivable,
                            subtitle: activePiutangCount > 0 ? '$activePiutangCount Piutang Aktif' : 'Tidak ada piutang',
                            icon: Icons.layers_outlined,
                            accentColor: const Color(0xFF34C759),
                            bgTint: const Color(0xFFECFDF3),
                          ),
                        ),
                      ],
                    ),
                  );
                },
                loading: () => const SizedBox.shrink(),
                error: (_, __) => const SizedBox.shrink(),
              ),
              const SizedBox(height: 14),

              // ==================== 4. FILTER PILLS + SEARCH & SORT ====================
              debtsAsync.when(
                data: (allDebts) {
                  final byType = allDebts.where((d) => d.type == _selectedType).toList();
                  final countUnpaid = byType.where((d) => !d.isSettled).length;
                  final countPaid = byType.where((d) => d.isSettled).length;
                  final countAll = byType.length;

                  var filtered = byType;
                  if (_statusFilter == 'belum_lunas') {
                    filtered = filtered.where((d) => !d.isSettled).toList();
                  } else if (_statusFilter == 'lunas') {
                    filtered = filtered.where((d) => d.isSettled).toList();
                  }

                  final q = _searchController.text.trim().toLowerCase();
                  if (q.isNotEmpty) {
                    filtered = filtered
                        .where((d) =>
                            d.debtorName.toLowerCase().contains(q) ||
                            d.categoryDebt.toLowerCase().contains(q))
                        .toList();
                  }

                  if (_sortByRemainingDesc) {
                    filtered.sort((a, b) => b.remainingAmount.compareTo(a.remainingAmount));
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: [
                                  _buildStatusPill('Belum Lunas ($countUnpaid)', 'belum_lunas'),
                                  const SizedBox(width: 6),
                                  _buildStatusPill('Lunas ($countPaid)', 'lunas'),
                                  const SizedBox(width: 6),
                                  _buildStatusPill('Semua ($countAll)', 'all'),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          _buildSmallCircleIcon(
                            icon: Icons.search_rounded,
                            active: _showSearch,
                            onTap: () => setState(() => _showSearch = !_showSearch),
                          ),
                          const SizedBox(width: 6),
                          _buildSmallCircleIcon(
                            icon: Icons.swap_vert_rounded,
                            active: _sortByRemainingDesc,
                            onTap: () => setState(() => _sortByRemainingDesc = !_sortByRemainingDesc),
                          ),
                        ],
                      ),

                      if (_showSearch) ...[
                        const SizedBox(height: 10),
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.94),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.white, width: 1.5),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: TextField(
                            controller: _searchController,
                            onChanged: (_) => setState(() {}),
                            style: GoogleFonts.inter(fontSize: 13, color: const Color(0xFF0F172A)),
                            decoration: const InputDecoration(
                              hintText: 'Cari nama cicilan atau kategori...',
                              hintStyle: TextStyle(color: Color(0xFF64748B), fontSize: 12.5),
                              border: InputBorder.none,
                              icon: Icon(Icons.search_rounded, size: 18, color: Color(0xFF64748B)),
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),

                      // ==================== 5. SECTION HEADER ====================
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.list_alt_rounded, color: Color(0xFF007AFF), size: 18),
                              const SizedBox(width: 7),
                              Text(
                                'Daftar ${isDebtTab ? 'Hutang' : 'Piutang'}',
                                style: GoogleFonts.inter(
                                  color: const Color(0xFF0F172A),
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                          InkWell(
                            onTap: () => AddDebtModal.show(context, type: _selectedType),
                            borderRadius: BorderRadius.circular(16),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.92),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: Colors.white, width: 1.5),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFF0F172A).withValues(alpha: 0.04),
                                    blurRadius: 10,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.add_rounded, size: 15, color: Color(0xFF007AFF)),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Catat ${isDebtTab ? 'Hutang' : 'Piutang'}',
                                    style: GoogleFonts.inter(
                                      color: const Color(0xFF007AFF),
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // ==================== 6. DEBT CARDS LIST ====================
                      if (filtered.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(32),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.92),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: Colors.white, width: 1.5),
                          ),
                          alignment: Alignment.center,
                          child: Column(
                            children: [
                              const Icon(Icons.receipt_long_outlined, color: Color(0xFF94A3B8), size: 44),
                              const SizedBox(height: 10),
                              Text(
                                'Tidak ada catatan ${isDebtTab ? 'hutang' : 'piutang'}.',
                                style: GoogleFonts.inter(color: const Color(0xFF64748B), fontSize: 13),
                              ),
                            ],
                          ),
                        )
                      else
                        ListView.separated(
                          padding: EdgeInsets.zero,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: filtered.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 12),
                          itemBuilder: (ctx, i) => _buildDebtCardItem(context, ref, filtered[i]),
                        ),
                      const SizedBox(height: 18),

                      // ==================== 7. BOTTOM CTA BUTTON ====================
                      Container(
                        height: 50,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                            colors: isDebtTab
                                ? const [Color(0xFFFF3B30), Color(0xFFD9261C)]
                                : const [Color(0xFF34C759), Color(0xFF24A847)],
                          ),
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: [
                            BoxShadow(
                              color: (isDebtTab ? const Color(0xFFFF3B30) : const Color(0xFF34C759)).withValues(alpha: 0.28),
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: ElevatedButton.icon(
                          onPressed: () => AddDebtModal.show(context, type: _selectedType),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            shadowColor: Colors.transparent,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                          ),
                          icon: const Icon(Icons.add_rounded, size: 20),
                          label: Text(
                            'Catat ${isDebtTab ? 'Hutang' : 'Piutang'}',
                            style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 14.5),
                          ),
                        ),
                      ),
                    ],
                  );
                },
                loading: () => const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator())),
                error: (_, __) => const Center(child: Text('Gagal memuat data')),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDualSummaryCard({
    required String title,
    required String amount,
    required String subtitle,
    required IconData icon,
    required Color accentColor,
    required Color bgTint,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.94),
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
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: bgTint,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: accentColor, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  title,
                  style: GoogleFonts.inter(color: const Color(0xFF64748B), fontSize: 9.5, fontWeight: FontWeight.w700),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    amount,
                    style: GoogleFonts.inter(color: accentColor, fontWeight: FontWeight.w800, fontSize: 16),
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  subtitle,
                  style: GoogleFonts.inter(color: const Color(0xFF64748B), fontSize: 10),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSmallCircleIcon({required IconData icon, required bool active, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: active ? const Color(0xFF007AFF) : Colors.white.withValues(alpha: 0.92),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0F172A).withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Icon(icon, size: 17, color: active ? Colors.white : const Color(0xFF007AFF)),
      ),
    );
  }

  Widget _buildStatusPill(String label, String value) {
    final isSelected = _statusFilter == value;
    return GestureDetector(
      onTap: () => setState(() => _statusFilter = value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          gradient: isSelected
              ? const LinearGradient(colors: [Color(0xFF007AFF), Color(0xFF0055E6)])
              : null,
          color: isSelected ? null : Colors.white.withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isSelected ? Colors.transparent : Colors.white, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: isSelected
                  ? const Color(0xFF007AFF).withValues(alpha: 0.25)
                  : const Color(0xFF0F172A).withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Text(
          label,
          style: GoogleFonts.inter(
            color: isSelected ? Colors.white : const Color(0xFF334155),
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
            fontSize: 11.5,
          ),
        ),
      ),
    );
  }

  Widget _buildDebtCardItem(BuildContext context, WidgetRef ref, DebtModel item) {
    final isDebt = item.isDebt;
    final isLunas = item.isSettled;
    final paidAmount = item.totalAmount - item.remainingAmount;
    final progressInt = (item.progressPercentage * 100).round();
    final katIcon = _getCategoryIcon(item.categoryDebt);
    final photoPath = item.id != null ? _photoPaths[item.id!] : null;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.05),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Row: Photo Thumbnail + Info + Status Badge + 3-Dot Popup Menu
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Tappable Photo / Icon Thumbnail (64x64)
              GestureDetector(
                onTap: () => _pickDebtPhoto(item),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFFE0EDFF), Color(0xFFF1F5FF)],
                        ),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.white, width: 1.5),
                      ),
                      child: photoPath != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(15),
                              child: Image.file(File(photoPath), fit: BoxFit.cover),
                            )
                          : Icon(katIcon, color: const Color(0xFF007AFF), size: 30),
                    ),
                    Positioned(
                      right: -4,
                      bottom: -4,
                      child: Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(color: Colors.black.withValues(alpha: 0.12), blurRadius: 4),
                          ],
                        ),
                        child: const Icon(Icons.camera_alt_rounded, size: 12, color: Color(0xFF007AFF)),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),

              // Title, Category Badge, Date & Due Day
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE0EDFF),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(katIcon, size: 12, color: const Color(0xFF007AFF)),
                              const SizedBox(width: 4),
                              Text(
                                item.categoryDebt,
                                style: GoogleFonts.inter(color: const Color(0xFF007AFF), fontWeight: FontWeight.w700, fontSize: 10.5),
                              ),
                            ],
                          ),
                        ),
                        const Spacer(),
                        _buildBillingStatusBadge(item),
                        PopupMenuButton<String>(
                          padding: EdgeInsets.zero,
                          icon: const Icon(Icons.more_vert_rounded, color: Color(0xFF475569), size: 20),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          color: Colors.white,
                          onSelected: (val) {
                            if (val == 'pay') {
                              PayDebtModal.show(context, item);
                            } else if (val == 'log') {
                              _showPaymentHistoryModal(context, item);
                            } else if (val == 'photo') {
                              _pickDebtPhoto(item);
                            } else if (val == 'delete') {
                              _confirmDeleteDebt(context, item);
                            }
                          },
                          itemBuilder: (ctx) => [
                            if (!isLunas)
                              PopupMenuItem(
                                value: 'pay',
                                child: Row(
                                  children: [
                                    Icon(Icons.paid_rounded, size: 18, color: isDebt ? const Color(0xFF007AFF) : const Color(0xFF34C759)),
                                    const SizedBox(width: 10),
                                    Text(
                                      isDebt ? 'Bayar Cicilan' : 'Terima Bayar',
                                      style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 13),
                                    ),
                                  ],
                                ),
                              ),
                            PopupMenuItem(
                              value: 'log',
                              child: Row(
                                children: [
                                  const Icon(Icons.history_rounded, size: 18, color: Color(0xFF475569)),
                                  const SizedBox(width: 10),
                                  Text(
                                    'Log Pembayaran (${item.payments.length})',
                                    style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 13),
                                  ),
                                ],
                              ),
                            ),
                            PopupMenuItem(
                              value: 'photo',
                              child: Row(
                                children: [
                                  const Icon(Icons.photo_camera_rounded, size: 18, color: Color(0xFF007AFF)),
                                  const SizedBox(width: 10),
                                  Text(
                                    photoPath != null ? 'Ganti Foto' : 'Upload Foto',
                                    style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 13),
                                  ),
                                ],
                              ),
                            ),
                            PopupMenuItem(
                              value: 'delete',
                              child: Row(
                                children: [
                                  const Icon(Icons.delete_outline_rounded, size: 18, color: Color(0xFFFF3B30)),
                                  const SizedBox(width: 10),
                                  Text(
                                    'Hapus',
                                    style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 13, color: const Color(0xFFFF3B30)),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.debtorName,
                      style: GoogleFonts.inter(color: const Color(0xFF0F172A), fontWeight: FontWeight.w800, fontSize: 16),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.calendar_today_rounded, size: 12, color: Color(0xFF64748B)),
                            const SizedBox(width: 4),
                            Text(
                              'Tgl Pinjam: ${AppDateFormatter.formatShort(item.borrowDate)}',
                              style: GoogleFonts.inter(color: const Color(0xFF475569), fontSize: 11),
                            ),
                          ],
                        ),
                        if (item.dueDay > 0)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: isDebt ? const Color(0xFFFFF1F0) : const Color(0xFFEEF4FF),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: isDebt ? const Color(0xFFFFCCC7) : const Color(0xFFBFDBFE)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.event_repeat_rounded, size: 11, color: isDebt ? const Color(0xFFFF3B30) : const Color(0xFF007AFF)),
                                const SizedBox(width: 3),
                                Text(
                                  'Tiap tgl ${item.dueDay}',
                                  style: GoogleFonts.inter(
                                    color: isDebt ? const Color(0xFFFF3B30) : const Color(0xFF007AFF),
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // 3-Column Stats Row: Total Pinjaman | Terbayar (xx%) | Sisa Hutang
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Total Pinjaman', style: GoogleFonts.inter(color: const Color(0xFF64748B), fontSize: 10.5)),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        item.formattedTotal,
                        style: GoogleFonts.inter(color: const Color(0xFF0F172A), fontWeight: FontWeight.w800, fontSize: 13.5),
                      ),
                    ),
                  ],
                ),
              ),
              Container(width: 1, height: 28, color: const Color(0xFFE2E8F0)),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Terbayar ($progressInt%)', style: GoogleFonts.inter(color: const Color(0xFF64748B), fontSize: 10.5)),
                      const SizedBox(height: 2),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          CurrencyFormatter.formatRupiah(paidAmount),
                          style: GoogleFonts.inter(color: const Color(0xFF34C759), fontWeight: FontWeight.w800, fontSize: 13.5),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Container(width: 1, height: 28, color: const Color(0xFFE2E8F0)),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Sisa ${isDebt ? 'Hutang' : 'Piutang'}', style: GoogleFonts.inter(color: const Color(0xFF64748B), fontSize: 10.5)),
                      const SizedBox(height: 2),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          item.formattedRemaining,
                          style: GoogleFonts.inter(
                            color: isDebt ? const Color(0xFFFF3B30) : const Color(0xFF34C759),
                            fontWeight: FontWeight.w800,
                            fontSize: 13.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Progress Bar with inline percentage
          Stack(
            alignment: Alignment.center,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: item.progressPercentage,
                  minHeight: 14,
                  backgroundColor: const Color(0xFFE2E8F0),
                  valueColor: AlwaysStoppedAnimation<Color>(isLunas ? const Color(0xFF34C759) : const Color(0xFF007AFF)),
                ),
              ),
              Text(
                '$progressInt%',
                style: GoogleFonts.inter(
                  color: item.progressPercentage > 0.45 ? Colors.white : const Color(0xFF0F172A),
                  fontSize: 9.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Bottom Row: Cicilan / bulan | Lunas date | Quick Action Arrow
          Row(
            children: [
              const Icon(Icons.layers_outlined, size: 14, color: Color(0xFF64748B)),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  item.calculatedMonthlyInstallment > 0
                      ? 'Cicilan: ${item.formattedMonthlyInstallment} / bln'
                      : 'Log: ${item.payments.length}x bayar',
                  style: GoogleFonts.inter(color: const Color(0xFF334155), fontSize: 11.5, fontWeight: FontWeight.w600),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (item.dueDate != null) ...[
                const Icon(Icons.calendar_month_rounded, size: 13, color: Color(0xFF64748B)),
                const SizedBox(width: 4),
                Text(
                  'Lunas: ${AppDateFormatter.formatMonthYear(item.dueDate!)}',
                  style: GoogleFonts.inter(color: const Color(0xFF475569), fontSize: 11, fontWeight: FontWeight.w600),
                ),
                const SizedBox(width: 8),
              ],
              InkWell(
                onTap: () => isLunas ? _showPaymentHistoryModal(context, item) : PayDebtModal.show(context, item),
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEEF4FF),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: const Icon(Icons.chevron_right_rounded, color: Color(0xFF007AFF), size: 18),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBillingStatusBadge(DebtModel item) {
    if (item.isSettled) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(color: const Color(0xFFD1FAE5), borderRadius: BorderRadius.circular(10)),
        child: Text('Lunas', style: GoogleFonts.inter(color: const Color(0xFF047857), fontWeight: FontWeight.w700, fontSize: 10.5)),
      );
    }

    if (item.hasPaidThisMonth) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(color: const Color(0xFFD1FAE5), borderRadius: BorderRadius.circular(10)),
        child: Text('Aman', style: GoogleFonts.inter(color: const Color(0xFF047857), fontWeight: FontWeight.w700, fontSize: 10.5)),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: const Color(0xFFFFF1F0), borderRadius: BorderRadius.circular(10)),
      child: Text('Belum Lunas', style: GoogleFonts.inter(color: const Color(0xFFFF3B30), fontWeight: FontWeight.w700, fontSize: 10.5)),
    );
  }
}
