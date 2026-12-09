import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:fl_chart/fl_chart.dart';
import '../models/transaction_model.dart';
import '../providers/financial_provider.dart';
import '../services/pdf_export_service.dart';
import '../services/csv_export_service.dart';
import '../utils/app_theme.dart';
import '../utils/currency_formatter.dart';
import '../widgets/glass_card.dart';
import '../widgets/month_picker_modal.dart';

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  int _touchedPieIndex = -1;

  @override
  Widget build(BuildContext context) {
    final summaryAsync = ref.watch(financialSummaryProvider);
    final transactionsAsync = ref.watch(transactionsProvider);
    final currentMonth = ref.watch(selectedMonthProvider);

    String periodLabel = 'Semua Periode';
    if (currentMonth != 'all' && currentMonth.contains('-')) {
      final parts = currentMonth.split('-');
      final monthDate = DateTime(int.parse(parts[0]), int.parse(parts[1]));
      periodLabel = AppDateFormatter.formatMonthYear(monthDate);
    }

    final safePadding = MediaQuery.of(context).padding;
    final isLandscape = MediaQuery.of(context).orientation == Orientation.landscape;
    final bottomPadding = safePadding.bottom + (isLandscape ? 20 : 20);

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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 0. Custom iOS Glass Header (no filter in header)
              Row(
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
                    child: const Icon(Icons.bar_chart_rounded, color: Colors.white, size: 22),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Laporan & Statistik',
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
                          'Analisis keuangan, ringkasan, dan grafik',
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
              const SizedBox(height: 14),

              // Period Filter Row below header (same as Beranda)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Periode Laporan',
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
              const SizedBox(height: 12),

                // 1. Ekspor Dokumen Actions (PDF & CSV / Excel)
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFF0066FF), Color(0xFF2563EB)],
                          ),
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF0066FF).withValues(alpha: 0.24),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: ElevatedButton.icon(
                          onPressed: () async {
                            final summary = await ref.read(financialSummaryProvider.future);
                            final txs = await ref.read(transactionsProvider.future);
                            if (txs.isEmpty) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Belum ada data transaksi untuk diekspor')));
                              }
                              return;
                            }
                            final path = await PdfExportService.generateFinancialReport(
                              periodTitle: periodLabel,
                              summary: summary,
                              transactions: txs,
                            );
                            await PdfExportService.sharePdf(path, subject: 'Laporan Keuangan $periodLabel');
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            shadowColor: Colors.transparent,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          icon: const Icon(Icons.picture_as_pdf_rounded, size: 18, color: Colors.white),
                          label: Text('Ekspor PDF', style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 13)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final txs = await ref.read(transactionsProvider.future);
                          if (txs.isEmpty) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Belum ada data transaksi untuk diekspor')));
                            }
                            return;
                          }
                          final path = await CsvExportService.exportTransactionsToCsv(txs);
                          await CsvExportService.shareCsv(path);
                        },
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Colors.white, width: 1.5),
                          backgroundColor: Colors.white.withValues(alpha: 0.92),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        icon: const Icon(Icons.table_chart_rounded, size: 18, color: Color(0xFF0066FF)),
                        label: Text('Ekspor Excel/CSV', style: GoogleFonts.inter(color: const Color(0xFF0F172A), fontWeight: FontWeight.w700, fontSize: 13)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // 2. Ringkasan Arus Kas (Bg ringkasan.png + 3 Icon Pill Rows)
                summaryAsync.when(
                  data: (summary) => Container(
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
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ClipRRect(
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
                          child: SizedBox(
                            height: 92,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                Image.asset(
                                  'assets/images/laporan_summary_bg.png',
                                  fit: BoxFit.cover,
                                  alignment: Alignment.centerRight,
                                  errorBuilder: (_, __, ___) => Container(
                                    decoration: const BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [Color(0xFF3B82F6), Color(0xFF0066FF)],
                                      ),
                                    ),
                                  ),
                                ),
                                DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.centerLeft,
                                      end: Alignment.centerRight,
                                      colors: [
                                        const Color(0xFF0052D4).withValues(alpha: 0.50),
                                        const Color(0xFF0052D4).withValues(alpha: 0.08),
                                        Colors.transparent,
                                      ],
                                      stops: const [0.0, 0.55, 0.85],
                                    ),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        'Ringkasan Arus Kas',
                                        style: GoogleFonts.inter(
                                          color: Colors.white,
                                          fontSize: 16.5,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: -0.2,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        periodLabel,
                                        style: GoogleFonts.inter(
                                          color: Colors.white.withValues(alpha: 0.92),
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                          child: Column(
                            children: [
                              _buildSummaryRow(
                                'Total Pemasukan',
                                summary.formattedIncome,
                                icon: Icons.south_east_rounded,
                                color: const Color(0xFF059669),
                                bgColor: const Color(0xFFD1FAE5),
                              ),
                              const Divider(color: Color(0xFFF1F5F9), height: 14),
                              _buildSummaryRow(
                                'Total Pengeluaran',
                                summary.formattedExpense,
                                icon: Icons.north_east_rounded,
                                color: const Color(0xFFE11D48),
                                bgColor: const Color(0xFFFEE2E2),
                              ),
                              const Divider(color: Color(0xFFF1F5F9), height: 14),
                              _buildSummaryRow(
                                'Arus Kas Bersih (Surplus/Defisit)',
                                summary.formattedBalance,
                                icon: Icons.balance_rounded,
                                color: summary.netBalance >= 0 ? const Color(0xFF2563EB) : const Color(0xFFE11D48),
                                bgColor: summary.netBalance >= 0 ? const Color(0xFFDBEAFE) : const Color(0xFFFEE2E2),
                                isBold: true,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (_, __) => const SizedBox.shrink(),
                ),
                const SizedBox(height: 16),

                // 3. GRAFIK BATANG (Bar Chart) Arus Kas Mingguan
                transactionsAsync.when(
                  data: (txs) => _buildBarChartCard(txs, periodLabel),
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (_, __) => const SizedBox.shrink(),
                ),
                const SizedBox(height: 16),

                // 4. GRAFIK LINGKARAN (Pie Chart) Pengeluaran per Kategori
                transactionsAsync.when(
                  data: (txs) => _buildPieChartCard(txs),
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (_, __) => const SizedBox.shrink(),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // ==================== GRAFIK BATANG (BAR CHART) ====================
  Widget _buildBarChartCard(List<TransactionModel> txs, String periodLabel) {
    if (txs.isEmpty) {
      return GlassCard(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: Column(
            children: [
              const Icon(Icons.bar_chart_rounded, color: AppTheme.textLight, size: 44),
              const SizedBox(height: 8),
              Text('Belum ada data untuk grafik batang mingguan', style: GoogleFonts.plusJakartaSans(color: AppTheme.textMuted, fontSize: 12)),
            ],
          ),
        ),
      );
    }

    final List<double> weeklyIncome = [0.0, 0.0, 0.0, 0.0];
    final List<double> weeklyExpense = [0.0, 0.0, 0.0, 0.0];

    for (final t in txs) {
      final day = t.date.day;
      int weekIdx = 0;
      if (day <= 7) {
        weekIdx = 0;
      } else if (day <= 14) {
        weekIdx = 1;
      } else if (day <= 21) {
        weekIdx = 2;
      } else {
        weekIdx = 3;
      }

      if (t.isIncome) {
        weeklyIncome[weekIdx] += t.amount;
      } else {
        weeklyExpense[weekIdx] += t.amount;
      }
    }

    double maxY = 0.0;
    for (int i = 0; i < 4; i++) {
      maxY = max(maxY, max(weeklyIncome[i], weeklyExpense[i]));
    }
    if (maxY <= 0) maxY = 1000000;
    maxY = maxY * 1.25;

    final barGroups = <BarChartGroupData>[];
    final weekLabels = ['Mgg 1\n(1-7)', 'Mgg 2\n(8-14)', 'Mgg 3\n(15-21)', 'Mgg 4\n(22+)'];

    for (int i = 0; i < 4; i++) {
      barGroups.add(
        BarChartGroupData(
          x: i,
          barRods: [
            BarChartRodData(
              toY: weeklyIncome[i],
              color: AppTheme.greenMain,
              width: 12,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
            ),
            BarChartRodData(
              toY: weeklyExpense[i],
              color: AppTheme.redMain,
              width: 12,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
            ),
          ],
        ),
      );
    }

    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Grafik Batang: Arus Kas Mingguan',
            style: GoogleFonts.plusJakartaSans(color: AppTheme.textDark, fontWeight: FontWeight.bold, fontSize: 15),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Container(width: 10, height: 10, decoration: BoxDecoration(color: AppTheme.greenMain, borderRadius: BorderRadius.circular(3))),
              const SizedBox(width: 6),
              Text('Pemasukan (+)', style: GoogleFonts.plusJakartaSans(color: AppTheme.textMuted, fontSize: 11, fontWeight: FontWeight.w600)),
              const SizedBox(width: 16),
              Container(width: 10, height: 10, decoration: BoxDecoration(color: AppTheme.redMain, borderRadius: BorderRadius.circular(3))),
              const SizedBox(width: 6),
              Text('Pengeluaran (-)', style: GoogleFonts.plusJakartaSans(color: AppTheme.textMuted, fontSize: 11, fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 18),

          SizedBox(
            height: 220,
            child: BarChart(
              BarChartData(
                maxY: maxY,
                groupsSpace: 20,
                barTouchData: BarTouchData(
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipColor: (_) => const Color(0xFF0F172A),
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      final isIncomeRod = rodIndex == 0;
                      final typeName = isIncomeRod ? 'Pemasukan' : 'Pengeluaran';
                      return BarTooltipItem(
                        '$typeName\n${CurrencyFormatter.formatRupiah(rod.toY)}',
                        TextStyle(
                          color: isIncomeRod ? const Color(0xFF6EE7B7) : const Color(0xFFFCA5A5),
                          fontWeight: FontWeight.bold,
                          fontSize: 11,
                        ),
                      );
                    },
                  ),
                ),
                titlesData: FlTitlesData(
                  show: true,
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 64,
                      getTitlesWidget: (val, meta) {
                        if (val == 0) return const SizedBox.shrink();
                        return Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: Text(
                            CurrencyFormatter.formatCompact(val),
                            textAlign: TextAlign.right,
                            style: GoogleFonts.plusJakartaSans(color: AppTheme.textMuted, fontSize: 10, fontWeight: FontWeight.w600),
                          ),
                        );
                      },
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 36,
                      getTitlesWidget: (val, meta) {
                        final idx = val.toInt();
                        if (idx >= 0 && idx < weekLabels.length) {
                          return Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              weekLabels[idx],
                              textAlign: TextAlign.center,
                              style: GoogleFonts.plusJakartaSans(color: AppTheme.textDark, fontSize: 10, fontWeight: FontWeight.bold),
                            ),
                          );
                        }
                        return const SizedBox.shrink();
                      },
                    ),
                  ),
                ),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (_) => const FlLine(color: AppTheme.borderLight, strokeWidth: 0.8, dashArray: [4, 4]),
                ),
                borderData: FlBorderData(show: false),
                barGroups: barGroups,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==================== GRAFIK LINGKARAN (PIE CHART) ====================
  Widget _buildPieChartCard(List<TransactionModel> txs) {
    final expenses = txs.where((t) => t.isExpense).toList();
    if (expenses.isEmpty) {
      return GlassCard(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: Column(
            children: [
              const Icon(Icons.pie_chart_outline_rounded, color: AppTheme.textLight, size: 44),
              const SizedBox(height: 8),
              Text('Belum ada data pengeluaran untuk dianalisis', style: GoogleFonts.plusJakartaSans(color: AppTheme.textMuted, fontSize: 12)),
            ],
          ),
        ),
      );
    }

    final Map<String, double> categorySums = {};
    final Map<String, Color> categoryColors = {};
    double totalExpense = 0.0;

    for (final tx in expenses) {
      final catName = tx.category?.name ?? 'Lain-lain';
      categorySums[catName] = (categorySums[catName] ?? 0.0) + tx.amount;
      categoryColors[catName] = tx.category?.color ?? const Color(0xFFF43F5E);
      totalExpense += tx.amount;
    }

    final pieSections = <PieChartSectionData>[];
    int idx = 0;
    categorySums.forEach((catName, sum) {
      final isTouched = idx == _touchedPieIndex;
      final radius = isTouched ? 50.0 : 42.0;
      final percentage = (sum / totalExpense * 100).toStringAsFixed(1);
      final color = categoryColors[catName] ?? AppTheme.redMain;

      pieSections.add(
        PieChartSectionData(
          color: color,
          value: sum,
          title: '$percentage%',
          radius: radius,
          titleStyle: GoogleFonts.plusJakartaSans(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white),
        ),
      );
      idx++;
    });

    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Grafik Lingkaran: Proporsi Pengeluaran',
            style: GoogleFonts.plusJakartaSans(color: AppTheme.textDark, fontWeight: FontWeight.bold, fontSize: 15),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 180,
            child: PieChart(
              PieChartData(
                sectionsSpace: 2,
                centerSpaceRadius: 42,
                sections: pieSections,
                pieTouchData: PieTouchData(
                  touchCallback: (event, pieTouchResponse) {
                    setState(() {
                      if (!event.isInterestedForInteractions || pieTouchResponse == null || pieTouchResponse.touchedSection == null) {
                        _touchedPieIndex = -1;
                        return;
                      }
                      _touchedPieIndex = pieTouchResponse.touchedSection!.touchedSectionIndex;
                    });
                  },
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          // Legend Kategori List
          ...categorySums.entries.map((entry) {
            final color = categoryColors[entry.key] ?? AppTheme.redMain;
            final percent = (entry.value / totalExpense * 100).toStringAsFixed(1);
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: [
                  Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      entry.key,
                      style: GoogleFonts.plusJakartaSans(color: AppTheme.textDark, fontSize: 12, fontWeight: FontWeight.w500),
                    ),
                  ),
                  Text(
                    '$percent% • ${CurrencyFormatter.formatRupiah(entry.value)}',
                    style: GoogleFonts.plusJakartaSans(color: AppTheme.textDark, fontWeight: FontWeight.bold, fontSize: 12),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(
    String label,
    String value, {
    required IconData icon,
    required Color color,
    required Color bgColor,
    bool isBold = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 17),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: GoogleFonts.inter(
                color: isBold ? const Color(0xFF0F172A) : const Color(0xFF334155),
                fontWeight: isBold ? FontWeight.w700 : FontWeight.w500,
                fontSize: 13,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: bgColor.withValues(alpha: 0.75),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              value,
              style: GoogleFonts.inter(
                color: color,
                fontWeight: FontWeight.w800,
                fontSize: isBold ? 13.5 : 12.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
