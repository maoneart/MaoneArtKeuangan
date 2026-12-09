import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/transaction_model.dart';
import '../providers/financial_provider.dart';
import '../utils/app_theme.dart';
import '../utils/currency_formatter.dart';
import '../widgets/glass_card.dart';
import '../widgets/quick_add_modal.dart';
import '../widgets/month_picker_modal.dart';
import 'add_transaction_screen.dart';

class TransactionScreen extends ConsumerStatefulWidget {
  const TransactionScreen({super.key});

  @override
  ConsumerState<TransactionScreen> createState() => _TransactionScreenState();
}

class _TransactionScreenState extends ConsumerState<TransactionScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final transactionsAsync = ref.watch(transactionsProvider);
    final currentMonth = ref.watch(selectedMonthProvider);
    final currentFilter = ref.watch(transactionTypeFilterProvider);

    String periodLabel = 'Semua Periode';
    if (currentMonth != 'all' && currentMonth.contains('-')) {
      final parts = currentMonth.split('-');
      final monthDate = DateTime(int.parse(parts[0]), int.parse(parts[1]));
      periodLabel = AppDateFormatter.formatMonthYear(monthDate);
    }

    final safePadding = MediaQuery.of(context).padding;
    final isLandscape = MediaQuery.of(context).orientation == Orientation.landscape;

    return Scaffold(
      backgroundColor: const Color(0xFFEEF4FC),
      floatingActionButton: Padding(
        padding: EdgeInsets.only(
          bottom: isLandscape ? 0 : safePadding.bottom + 12,
        ),
        child: FloatingActionButton.extended(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const AddTransactionScreen()),
          ),
          backgroundColor: const Color(0xFF0066FF),
          foregroundColor: Colors.white,
          icon: const Icon(Icons.add_rounded, size: 20),
          label: Text('Catat Transaksi', style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 13)),
        ),
      ),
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
        child: Column(
          children: [
            // Custom iOS Glass Header (same as Beranda/Laporan)
            Padding(
              padding: EdgeInsets.fromLTRB(16, safePadding.top + (isLandscape ? 8 : 12), 16, 10),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF3B82F6), Color(0xFF0066FF)],
                      ),
                      borderRadius: BorderRadius.circular(13),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF0066FF).withValues(alpha: 0.25),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Icon(Icons.swap_horiz_rounded, color: Colors.white, size: 22),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Daftar Transaksi',
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.w700,
                            fontSize: 16.5,
                            color: const Color(0xFF0F172A),
                            letterSpacing: -0.3,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          'Catatan pemasukan & pengeluaran',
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
                ],
              ),
            ),

            // Period Filter Row below header (same as Beranda)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Periode Transaksi',
                    style: GoogleFonts.inter(
                      color: const Color(0xFF64748B),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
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
            ),

            // Search Box & Filter Chips
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Column(
                children: [
                  TextField(
                    controller: _searchController,
                    onChanged: (val) => ref.read(transactionSearchQueryProvider.notifier).state = val,
                    style: GoogleFonts.plusJakartaSans(color: AppTheme.textDark, fontSize: 14),
                    decoration: InputDecoration(
                      hintText: 'Cari transaksi atau kategori...',
                      hintStyle: const TextStyle(color: AppTheme.textMuted, fontSize: 13),
                      prefixIcon: const Icon(Icons.search_rounded, color: AppTheme.textMuted, size: 20),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear_rounded, size: 18),
                              onPressed: () {
                                _searchController.clear();
                                ref.read(transactionSearchQueryProvider.notifier).state = '';
                              },
                            )
                          : null,
                      filled: true,
                      fillColor: AppTheme.cardBg,
                      contentPadding: const EdgeInsets.symmetric(vertical: 10),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppTheme.borderLight)),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppTheme.borderLight)),
                      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppTheme.bluePrimary, width: 1.5)),
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Filter Tipe Chips: Semua, Pemasukan, Pengeluaran
                  Row(
                    children: [
                      _buildFilterChip('Semua', 'semua', currentFilter),
                      const SizedBox(width: 8),
                      _buildFilterChip('Pemasukan (+)', 'pemasukan', currentFilter, activeColor: AppTheme.greenMain),
                      const SizedBox(width: 8),
                      _buildFilterChip('Pengeluaran (-)', 'pengeluaran', currentFilter, activeColor: AppTheme.redMain),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),

            // Transaksi List
            Expanded(
              child: transactionsAsync.when(
                data: (txs) {
                  if (txs.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.receipt_long_outlined, color: AppTheme.textLight, size: 56),
                          const SizedBox(height: 12),
                          Text('Tidak ada transaksi ditemukan', style: GoogleFonts.plusJakartaSans(color: AppTheme.textMuted, fontSize: 14)),
                        ],
                      ),
                    );
                  }

                  final isLandscape = MediaQuery.of(context).orientation == Orientation.landscape;
                  final bottomPadding = MediaQuery.of(context).padding.bottom + (isLandscape ? 24 : 84);
                  return ListView.separated(
                    padding: EdgeInsets.fromLTRB(16, 8, 16, bottomPadding),
                    itemCount: txs.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (ctx, i) {
                      final tx = txs[i];
                      return Dismissible(
                        key: Key('tx_${tx.id}'),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          decoration: BoxDecoration(color: AppTheme.redMain, borderRadius: BorderRadius.circular(16)),
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 20),
                          child: const Icon(Icons.delete_outline_rounded, color: Colors.white),
                        ),
                        confirmDismiss: (_) async {
                          return await showDialog(
                            context: context,
                            builder: (c) => AlertDialog(
                              backgroundColor: AppTheme.cardBg,
                              title: const Text('Hapus Transaksi?'),
                              content: Text('Hapus catatan ${tx.category?.name ?? 'transaksi'} senilai ${tx.formattedAmount}?'),
                              actions: [
                                TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
                                ElevatedButton(
                                  onPressed: () => Navigator.pop(c, true),
                                  style: ElevatedButton.styleFrom(backgroundColor: AppTheme.redMain),
                                  child: const Text('Hapus', style: TextStyle(color: Colors.white)),
                                ),
                              ],
                            ),
                          );
                        },
                        onDismissed: (_) {
                          ref.read(financialControllerProvider.notifier).deleteTransaction(tx.id!);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Transaksi berhasil dihapus')),
                          );
                        },
                        child: GlassCard(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          child: Row(
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: (tx.category?.color ?? AppTheme.bluePrimary).withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Icon(
                                  tx.category?.iconData ?? Icons.receipt_rounded,
                                  color: tx.category?.color ?? AppTheme.bluePrimary,
                                  size: 22,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      tx.note != null && tx.note!.isNotEmpty ? tx.note! : (tx.category?.name ?? (tx.isIncome ? 'Pemasukan' : 'Pengeluaran')),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.plusJakartaSans(
                                        color: AppTheme.textDark,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${tx.formattedFullDate} • ${tx.category?.name ?? "Umum"}',
                                      style: GoogleFonts.plusJakartaSans(color: AppTheme.textMuted, fontSize: 11),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                '${tx.isIncome ? '+' : '-'} ${tx.formattedAmount}',
                                style: GoogleFonts.plusJakartaSans(
                                  color: tx.isIncome ? AppTheme.greenMain : AppTheme.redMain,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, __) => const Center(child: Text('Gagal memuat daftar transaksi')),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, String value, String current, {Color? activeColor}) {
    final isSelected = current == value;
    final color = activeColor ?? AppTheme.bluePrimary;

    return GestureDetector(
      onTap: () => ref.read(transactionTypeFilterProvider.notifier).state = value,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? color.withValues(alpha: 0.12) : AppTheme.cardBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: isSelected ? color : AppTheme.borderLight, width: isSelected ? 1.5 : 1),
        ),
        child: Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            color: isSelected ? color : AppTheme.textMuted,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}
