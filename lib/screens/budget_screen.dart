import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/category_model.dart';
import '../providers/financial_provider.dart';
import '../utils/app_theme.dart';
import '../utils/currency_formatter.dart';
import '../widgets/glass_card.dart';
import '../widgets/ios_mesh_background.dart';
import '../widgets/month_picker_modal.dart';

class BudgetScreen extends ConsumerWidget {
  const BudgetScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categoriesAsync = ref.watch(categoriesProvider);
    final budgetsAsync = ref.watch(budgetsProvider);
    final transactionsAsync = ref.watch(transactionsProvider);
    final currentMonth = ref.watch(selectedMonthProvider);
    final periodLabel = MonthPickerModal.formatPeriodLabel(currentMonth);
    final topPad = MediaQuery.of(context).padding.top;
    final bottomPad = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      backgroundColor: const Color(0xFFEEF4FC),
      body: IosMeshBackground(
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(16, topPad + 10, 16, 12),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.8),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 1.2),
                      ),
                      child: const Icon(Icons.chevron_left_rounded, color: Color(0xFF0F172A), size: 24),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Anggaran Bulanan',
                          style: GoogleFonts.inter(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF0F172A),
                            letterSpacing: -0.4,
                          ),
                        ),
                        Text(
                          'Batas pengeluaran per kategori • $periodLabel',
                          style: GoogleFonts.inter(
                            fontSize: 11.5,
                            color: const Color(0xFF475569),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: categoriesAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, __) => const Center(child: Text('Gagal memuat kategori')),
                data: (cats) {
                  final expenseCats = cats.where((c) => c.type == 'pengeluaran').toList();
                  final budgets = budgetsAsync.valueOrNull ?? {};
                  final txs = transactionsAsync.valueOrNull ?? [];

                  // Hitung pengeluaran per kategori pada periode aktif
                  final spentByCat = <int, double>{};
                  for (final tx in txs) {
                    if (tx.isExpense) {
                      spentByCat[tx.categoryId] = (spentByCat[tx.categoryId] ?? 0.0) + tx.amount;
                    }
                  }

                  final totalBudget = budgets.values.fold<double>(0.0, (a, b) => a + b);
                  double totalTrackedSpent = 0.0;
                  for (final entry in budgets.entries) {
                    totalTrackedSpent += spentByCat[entry.key] ?? 0.0;
                  }
                  final overallRatio = totalBudget > 0 ? (totalTrackedSpent / totalBudget).clamp(0.0, 1.5) : 0.0;

                  return ListView(
                    padding: EdgeInsets.fromLTRB(16, 4, 16, bottomPad + 24),
                    children: [
                      // Ringkasan Total Anggaran
                      GlassCard(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Total Anggaran Terpasang',
                                  style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.textMuted),
                                ),
                                Text(
                                  totalBudget > 0 ? '${(overallRatio * 100).toStringAsFixed(0)}%' : 'Belum diatur',
                                  style: GoogleFonts.inter(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: overallRatio >= 1.0
                                        ? AppTheme.redMain
                                        : (overallRatio >= 0.8 ? const Color(0xFFD97706) : AppTheme.greenMain),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              totalBudget > 0
                                  ? '${CurrencyFormatter.formatRupiah(totalTrackedSpent)} / ${CurrencyFormatter.formatRupiah(totalBudget)}'
                                  : 'Ketuk kategori di bawah untuk pasang batas',
                              style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w800, color: AppTheme.textDark),
                            ),
                            if (totalBudget > 0) ...[
                              const SizedBox(height: 10),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: LinearProgressIndicator(
                                  value: overallRatio.clamp(0.0, 1.0),
                                  minHeight: 8,
                                  backgroundColor: const Color(0xFFE2E8F0),
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    overallRatio >= 1.0
                                        ? AppTheme.redMain
                                        : (overallRatio >= 0.8 ? const Color(0xFFF59E0B) : AppTheme.greenMain),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      ...expenseCats.map((cat) {
                        final catId = cat.id ?? 0;
                        final limit = budgets[catId] ?? 0.0;
                        final spent = spentByCat[catId] ?? 0.0;
                        final hasBudget = limit > 0;
                        final ratio = hasBudget ? (spent / limit) : 0.0;
                        final statusColor = !hasBudget
                            ? AppTheme.textMuted
                            : (ratio >= 1.0
                                ? AppTheme.redMain
                                : (ratio >= 0.8 ? const Color(0xFFD97706) : AppTheme.greenMain));

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: InkWell(
                            onTap: () => _showSetBudgetDialog(context, ref, cat, limit),
                            borderRadius: BorderRadius.circular(18),
                            child: GlassCard(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        width: 40,
                                        height: 40,
                                        decoration: BoxDecoration(
                                          color: cat.color.withValues(alpha: 0.14),
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        child: Icon(cat.iconData, color: cat.color, size: 20),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              cat.name,
                                              style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w700, color: AppTheme.textDark),
                                            ),
                                            Text(
                                              hasBudget
                                                  ? 'Terpakai ${CurrencyFormatter.formatRupiah(spent)} dari ${CurrencyFormatter.formatRupiah(limit)}'
                                                  : 'Terpakai ${CurrencyFormatter.formatRupiah(spent)} • Belum ada batas',
                                              style: GoogleFonts.inter(fontSize: 11.5, color: AppTheme.textMuted),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                        decoration: BoxDecoration(
                                          color: statusColor.withValues(alpha: 0.12),
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                        child: Text(
                                          hasBudget ? '${(ratio * 100).toStringAsFixed(0)}%' : 'Atur',
                                          style: GoogleFonts.inter(fontSize: 11.5, fontWeight: FontWeight.w800, color: statusColor),
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (hasBudget) ...[
                                    const SizedBox(height: 10),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(6),
                                      child: LinearProgressIndicator(
                                        value: ratio.clamp(0.0, 1.0),
                                        minHeight: 6,
                                        backgroundColor: const Color(0xFFE2E8F0),
                                        valueColor: AlwaysStoppedAnimation<Color>(statusColor),
                                      ),
                                    ),
                                    if (ratio >= 0.8) ...[
                                      const SizedBox(height: 6),
                                      Text(
                                        ratio >= 1.0
                                            ? 'Melebihi anggaran sebesar ${CurrencyFormatter.formatRupiah(spent - limit)}'
                                            : 'Hampir mencapai batas! Sisa ${CurrencyFormatter.formatRupiah((limit - spent).clamp(0.0, double.infinity))}',
                                        style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w700, color: statusColor),
                                      ),
                                    ],
                                  ],
                                ],
                              ),
                            ),
                          ),
                        );
                      }),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showSetBudgetDialog(
    BuildContext context,
    WidgetRef ref,
    CategoryModel cat,
    double currentLimit,
  ) async {
    final ctrl = TextEditingController(
      text: currentLimit > 0 ? currentLimit.toStringAsFixed(0) : '',
    );

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: EdgeInsets.fromLTRB(
          20,
          16,
          20,
          MediaQuery.of(ctx).viewInsets.bottom + MediaQuery.of(ctx).padding.bottom + 20,
        ),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(10)),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Atur Anggaran • ${cat.name}',
              style: GoogleFonts.inter(fontSize: 17, fontWeight: FontWeight.w800, color: AppTheme.textDark),
            ),
            const SizedBox(height: 6),
            Text(
              'Isi batas maksimal pengeluaran per bulan (isi 0 atau kosong untuk menghapus batas).',
              style: GoogleFonts.inter(fontSize: 12, color: AppTheme.textMuted),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: ctrl,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.w800, color: AppTheme.textDark),
              decoration: InputDecoration(
                prefixText: 'Rp ',
                hintText: 'Contoh: 1500000',
                filled: true,
                fillColor: const Color(0xFFF4F7FC),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx),
                      style: OutlinedButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                      child: Text('Batal', style: GoogleFonts.inter(fontWeight: FontWeight.w700)),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: ElevatedButton(
                      onPressed: () async {
                        final val = double.tryParse(ctrl.text.trim()) ?? 0.0;
                        if (cat.id != null) {
                          await ref.read(financialControllerProvider.notifier).saveBudget(cat.id!, val);
                        }
                        if (ctx.mounted) Navigator.pop(ctx);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.bluePrimary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      child: Text('Simpan', style: GoogleFonts.inter(fontWeight: FontWeight.w700)),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    ctrl.dispose();
  }
}
