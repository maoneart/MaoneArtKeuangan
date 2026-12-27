import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../widgets/ios_mesh_background.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/category_model.dart';
import '../models/credit_model.dart';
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

    final periodLabel = MonthPickerModal.formatPeriodLabel(currentMonth);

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
      body: IosMeshBackground(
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
                    style: GoogleFonts.inter(color: AppTheme.textDark, fontSize: 14),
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
                          Text('Tidak ada transaksi ditemukan', style: GoogleFonts.inter(color: AppTheme.textMuted, fontSize: 14)),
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
                        direction: DismissDirection.horizontal,
                        background: Container(
                          decoration: BoxDecoration(color: AppTheme.bluePrimary, borderRadius: BorderRadius.circular(16)),
                          alignment: Alignment.centerLeft,
                          padding: const EdgeInsets.only(left: 20),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.edit_rounded, color: Colors.white, size: 20),
                              const SizedBox(width: 6),
                              Text(
                                'Edit',
                                style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                        secondaryBackground: Container(
                          decoration: BoxDecoration(color: AppTheme.redMain, borderRadius: BorderRadius.circular(16)),
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 20),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Hapus',
                                style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13),
                              ),
                              const SizedBox(width: 6),
                              const Icon(Icons.delete_outline_rounded, color: Colors.white, size: 20),
                            ],
                          ),
                        ),
                        confirmDismiss: (direction) async {
                          if (direction == DismissDirection.startToEnd) {
                            await _showEditTransactionModal(tx);
                            return false;
                          }
                          final confirmed = await showDialog<bool>(
                            context: context,
                            builder: (c) => AlertDialog(
                              backgroundColor: AppTheme.cardBg,
                              title: const Text('Hapus Transaksi?'),
                              content: Text('Hapus catatan ${tx.category?.name ?? 'transaksi'} senilai ${tx.formattedAmount}?'),
                              actions: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: OutlinedButton(
                                        onPressed: () => Navigator.pop(c, false),
                                        child: const Text('Batal'),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: ElevatedButton(
                                        onPressed: () => Navigator.pop(c, true),
                                        style: ElevatedButton.styleFrom(backgroundColor: AppTheme.redMain),
                                        child: const Text('Hapus', style: TextStyle(color: Colors.white)),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );
                          if (confirmed != true) return false;
                          try {
                            await ref.read(financialControllerProvider.notifier).deleteTransaction(tx.id!);
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Transaksi berhasil dihapus')),
                              );
                            }
                            return true;
                          } catch (e) {
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(e.toString().replaceFirst('Exception: ', '')),
                                  backgroundColor: AppTheme.redMain,
                                ),
                              );
                            }
                            return false;
                          }
                        },
                        onDismissed: (_) {},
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
                                      style: GoogleFonts.inter(
                                        color: AppTheme.textDark,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${tx.formattedFullDate} • ${tx.category?.name ?? "Umum"}',
                                      style: GoogleFonts.inter(color: AppTheme.textMuted, fontSize: 11),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                '${tx.isIncome ? '+' : '-'} ${tx.formattedAmount}',
                                style: GoogleFonts.inter(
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

  Future<void> _showEditTransactionModal(TransactionModel tx) async {
    final amountCtrl = TextEditingController(
      text: tx.amount.toStringAsFixed(0),
    );
    final noteText = (tx.note ?? '').trim();
    final creditMatch = RegExp(r'^Bayar (Kartu Kredit|Paylater) \((.+?)\):\s*(.*)$').firstMatch(noteText);
    final isCreditPayment = tx.type == 'pengeluaran' && creditMatch != null;

    final noteCtrl = TextEditingController(
      text: isCreditPayment ? creditMatch.group(3)!.trim() : noteText,
    );
    String selectedType = tx.type;
    int selectedCategoryId = tx.categoryId;
    DateTime selectedDate = tx.date;

    final isLinkedPayment = RegExp(
      r'^(Bayar (Kartu Kredit|Paylater) \(.+?\):|Pelunasan/Cicilan Hutang ke |Penerimaan Piutang dari |Bayar .+? \(.+?\):|Setor Tabungan Impian[: ]|Setoran Awal Tabungan:)',
    ).hasMatch(noteText);

    final categories = await ref.read(categoriesProvider.future);
    final credits = isCreditPayment ? await ref.read(creditsProvider.future) : <CreditModel>[];
    CreditModel? selectedCredit;
    if (isCreditPayment && credits.isNotEmpty) {
      final currentCardName = creditMatch.group(2)!.trim().toLowerCase();
      selectedCredit = credits.firstWhere(
        (c) => c.namaAkun.trim().toLowerCase() == currentCardName,
        orElse: () => credits.first,
      );
    }

    if (!mounted) return;
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final filteredCats = categories.where((c) => c.type == selectedType).toList();
            if (filteredCats.isNotEmpty && !filteredCats.any((c) => c.id == selectedCategoryId)) {
              selectedCategoryId = filteredCats.first.id ?? selectedCategoryId;
            }

            return Container(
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
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          isCreditPayment ? 'Edit Bayar Kartu / Paylater' : 'Edit Transaksi',
                          style: GoogleFonts.inter(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.textDark,
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(ctx),
                          icon: const Icon(Icons.close_rounded, color: AppTheme.textMuted),
                        ),
                      ],
                    ),
                    if (isLinkedPayment) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: AppTheme.bluePrimary.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppTheme.bluePrimary.withValues(alpha: 0.25)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.sync_rounded, color: AppTheme.bluePrimary, size: 18),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                isCreditPayment
                                    ? 'Ubah kartu, nominal, atau tanggal — limit & riwayat kartu akan otomatis tersinkron.'
                                    : 'Perubahan nominal & tanggal otomatis menyinkronkan saldo & riwayat Hutang / Tabungan.',
                                style: GoogleFonts.inter(fontSize: 11.5, color: AppTheme.bluePrimary, fontWeight: FontWeight.w600),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (isCreditPayment && credits.isNotEmpty) ...[
                      Text('Kartu Kredit / Paylater', style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.textMuted)),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF4F7FC),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<int>(
                            isExpanded: true,
                            value: selectedCredit?.id,
                            items: credits.map((CreditModel c) {
                              final badge = c.isKartuKredit ? 'Kartu Kredit' : 'Paylater';
                              return DropdownMenuItem<int>(
                                value: c.id,
                                child: Text(
                                  '$badge • ${c.namaAkun}',
                                  style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w700, color: AppTheme.textDark),
                                ),
                              );
                            }).toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setModalState(() {
                                  selectedCredit = credits.firstWhere((c) => c.id == val);
                                });
                              }
                            },
                          ),
                        ),
                      ),
                    ] else ...[
                      // Tipe Toggle
                      Row(
                        children: [
                          Expanded(
                            child: GestureDetector(
                              onTap: () => setModalState(() => selectedType = 'pengeluaran'),
                              child: Container(
                                padding: const EdgeInsets.symmetric(vertical: 11),
                                decoration: BoxDecoration(
                                  color: selectedType == 'pengeluaran' ? AppTheme.redMain : Colors.grey.shade100,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  'Pengeluaran',
                                  style: GoogleFonts.inter(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                    color: selectedType == 'pengeluaran' ? Colors.white : AppTheme.textMuted,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: GestureDetector(
                              onTap: () => setModalState(() => selectedType = 'pemasukan'),
                              child: Container(
                                padding: const EdgeInsets.symmetric(vertical: 11),
                                decoration: BoxDecoration(
                                  color: selectedType == 'pemasukan' ? AppTheme.greenMain : Colors.grey.shade100,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  'Pemasukan',
                                  style: GoogleFonts.inter(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                    color: selectedType == 'pemasukan' ? Colors.white : AppTheme.textMuted,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 14),
                    Text('Nominal (Rp)', style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.textMuted)),
                    const SizedBox(height: 6),
                    TextField(
                      controller: amountCtrl,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.w800, color: AppTheme.textDark),
                      decoration: InputDecoration(
                        prefixText: 'Rp ',
                        filled: true,
                        fillColor: const Color(0xFFF4F7FC),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text('Tanggal', style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.textMuted)),
                    const SizedBox(height: 6),
                    InkWell(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: selectedDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2035),
                        );
                        if (picked != null) {
                          setModalState(() => selectedDate = picked);
                        }
                      },
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF4F7FC),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              AppDateFormatter.formatFull(selectedDate),
                              style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.textDark),
                            ),
                            const Icon(Icons.calendar_today_rounded, size: 18, color: AppTheme.bluePrimary),
                          ],
                        ),
                      ),
                    ),
                    if (!isCreditPayment) ...[
                      const SizedBox(height: 12),
                      Text('Kategori', style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.textMuted)),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF4F7FC),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<int>(
                            isExpanded: true,
                            value: filteredCats.any((c) => c.id == selectedCategoryId)
                                ? selectedCategoryId
                                : (filteredCats.isNotEmpty ? filteredCats.first.id : null),
                            items: filteredCats.map((CategoryModel cat) {
                              return DropdownMenuItem<int>(
                                value: cat.id,
                                child: Text(cat.name, style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600)),
                              );
                            }).toList(),
                            onChanged: (val) {
                              if (val != null) setModalState(() => selectedCategoryId = val);
                            },
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Text(
                      isCreditPayment ? 'Catatan Pembayaran' : 'Keterangan',
                      style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.textMuted),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: noteCtrl,
                      maxLines: 2,
                      style: GoogleFonts.inter(fontSize: 14, color: AppTheme.textDark),
                      decoration: InputDecoration(
                        hintText: isCreditPayment ? 'Misal: Pembayaran Tagihan Desember' : 'Catatan transaksi...',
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
                              style: OutlinedButton.styleFrom(
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              ),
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
                                final parsedAmount = double.tryParse(amountCtrl.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
                                if (parsedAmount <= 0) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('Nominal harus lebih dari 0')),
                                  );
                                  return;
                                }
                                String finalNote = noteCtrl.text.trim();
                                if (isCreditPayment && selectedCredit != null) {
                                  final label = selectedCredit!.isKartuKredit ? 'Kartu Kredit' : 'Paylater';
                                  final cleanKet = finalNote.isEmpty ? 'Pembayaran Tagihan' : finalNote;
                                  finalNote = 'Bayar $label (${selectedCredit!.namaAkun}): $cleanKet';
                                }
                                final updated = TransactionModel(
                                  id: tx.id,
                                  date: selectedDate,
                                  type: isCreditPayment ? 'pengeluaran' : selectedType,
                                  categoryId: selectedCategoryId,
                                  amount: parsedAmount,
                                  note: finalNote,
                                );
                                try {
                                  await ref.read(financialControllerProvider.notifier).updateTransaction(updated);
                                  if (ctx.mounted) Navigator.pop(ctx);
                                  if (mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('Transaksi berhasil diperbarui')),
                                    );
                                  }
                                } catch (e) {
                                  if (mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(e.toString().replaceFirst('Exception: ', '')),
                                        backgroundColor: AppTheme.redMain,
                                      ),
                                    );
                                  }
                                }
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
          },
        );
      },
    );
    amountCtrl.dispose();
    noteCtrl.dispose();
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
          style: GoogleFonts.inter(
            color: isSelected ? color : AppTheme.textMuted,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}
