import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/category_model.dart';
import '../models/transaction_model.dart';
import '../providers/financial_provider.dart';
import '../utils/app_theme.dart';
import '../utils/currency_formatter.dart';
import '../widgets/maoneart_modal.dart';
import '../widgets/date_picker_modal.dart';
import 'category_management_screen.dart';

class AddTransactionScreen extends ConsumerStatefulWidget {
  final String initialType;
  final CategoryModel? preSelectedCategory;
  final int? preSelectedCategoryId;

  const AddTransactionScreen({
    super.key,
    this.initialType = 'pengeluaran',
    this.preSelectedCategory,
    this.preSelectedCategoryId,
  });

  @override
  ConsumerState<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends ConsumerState<AddTransactionScreen> {
  late String _type;
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();
  final PageController _categoryPageController = PageController();
  DateTime _selectedDate = DateTime.now();
  int? _selectedCategoryId;
  int _categoryPage = 0;

  @override
  void initState() {
    super.initState();
    _type = widget.preSelectedCategory?.type ?? widget.initialType;
    _selectedCategoryId = widget.preSelectedCategory?.id ?? widget.preSelectedCategoryId;
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    _categoryPageController.dispose();
    super.dispose();
  }

  void _switchType(String newType) {
    if (_type == newType) return;
    setState(() {
      _type = newType;
      _selectedCategoryId = null;
      _categoryPage = 0;
    });
    if (_categoryPageController.hasClients) {
      _categoryPageController.jumpToPage(0);
    }
  }

  void _submit() async {
    final amount = CurrencyFormatter.parseRupiah(_amountController.text);
    if (amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Masukkan nominal transaksi yang valid'),
          backgroundColor: AppTheme.redMain,
        ),
      );
      return;
    }

    if (_selectedCategoryId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Silakan pilih kategori transaksi terlebih dahulu'),
          backgroundColor: AppTheme.bluePrimary,
        ),
      );
      return;
    }

    // Validasi Saldo Kas jika Pengeluaran
    if (_type == 'pengeluaran') {
      final summary = await ref.read(financialSummaryProvider.future);
      if (summary.netBalance < amount) {
        if (mounted) {
          MaoneArtModal.showAlertModal(
            context: context,
            title: 'Saldo Kas Tidak Cukup',
            message:
                'Saldo kas Anda saat ini (${CurrencyFormatter.formatRupiah(summary.netBalance)}) tidak mencupi untuk pengeluaran sebesar ${CurrencyFormatter.formatRupiah(amount)}.\n\nSilakan top up kas atau sesuaikan nominal pengeluaran.',
            accentColor: AppTheme.redMain,
            icon: Icons.warning_amber_rounded,
            buttonText: 'Mengerti',
          );
        }
        return;
      }
    }

    final tx = TransactionModel(
      amount: amount,
      type: _type,
      categoryId: _selectedCategoryId!,
      date: _selectedDate,
      note: _noteController.text.trim().isEmpty ? null : _noteController.text.trim(),
    );

    await ref.read(financialControllerProvider.notifier).addTransaction(tx);
    if (mounted) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${_type == 'pemasukan' ? 'Pemasukan (Top Up)' : 'Pengeluaran'} senilai ${CurrencyFormatter.formatRupiah(amount)} berhasil disimpan! ✨'),
          backgroundColor: _type == 'pemasukan' ? AppTheme.greenMain : AppTheme.redMain,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(categoriesProvider);
    final safePadding = MediaQuery.of(context).padding;
    final isLandscape = MediaQuery.of(context).orientation == Orientation.landscape;
    final bottomPadding = safePadding.bottom + (isLandscape ? 20 : 24);

    final isIncome = _type == 'pemasukan';
    final pageTitle = isIncome ? 'Catat Pemasukan' : 'Catat Pengeluaran';
    final pageSubtitle = isIncome ? 'Tambah transaksi pemasukan baru' : 'Tambah transaksi pengeluaran baru';
    final primaryColor = isIncome ? const Color(0xFF34C759) : const Color(0xFFFF3B30);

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
                          pageTitle,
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
                          pageSubtitle,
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
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const CategoryManagementScreen()),
                    ),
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
                      child: const Icon(Icons.tune_rounded, color: Color(0xFF2563EB), size: 20),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // ==================== 2. TAB SWITCHER (Pengeluaran vs Pemasukan) ====================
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
                        onTap: () => _switchType('pengeluaran'),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          decoration: BoxDecoration(
                            gradient: !isIncome
                                ? const LinearGradient(colors: [Color(0xFFFF3B30), Color(0xFFE02820)])
                                : null,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: !isIncome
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
                              Icon(Icons.arrow_upward_rounded, size: 15, color: !isIncome ? Colors.white : const Color(0xFF475569)),
                              const SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  'Pengeluaran (Bayar)',
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.inter(
                                    color: !isIncome ? Colors.white : const Color(0xFF475569),
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12.5,
                                  ),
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
                        onTap: () => _switchType('pemasukan'),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          decoration: BoxDecoration(
                            gradient: isIncome
                                ? const LinearGradient(colors: [Color(0xFF34C759), Color(0xFF28B446)])
                                : null,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: isIncome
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
                              Icon(Icons.arrow_downward_rounded, size: 15, color: isIncome ? Colors.white : const Color(0xFF475569)),
                              const SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  'Pemasukan (Top Up)',
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.inter(
                                    color: isIncome ? Colors.white : const Color(0xFF475569),
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12.5,
                                  ),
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

              // ==================== 3. NOMINAL INPUT CARD ====================
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.94),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white, width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF0F172A).withValues(alpha: 0.045),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: primaryColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(Icons.account_balance_wallet_outlined, color: primaryColor, size: 24),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Nominal Transaksi',
                            style: GoogleFonts.inter(
                              color: const Color(0xFF0F172A),
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              color: primaryColor.withValues(alpha: 0.06),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: primaryColor.withValues(alpha: 0.45), width: 1.4),
                            ),
                            child: Row(
                              children: [
                                Text(
                                  'Rp',
                                  style: GoogleFonts.inter(
                                    color: const Color(0xFF0F172A),
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: TextField(
                                    controller: _amountController,
                                    keyboardType: TextInputType.number,
                                    inputFormatters: [ThousandsSeparatorInputFormatter()],
                                    autofocus: true,
                                    style: GoogleFonts.inter(
                                      color: primaryColor,
                                      fontSize: 22,
                                      fontWeight: FontWeight.w900,
                                    ),
                                    decoration: const InputDecoration(
                                      border: InputBorder.none,
                                      hintText: '0',
                                      hintStyle: TextStyle(color: Color(0xFF94A3B8), fontWeight: FontWeight.w700),
                                      isDense: true,
                                      contentPadding: EdgeInsets.zero,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // ==================== 4. PILIH KATEGORI (8 PER PAGE SLIDABLE) ====================
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.grid_view_rounded, color: Color(0xFF0066FF), size: 17),
                      const SizedBox(width: 7),
                      Text(
                        'Pilih Kategori (${isIncome ? 'Pemasukan' : 'Pengeluaran'})',
                        style: GoogleFonts.inter(
                          color: const Color(0xFF0F172A),
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  InkWell(
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const CategoryManagementScreen()),
                    ),
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE0EDFF),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.add_rounded, size: 14, color: Color(0xFF0066FF)),
                          const SizedBox(width: 3),
                          Text(
                            'Kelola',
                            style: GoogleFonts.inter(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF0066FF),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              categoriesAsync.when(
                data: (cats) {
                  final filtered = cats.where((c) => c.type == _type).toList()
                    ..sort((a, b) => (a.id ?? 999).compareTo(b.id ?? 999));
                  if (filtered.isEmpty) {
                    return Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: Colors.white, width: 1.5),
                      ),
                      child: Center(
                        child: Text(
                          'Belum ada kategori ${_type == 'pemasukan' ? 'pemasukan' : 'pengeluaran'}',
                          style: GoogleFonts.inter(color: const Color(0xFF64748B), fontSize: 12.5),
                        ),
                      ),
                    );
                  }

                  // Bagi menjadi halaman isi 8 card (4 kolom × 2 baris) dengan geser kanan
                  final pages = <List<CategoryModel>>[];
                  for (var i = 0; i < filtered.length; i += 8) {
                    pages.add(filtered.sublist(i, min(i + 8, filtered.length)));
                  }

                  final safePage = _categoryPage.clamp(0, pages.length - 1);
                  final screenWidth = MediaQuery.of(context).size.width - 32;
                  final tileWidth = (screenWidth - 24) / 4;
                  final tileHeight = tileWidth / 0.88;
                  final rowsCount = pages[safePage].length > 4 ? 2 : 1;
                  final pageHeight = (tileHeight * rowsCount) + (rowsCount == 2 ? 10 : 0) + 4;

                  return Column(
                    children: [
                      SizedBox(
                        height: isLandscape ? 190 : pageHeight,
                        child: PageView.builder(
                          controller: _categoryPageController,
                          itemCount: pages.length,
                          onPageChanged: (idx) => setState(() => _categoryPage = idx),
                          itemBuilder: (ctx, pageIdx) {
                            final pageCats = pages[pageIdx];
                            return GridView.builder(
                              padding: EdgeInsets.zero,
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: pageCats.length,
                              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 4,
                                crossAxisSpacing: 8,
                                mainAxisSpacing: 10,
                                childAspectRatio: 0.88,
                              ),
                              itemBuilder: (ctx, i) {
                                final cat = pageCats[i];
                                final isSelected = _selectedCategoryId == cat.id;

                                return GestureDetector(
                                  onTap: () => setState(() => _selectedCategoryId = cat.id),
                                  child: Stack(
                                    clipBehavior: Clip.none,
                                    children: [
                                      AnimatedContainer(
                                        duration: const Duration(milliseconds: 180),
                                        width: double.infinity,
                                        height: double.infinity,
                                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                                        decoration: BoxDecoration(
                                          color: isSelected
                                              ? cat.color.withValues(alpha: 0.10)
                                              : Colors.white.withValues(alpha: 0.94),
                                          borderRadius: BorderRadius.circular(16),
                                          border: Border.all(
                                            color: isSelected ? cat.color : Colors.white,
                                            width: isSelected ? 1.6 : 1.4,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: isSelected
                                                  ? cat.color.withValues(alpha: 0.16)
                                                  : const Color(0xFF0F172A).withValues(alpha: 0.045),
                                              blurRadius: 12,
                                              offset: const Offset(0, 4),
                                            ),
                                          ],
                                        ),
                                        child: Column(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            Container(
                                              width: 38,
                                              height: 38,
                                              decoration: BoxDecoration(
                                                color: cat.color.withValues(alpha: 0.14),
                                                borderRadius: BorderRadius.circular(12),
                                              ),
                                              child: Icon(cat.iconData, color: cat.color, size: 20),
                                            ),
                                            const SizedBox(height: 6),
                                            Text(
                                              cat.name,
                                              textAlign: TextAlign.center,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: GoogleFonts.inter(
                                                fontSize: 9.8,
                                                letterSpacing: -0.2,
                                                height: 1.15,
                                                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                                                color: const Color(0xFF1E293B),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (isSelected)
                                        Positioned(
                                          top: 5,
                                          right: 5,
                                          child: Icon(
                                            Icons.check_circle_rounded,
                                            color: cat.color,
                                            size: 16,
                                          ),
                                        ),
                                    ],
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
                                color: active ? const Color(0xFF0066FF) : const Color(0xFFCBD5E1),
                                borderRadius: BorderRadius.circular(4),
                              ),
                            );
                          }),
                        ),
                      ],
                    ],
                  );
                },
                loading: () => const Center(child: Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator())),
                error: (_, __) => const Text('Gagal memuat kategori'),
              ),
              const SizedBox(height: 16),

              // ==================== 5. TANGGAL & KETERANGAN ====================
              Row(
                children: [
                  const Icon(Icons.calendar_today_rounded, color: Color(0xFF0066FF), size: 16),
                  const SizedBox(width: 7),
                  Text(
                    'Tanggal & Keterangan',
                    style: GoogleFonts.inter(
                      color: const Color(0xFF0F172A),
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.94),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white, width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF0F172A).withValues(alpha: 0.045),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    InkWell(
                      onTap: () async {
                        final picked = await DatePickerModal.show(
                          context,
                          initialDate: _selectedDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2035),
                        );
                        if (picked != null) {
                          setState(() => _selectedDate = picked);
                        }
                      },
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFF),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.calendar_today_rounded, color: Color(0xFF0066FF), size: 17),
                                const SizedBox(width: 10),
                                Text(
                                  AppDateFormatter.formatFull(_selectedDate),
                                  style: GoogleFonts.inter(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                    color: const Color(0xFF0F172A),
                                  ),
                                ),
                              ],
                            ),
                            const Icon(Icons.chevron_right_rounded, color: Color(0xFF64748B), size: 18),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _noteController,
                      style: GoogleFonts.inter(color: const Color(0xFF0F172A), fontSize: 13),
                      decoration: InputDecoration(
                        hintText: 'Keterangan (opsional)...',
                        hintStyle: const TextStyle(color: Color(0xFF64748B), fontSize: 12.5),
                        filled: true,
                        fillColor: const Color(0xFFF8FAFF),
                        prefixIcon: const Icon(Icons.edit_outlined, color: Color(0xFF64748B), size: 19),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // ==================== 6. TOMBOL SIMPAN UTAMA ====================
              Container(
                height: 52,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: isIncome
                        ? const [Color(0xFF34C759), Color(0xFF28B446)]
                        : const [Color(0xFF007AFF), Color(0xFF0055E6)],
                  ),
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: (isIncome ? const Color(0xFF34C759) : const Color(0xFF007AFF)).withValues(alpha: 0.30),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: ElevatedButton.icon(
                  onPressed: _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                  ),
                  icon: const Icon(Icons.check_circle_rounded, size: 20),
                  label: Text(
                    isIncome ? 'Simpan Pemasukan' : 'Simpan Pengeluaran',
                    style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 14.5),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
