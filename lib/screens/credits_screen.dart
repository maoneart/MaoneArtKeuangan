import 'dart:math' as math;
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/credit_model.dart';
import '../providers/financial_provider.dart';
import '../utils/currency_formatter.dart';
import '../widgets/ios_mesh_background.dart';
import '../widgets/maoneart_modal.dart';
import '../widgets/month_picker_modal.dart';

class CreditsScreen extends ConsumerStatefulWidget {
  const CreditsScreen({super.key});

  @override
  ConsumerState<CreditsScreen> createState() => _CreditsScreenState();
}

class _CreditsScreenState extends ConsumerState<CreditsScreen> {
  String _filterType = 'all'; // 'all', 'paylater', 'kartu_kredit'
  int _currentCardPage = 0;
  final PageController _cardPageController = PageController(viewportFraction: 0.95);

  @override
  void dispose() {
    _cardPageController.dispose();
    super.dispose();
  }

  void _selectFilter(String value) {
    setState(() {
      _filterType = value;
      _currentCardPage = 0;
    });
    if (_cardPageController.hasClients) {
      _cardPageController.jumpToPage(0);
    }
  }

  static const Color _iosBlue = Color(0xFF0066FF);
  static const Color _iosGreen = Color(0xFF10B981);
  static const Color _iosRed = Color(0xFFE11D48);
  static const Color _iosOrange = Color(0xFFF59E0B);
  static const Color _iosGroupedBg = Color(0xFFF2F5FA);

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    final bottomInset = MediaQuery.of(context).viewPadding.bottom;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 12.5),
        ),
        backgroundColor: isError ? _iosRed : const Color(0xFF1C1C1E),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        margin: EdgeInsets.fromLTRB(16, 0, 16, bottomInset + 16),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final creditsAsync = ref.watch(creditsProvider);
    final media = MediaQuery.of(context);
    final topPad = media.padding.top;
    final bottomPad = media.viewPadding.bottom > 0 ? media.viewPadding.bottom : media.padding.bottom;

    return Scaffold(
      backgroundColor: const Color(0xFFEEF4FC),
      body: IosMeshBackground(
        child: Column(
          children: [
            // Header over Bg aplikasi.png (matching Contoh kredit.png)
            Padding(
              padding: EdgeInsets.fromLTRB(16, topPad + 10, 16, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.of(context).pop(),
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.78),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 1.2),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.05),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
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
                              'Paylater & Kartu Kredit',
                              style: GoogleFonts.inter(
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFF0F172A),
                                letterSpacing: -0.4,
                                height: 1.15,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Pantau limit, pemakaian, tagihan & kenaikan limit',
                              style: GoogleFonts.inter(
                                fontSize: 11.5,
                                color: const Color(0xFF475569),
                                fontWeight: FontWeight.w600,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Baris Aksi Lega & Simetris (Mutasi Semua & Tambah Kartu)
                  Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () => _openHistorySheet(),
                          child: Container(
                            height: 42,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.88),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: Colors.white, width: 1.2),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.04),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.history_rounded, size: 17, color: Color(0xFF0F172A)),
                                const SizedBox(width: 6),
                                Text(
                                  'Mutasi Semua',
                                  style: GoogleFonts.inter(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFF0F172A),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: GestureDetector(
                          onTap: _openAddModal,
                          child: Container(
                            height: 42,
                            decoration: BoxDecoration(
                              color: _iosBlue,
                              borderRadius: BorderRadius.circular(14),
                              boxShadow: [
                                BoxShadow(
                                  color: _iosBlue.withValues(alpha: 0.28),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.add_rounded, color: Colors.white, size: 18),
                                const SizedBox(width: 5),
                                Text(
                                  'Tambah Kartu',
                                  style: GoogleFonts.inter(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  // 3 Separate Pill Tabs (Semua, Paylater, Kartu Kredit)
                  Row(
                    children: [
                      _buildPillTab('Semua', 'all'),
                      const SizedBox(width: 8),
                      _buildPillTab('Paylater', 'paylater'),
                      const SizedBox(width: 8),
                      _buildPillTab('Kartu Kredit', 'kartu_kredit'),
                    ],
                  ),
                ],
              ),
            ),

            // Body Content
            Expanded(
              child: creditsAsync.when(
                data: (allItems) {
                  final items = _filterType == 'all'
                      ? allItems
                      : allItems.where((e) => e.tipe == _filterType).toList();

                  final totalLimit = allItems.fold<double>(0.0, (sum, e) => sum + e.totalLimit);
                  final totalTerpakai = allItems.fold<double>(0.0, (sum, e) => sum + e.limitTerpakai);
                  final totalSisa = (totalLimit - totalTerpakai).clamp(0.0, double.infinity);

                  return ListView(
                    padding: EdgeInsets.fromLTRB(16, 6, 16, bottomPad + 28),
                    children: [
                      // Hero Stacked Wallet Card (100% Crisp Native Vector, Zero Pixelation)
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          // Layer 1 (Back Purple-Blue Card)
                          Positioned(
                            top: 0,
                            left: 18,
                            right: 18,
                            height: 60,
                            child: Transform.rotate(
                              angle: -0.022,
                              child: Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(22),
                                  gradient: const LinearGradient(
                                    begin: Alignment.centerLeft,
                                    end: Alignment.centerRight,
                                    colors: [Color(0xFF7C3AED), Color(0xFF3B82F6)],
                                  ),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.50),
                                    width: 1,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          // Layer 2 (Middle Gold-Orange Card)
                          Positioned(
                            top: 11,
                            left: 10,
                            right: 10,
                            height: 60,
                            child: Transform.rotate(
                              angle: 0.016,
                              child: Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(22),
                                  gradient: const LinearGradient(
                                    begin: Alignment.centerLeft,
                                    end: Alignment.centerRight,
                                    colors: [Color(0xFFFDE047), Color(0xFFF97316)],
                                  ),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.60),
                                    width: 1,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          // Layer 3 (Front Deep Navy Glass Card with Vector Wave)
                          Container(
                            margin: const EdgeInsets.only(top: 22),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(24),
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  Color(0xFF0A122A),
                                  Color(0xFF15204B),
                                  Color(0xFF28246B),
                                ],
                              ),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.35),
                                width: 1.1,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF0A122A).withValues(alpha: 0.28),
                                  blurRadius: 20,
                                  offset: const Offset(0, 10),
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(23),
                              child: Stack(
                                children: [
                                  Positioned.fill(
                                    child: CustomPaint(
                                      painter: _WalletCardWavePainter(),
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(22, 20, 22, 18),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              'TOTAL SISA LIMIT TERSEDIA',
                                              style: GoogleFonts.inter(
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w700,
                                                color: Colors.white.withValues(alpha: 0.78),
                                                letterSpacing: 0.7,
                                              ),
                                            ),
                                            Transform.rotate(
                                              angle: math.pi / 2,
                                              child: Icon(
                                                Icons.wifi_rounded,
                                                color: Colors.white.withValues(alpha: 0.85),
                                                size: 20,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          CurrencyFormatter.formatRupiah(totalSisa),
                                          style: GoogleFonts.inter(
                                            fontSize: 28,
                                            fontWeight: FontWeight.w800,
                                            color: Colors.white,
                                            letterSpacing: -0.6,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 16),
                                    Container(
                                      padding: const EdgeInsets.only(top: 12),
                                      decoration: BoxDecoration(
                                        border: Border(
                                          top: BorderSide(color: Colors.white.withValues(alpha: 0.14)),
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Row(
                                              children: [
                                                const Icon(Icons.layers_outlined, size: 18, color: Color(0xFF7DD3FC)),
                                                const SizedBox(width: 8),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment: CrossAxisAlignment.start,
                                                    children: [
                                                      Text(
                                                        'Total Limit Gabungan',
                                                        style: GoogleFonts.inter(fontSize: 10.5, color: Colors.white70),
                                                        maxLines: 1,
                                                        overflow: TextOverflow.ellipsis,
                                                      ),
                                                      const SizedBox(height: 2),
                                                      Text(
                                                        CurrencyFormatter.formatRupiah(totalLimit),
                                                        style: GoogleFonts.inter(
                                                          fontSize: 13.5,
                                                          fontWeight: FontWeight.w800,
                                                          color: const Color(0xFF7DD3FC),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          Container(
                                            width: 1,
                                            height: 30,
                                            margin: const EdgeInsets.symmetric(horizontal: 10),
                                            color: Colors.white.withValues(alpha: 0.18),
                                          ),
                                          Expanded(
                                            child: Row(
                                              children: [
                                                const Icon(Icons.account_balance_wallet_outlined, size: 18, color: Color(0xFFFDA4AF)),
                                                const SizedBox(width: 8),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment: CrossAxisAlignment.start,
                                                    children: [
                                                      Text(
                                                        'Total Terpakai (Tagihan)',
                                                        style: GoogleFonts.inter(fontSize: 10.5, color: Colors.white70),
                                                        maxLines: 1,
                                                        overflow: TextOverflow.ellipsis,
                                                      ),
                                                      const SizedBox(height: 2),
                                                      Text(
                                                        CurrencyFormatter.formatRupiah(totalTerpakai),
                                                        style: GoogleFonts.inter(
                                                          fontSize: 13.5,
                                                          fontWeight: FontWeight.w800,
                                                          color: const Color(0xFFFDA4AF),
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
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                      const SizedBox(height: 16),

                      if (items.isEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(vertical: 42, horizontal: 24),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.90),
                            borderRadius: BorderRadius.circular(22),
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
                              Container(
                                width: 58,
                                height: 58,
                                decoration: BoxDecoration(
                                  color: _iosGroupedBg,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.credit_card_outlined, size: 28, color: Color(0xFF64748B)),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'Belum Ada Kartu atau Paylater',
                                style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w700, color: const Color(0xFF0F172A)),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Tambahkan limit kartu kredit atau paylater Anda untuk memantau sisa limit & pembayaran.',
                                style: GoogleFonts.inter(fontSize: 12.5, color: const Color(0xFF64748B)),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 18),
                              CupertinoButton(
                                color: _iosBlue,
                                borderRadius: BorderRadius.circular(14),
                                padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                                onPressed: _openAddModal,
                                child: Text(
                                  'Tambah Akun',
                                  style: GoogleFonts.inter(fontSize: 13.5, fontWeight: FontWeight.w700, color: Colors.white),
                                ),
                              ),
                            ],
                          ),
                        )
                      else ...[
                        SizedBox(
                          height: 356,
                          child: PageView.builder(
                            controller: _cardPageController,
                            itemCount: items.length,
                            onPageChanged: (idx) => setState(() => _currentCardPage = idx),
                            itemBuilder: (ctx, idx) {
                              return Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 4),
                                child: SingleChildScrollView(
                                  physics: const NeverScrollableScrollPhysics(),
                                  child: _buildCreditCard(items[idx]),
                                ),
                              );
                            },
                          ),
                        ),
                        if (items.length > 1) ...[
                          const SizedBox(height: 10),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: List.generate(items.length, (i) {
                              final active = i == _currentCardPage.clamp(0, items.length - 1);
                              return AnimatedContainer(
                                duration: const Duration(milliseconds: 220),
                                margin: const EdgeInsets.symmetric(horizontal: 4),
                                width: active ? 22 : 7,
                                height: 7,
                                decoration: BoxDecoration(
                                  color: active ? _iosBlue : const Color(0xFFCBD5E1),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                              );
                            }),
                          ),
                        ],
                      ],
                    ],
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator(color: _iosBlue)),
                error: (e, _) => Center(child: Text('Gagal memuat data: $e')),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPillTab(String label, String value) {
    final active = _filterType == value;
    return Expanded(
      child: GestureDetector(
        onTap: () => _selectFilter(value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: active ? _iosBlue : Colors.white.withValues(alpha: 0.72),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: active ? _iosBlue : Colors.white,
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: active
                    ? _iosBlue.withValues(alpha: 0.24)
                    : Colors.black.withValues(alpha: 0.04),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: active ? Colors.white : const Color(0xFF334155),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCreditCard(CreditModel item) {
    final ratio = item.usageRatio;
    final pct = (ratio * 100).round();
    final barColor = pct >= 80 ? _iosRed : (pct >= 50 ? _iosOrange : _iosGreen);
    final isCc = item.isKartuKredit;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.055),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: isCc
                        ? const [Color(0xFF0052D4), Color(0xFF0072FF)]
                        : const [Color(0xFF059669), Color(0xFF10B981)],
                  ),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  isCc ? Icons.credit_card_rounded : Icons.bolt_rounded,
                  color: Colors.white,
                  size: 21,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.namaAkun,
                      style: GoogleFonts.inter(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF0F172A),
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                          decoration: BoxDecoration(
                            color: isCc ? const Color(0xFFDBEAFE) : const Color(0xFFD1FAE5),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            isCc ? 'Kartu Kredit' : 'Paylater',
                            style: GoogleFonts.inter(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: isCc ? const Color(0xFF1D4ED8) : const Color(0xFF047857),
                            ),
                          ),
                        ),
                        if (item.jatuhTempoHari > 0) ...[
                          const SizedBox(width: 8),
                          Text(
                            'Jatuh tempo tgl ${item.jatuhTempoHari}',
                            style: GoogleFonts.inter(
                              fontSize: 11.5,
                              color: const Color(0xFF64748B),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_horiz_rounded, color: Color(0xFF64748B)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                onSelected: (val) {
                  if (val == 'edit') {
                    _openEditModal(item);
                  } else if (val == 'delete') {
                    _confirmDelete(item);
                  }
                },
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        const Icon(Icons.tune_rounded, size: 17, color: _iosBlue),
                        const SizedBox(width: 8),
                        Text('Edit Akun & Limit', style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        const Icon(Icons.delete_outline_rounded, size: 17, color: _iosRed),
                        const SizedBox(width: 8),
                        Text('Hapus Akun', style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: _iosRed)),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Progress Bar
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Pemakaian Limit',
                style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: const Color(0xFF475569)),
              ),
              Text(
                '$pct%',
                style: GoogleFonts.inter(fontSize: 12.5, fontWeight: FontWeight.w800, color: barColor),
              ),
            ],
          ),
          const SizedBox(height: 7),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 8,
              backgroundColor: const Color(0xFFE2E8F0),
              valueColor: AlwaysStoppedAnimation<Color>(barColor),
            ),
          ),
          const SizedBox(height: 14),

          // 3-Column Metrics Box
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            decoration: BoxDecoration(
              color: _iosGroupedBg,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('TERPAKAI', style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.w700, color: const Color(0xFF64748B))),
                      const SizedBox(height: 3),
                      Text(
                        CurrencyFormatter.formatRupiah(item.limitTerpakai),
                        style: GoogleFonts.inter(fontSize: 12.5, fontWeight: FontWeight.w800, color: _iosRed),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('SISA LIMIT', style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.w700, color: const Color(0xFF64748B))),
                      const SizedBox(height: 3),
                      Text(
                        CurrencyFormatter.formatRupiah(item.sisaLimit),
                        style: GoogleFonts.inter(fontSize: 12.5, fontWeight: FontWeight.w800, color: _iosGreen),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('TOTAL LIMIT', style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.w700, color: const Color(0xFF64748B))),
                      const SizedBox(height: 3),
                      Text(
                        CurrencyFormatter.formatRupiah(item.totalLimit),
                        style: GoogleFonts.inter(fontSize: 12.5, fontWeight: FontWeight.w800, color: const Color(0xFF0F172A)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          if (item.keterangan != null && item.keterangan!.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              item.keterangan!,
              style: GoogleFonts.inter(fontSize: 11.5, color: const Color(0xFF64748B)),
            ),
          ],
          const SizedBox(height: 14),

          // 4 Pastel Action Tiles (matching Contoh kredit.png)
          Row(
            children: [
              Expanded(
                child: _buildActionTile(
                  label: 'Pakai',
                  icon: Icons.shopping_cart_outlined,
                  bg: const Color(0xFFFFF1F2),
                  fg: _iosRed,
                  onTap: () => _openPakaiModal(item),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildActionTile(
                  label: 'Bayar',
                  icon: Icons.check_circle_outline_rounded,
                  bg: const Color(0xFFECFDF5),
                  fg: const Color(0xFF059669),
                  onTap: item.limitTerpakai > 0 ? () => _openBayarModal(item) : null,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildActionTile(
                  label: 'Limit',
                  icon: Icons.tune_rounded,
                  bg: const Color(0xFFEFF6FF),
                  fg: _iosBlue,
                  onTap: () => _openEditModal(item),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildActionTile(
                  label: 'Riwayat',
                  icon: Icons.history_rounded,
                  bg: const Color(0xFFF1F5F9),
                  fg: const Color(0xFF1E293B),
                  onTap: () => _openHistorySheet(idKredit: item.id, title: item.namaAkun),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActionTile({
    required String label,
    required IconData icon,
    required Color bg,
    required Color fg,
    VoidCallback? onTap,
  }) {
    final disabled = onTap == null;
    return GestureDetector(
      onTap: onTap,
      child: Opacity(
        opacity: disabled ? 0.42 : 1.0,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 19, color: fg),
              const SizedBox(height: 5),
              Text(
                label,
                style: GoogleFonts.inter(fontSize: 11.5, fontWeight: FontWeight.w700, color: fg),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDelete(CreditModel item) async {
    if (item.id == null) return;
    final confirmed = await MaoneArtModal.showConfirmModal(
      context: context,
      title: 'Hapus Akun?',
      message: 'Apakah Anda yakin ingin menghapus "${item.namaAkun}" beserta seluruh riwayat mutasinya?',
      confirmText: 'Hapus',
      cancelText: 'Batal',
      isDanger: true,
      icon: Icons.delete_forever_rounded,
    );
    if (confirmed == true) {
      await ref.read(financialControllerProvider.notifier).deleteCredit(item.id!);
      _showSnack('Akun "${item.namaAkun}" berhasil dihapus');
    }
  }

  // Safe area padding for modal bottom sheets (always clear of Android navbar & keyboard)
  EdgeInsets _sheetPadding(BuildContext ctx) {
    final mq = MediaQuery.of(ctx);
    final navBarBottom = mq.viewPadding.bottom > 0 ? mq.viewPadding.bottom : mq.padding.bottom;
    return EdgeInsets.fromLTRB(20, 12, 20, mq.viewInsets.bottom + navBarBottom + 24);
  }

  Widget _sheetHandle() {
    return Center(
      child: Container(
        width: 38,
        height: 4.5,
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
          color: const Color(0xFFD1D1D6),
          borderRadius: BorderRadius.circular(99),
        ),
      ),
    );
  }

  void _openAddModal() {
    String tipe = 'paylater';
    final namaCtrl = TextEditingController();
    final limitCtrl = TextEditingController();
    final terpakaiCtrl = TextEditingController(text: '0');
    final tempoCtrl = TextEditingController();
    final ketCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => SafeArea(
          top: false,
          child: Padding(
            padding: _sheetPadding(ctx),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _sheetHandle(),
                  Text(
                    'Tambah Paylater / Kartu Kredit',
                    style: GoogleFonts.inter(fontSize: 17, fontWeight: FontWeight.w800, color: const Color(0xFF0F172A), letterSpacing: -0.3),
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    value: tipe,
                    decoration: _iosInputDeco('Jenis Akun'),
                    items: const [
                      DropdownMenuItem(value: 'paylater', child: Text('Paylater (SPayLater, GoPay Later, Kredivo)')),
                      DropdownMenuItem(value: 'kartu_kredit', child: Text('Kartu Kredit (BCA, Mandiri, BRI, dll)')),
                    ],
                    onChanged: (v) => setModalState(() => tipe = v ?? 'paylater'),
                  ),
                  const SizedBox(height: 12),
                  TextField(controller: namaCtrl, decoration: _iosInputDeco('Nama Akun / Kartu', hint: 'Contoh: SPayLater / Mandiri')),
                  const SizedBox(height: 12),
                  TextField(
                    controller: limitCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly, ThousandsSeparatorInputFormatter()],
                    decoration: _iosInputDeco('Total Limit (Rp)', hint: '5.000.000'),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: terpakaiCtrl,
                          keyboardType: TextInputType.number,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly, ThousandsSeparatorInputFormatter()],
                          decoration: _iosInputDeco('Terpakai Awal (Rp)'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: tempoCtrl,
                          keyboardType: TextInputType.number,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                          decoration: _iosInputDeco('Tgl Jatuh Tempo', hint: '1 - 31'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(controller: ketCtrl, decoration: _iosInputDeco('Catatan (Opsional)')),
                  const SizedBox(height: 20),
                  CupertinoButton(
                    color: _iosBlue,
                    borderRadius: BorderRadius.circular(14),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    onPressed: () async {
                      final nama = namaCtrl.text.trim();
                      final limit = CurrencyFormatter.parseRupiah(limitCtrl.text);
                      final terpakai = CurrencyFormatter.parseRupiah(terpakaiCtrl.text);
                      final tempo = (int.tryParse(tempoCtrl.text.trim()) ?? 0).clamp(0, 31);
                      if (nama.isEmpty || limit <= 0) {
                        _showSnack('Nama akun dan total limit wajib diisi', isError: true);
                        return;
                      }
                      if (terpakai > limit) {
                        _showSnack('Nominal terpakai awal tidak boleh melebihi total limit', isError: true);
                        return;
                      }
                      await ref.read(financialControllerProvider.notifier).addCredit(
                            CreditModel(
                              namaAkun: nama,
                              tipe: tipe,
                              totalLimit: limit,
                              limitTerpakai: terpakai,
                              jatuhTempoHari: tempo,
                              keterangan: ketCtrl.text.trim(),
                            ),
                          );
                      if (ctx.mounted) Navigator.pop(ctx);
                      _showSnack('Akun "$nama" berhasil ditambahkan');
                    },
                    child: Text('Simpan Akun', style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 14.5, color: Colors.white)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSheetCardPreview(CreditModel item) {
    final asset = item.isKartuKredit
        ? 'assets/images/kartu_kredit.png'
        : 'assets/images/kartu_paylater.png';
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 268),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: (item.isKartuKredit ? _iosBlue : const Color(0xFF7C3AED)).withValues(alpha: 0.20),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: AspectRatio(
              aspectRatio: 1.586,
              child: Image.asset(
                asset,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: item.isKartuKredit
                          ? const [Color(0xFF0052D4), Color(0xFF0072FF)]
                          : const [Color(0xFF4F46E5), Color(0xFF7C3AED)],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildQuickAmountChip({
    required String label,
    required Color accentColor,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: accentColor.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(12),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: accentColor,
            ),
          ),
        ),
      ),
    );
  }

  void _openPakaiModal(CreditModel item) {
    final jumlahCtrl = TextEditingController();
    final ketCtrl = TextEditingController();
    final tgl = DateTime.now().toIso8601String().substring(0, 10);
    final isCc = item.isKartuKredit;
    final accent = isCc ? _iosBlue : const Color(0xFF7C3AED);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => SafeArea(
        top: false,
        child: Padding(
          padding: _sheetPadding(ctx),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _sheetHandle(),
                // Header with icon, title, subtitle & close button
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Icon(
                        isCc ? Icons.credit_card_rounded : Icons.shopping_bag_outlined,
                        color: accent,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Pakai Limit',
                            style: GoogleFonts.inter(fontSize: 17, fontWeight: FontWeight.w800, color: const Color(0xFF0F172A)),
                          ),
                          Text(
                            '${isCc ? 'Kartu Kredit' : 'Paylater'} • ${item.namaAkun}',
                            style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: const Color(0xFF64748B)),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.close_rounded, color: Color(0xFF64748B)),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Card Artwork Preview
                _buildSheetCardPreview(item),
                const SizedBox(height: 14),

                // 2-Column Limit Info Pill
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                  decoration: BoxDecoration(
                    color: _iosGroupedBg,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.layers_rounded, size: 20, color: accent),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Sisa Limit Tersedia', style: GoogleFonts.inter(fontSize: 10.5, color: const Color(0xFF64748B), fontWeight: FontWeight.w600)),
                            Text(CurrencyFormatter.formatRupiah(item.sisaLimit), style: GoogleFonts.inter(fontSize: 13.5, fontWeight: FontWeight.w800, color: _iosGreen)),
                          ],
                        ),
                      ),
                      Container(width: 1, height: 28, color: Colors.black.withValues(alpha: 0.08)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Total Limit', style: GoogleFonts.inter(fontSize: 10.5, color: const Color(0xFF64748B), fontWeight: FontWeight.w600)),
                            Text(CurrencyFormatter.formatRupiah(item.totalLimit), style: GoogleFonts.inter(fontSize: 13.5, fontWeight: FontWeight.w800, color: const Color(0xFF0F172A))),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                Text('Nominal Pemakaian', style: GoogleFonts.inter(fontSize: 12.5, fontWeight: FontWeight.w700, color: const Color(0xFF0F172A))),
                const SizedBox(height: 6),
                TextField(
                  controller: jumlahCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly, ThousandsSeparatorInputFormatter()],
                  style: GoogleFonts.inter(fontSize: 22, fontWeight: FontWeight.w800, color: const Color(0xFF0F172A)),
                  decoration: InputDecoration(
                    prefixText: 'Rp ',
                    prefixStyle: GoogleFonts.inter(fontSize: 20, fontWeight: FontWeight.w800, color: const Color(0xFF0F172A)),
                    hintText: '0',
                    hintStyle: GoogleFonts.inter(fontSize: 22, fontWeight: FontWeight.w800, color: const Color(0xFF94A3B8)),
                    filled: true,
                    fillColor: _iosGroupedBg,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: accent, width: 1.5)),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: accent.withValues(alpha: 0.45), width: 1.2)),
                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: accent, width: 1.8)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  ),
                ),
                const SizedBox(height: 10),

                // Quick Amount Chips
                Row(
                  children: [
                    _buildQuickAmountChip(
                      label: '100 rb',
                      accentColor: accent,
                      onTap: () {
                        jumlahCtrl.text = CurrencyFormatter.formatThousands(100000);
                        jumlahCtrl.selection = TextSelection.collapsed(offset: jumlahCtrl.text.length);
                      },
                    ),
                    const SizedBox(width: 8),
                    _buildQuickAmountChip(
                      label: '250 rb',
                      accentColor: accent,
                      onTap: () {
                        jumlahCtrl.text = CurrencyFormatter.formatThousands(250000);
                        jumlahCtrl.selection = TextSelection.collapsed(offset: jumlahCtrl.text.length);
                      },
                    ),
                    const SizedBox(width: 8),
                    _buildQuickAmountChip(
                      label: '500 rb',
                      accentColor: accent,
                      onTap: () {
                        jumlahCtrl.text = CurrencyFormatter.formatThousands(500000);
                        jumlahCtrl.selection = TextSelection.collapsed(offset: jumlahCtrl.text.length);
                      },
                    ),
                    const SizedBox(width: 8),
                    _buildQuickAmountChip(
                      label: '1 jt',
                      accentColor: accent,
                      onTap: () {
                        jumlahCtrl.text = CurrencyFormatter.formatThousands(1000000);
                        jumlahCtrl.selection = TextSelection.collapsed(offset: jumlahCtrl.text.length);
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                Text('Keterangan (Opsional)', style: GoogleFonts.inter(fontSize: 12.5, fontWeight: FontWeight.w700, color: const Color(0xFF0F172A))),
                const SizedBox(height: 6),
                TextField(
                  controller: ketCtrl,
                  maxLength: 100,
                  decoration: _iosInputDeco('', hint: isCc ? 'Contoh: Pembelian barang / tagihan' : 'Contoh: Belanja di marketplace').copyWith(
                    prefixIcon: const Icon(Icons.description_outlined, size: 19, color: Color(0xFF64748B)),
                  ),
                ),
                const SizedBox(height: 12),

                CupertinoButton(
                  color: accent,
                  borderRadius: BorderRadius.circular(14),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  onPressed: () async {
                    final jml = CurrencyFormatter.parseRupiah(jumlahCtrl.text);
                    if (jml <= 0) {
                      _showSnack('Masukkan nominal pemakaian yang valid', isError: true);
                      return;
                    }
                    if (jml > item.sisaLimit) {
                      _showSnack('Pemakaian melebihi sisa limit tersedia', isError: true);
                      return;
                    }
                    try {
                      await ref.read(financialControllerProvider.notifier).useCreditLimit(
                            idKredit: item.id!,
                            jumlah: jml,
                            tanggal: tgl,
                            keterangan: ketCtrl.text,
                          );
                      if (ctx.mounted) Navigator.pop(ctx);
                      _showSnack('Pemakaian limit berhasil dicatat (Saldo Kas tidak berkurang)');
                    } catch (e) {
                      _showSnack(e.toString().replaceFirst('Exception: ', ''), isError: true);
                    }
                  },
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(isCc ? Icons.credit_card_rounded : Icons.shopping_cart_outlined, color: Colors.white, size: 19),
                      const SizedBox(width: 8),
                      Text('Catat Pemakaian', style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 14.5, color: Colors.white)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openBayarModal(CreditModel item) {
    final jumlahCtrl = TextEditingController(text: CurrencyFormatter.formatThousands(item.limitTerpakai));
    final ketCtrl = TextEditingController();
    final tgl = DateTime.now().toIso8601String().substring(0, 10);
    bool catatTransaksi = true;
    final isCc = item.isKartuKredit;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => SafeArea(
          top: false,
          child: Padding(
            padding: _sheetPadding(ctx),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _sheetHandle(),
                  // Header
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: _iosGreen.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: const Icon(Icons.check_circle_outline_rounded, color: Color(0xFF059669), size: 23),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Bayar Tagihan',
                              style: GoogleFonts.inter(fontSize: 17, fontWeight: FontWeight.w800, color: const Color(0xFF0F172A)),
                            ),
                            Text(
                              '${isCc ? 'Kartu Kredit' : 'Paylater'} • ${item.namaAkun}',
                              style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: const Color(0xFF64748B)),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(ctx),
                        icon: const Icon(Icons.close_rounded, color: Color(0xFF64748B)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Card Artwork Preview
                  _buildSheetCardPreview(item),
                  const SizedBox(height: 14),

                  // 2-Column Info Pill (Tagihan Terpakai & Sisa Limit)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                    decoration: BoxDecoration(
                      color: _iosGroupedBg,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.receipt_long_rounded, size: 20, color: _iosRed),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Tagihan Terpakai', style: GoogleFonts.inter(fontSize: 10.5, color: const Color(0xFF64748B), fontWeight: FontWeight.w600)),
                              Text(CurrencyFormatter.formatRupiah(item.limitTerpakai), style: GoogleFonts.inter(fontSize: 13.5, fontWeight: FontWeight.w800, color: _iosRed)),
                            ],
                          ),
                        ),
                        Container(width: 1, height: 28, color: Colors.black.withValues(alpha: 0.08)),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Sisa Limit Saat Ini', style: GoogleFonts.inter(fontSize: 10.5, color: const Color(0xFF64748B), fontWeight: FontWeight.w600)),
                              Text(CurrencyFormatter.formatRupiah(item.sisaLimit), style: GoogleFonts.inter(fontSize: 13.5, fontWeight: FontWeight.w800, color: _iosGreen)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  Text('Nominal Pembayaran', style: GoogleFonts.inter(fontSize: 12.5, fontWeight: FontWeight.w700, color: const Color(0xFF0F172A))),
                  const SizedBox(height: 6),
                  TextField(
                    controller: jumlahCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly, ThousandsSeparatorInputFormatter()],
                    style: GoogleFonts.inter(fontSize: 22, fontWeight: FontWeight.w800, color: const Color(0xFF0F172A)),
                    decoration: InputDecoration(
                      prefixText: 'Rp ',
                      prefixStyle: GoogleFonts.inter(fontSize: 20, fontWeight: FontWeight.w800, color: const Color(0xFF0F172A)),
                      hintText: '0',
                      filled: true,
                      fillColor: _iosGroupedBg,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFF059669), width: 1.5)),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: const Color(0xFF059669).withValues(alpha: 0.45), width: 1.2)),
                      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFF059669), width: 1.8)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Quick Payment Chips
                  Row(
                    children: [
                      _buildQuickAmountChip(
                        label: '100 rb',
                        accentColor: const Color(0xFF059669),
                        onTap: () {
                          final val = item.limitTerpakai < 100000 ? item.limitTerpakai : 100000.0;
                          jumlahCtrl.text = CurrencyFormatter.formatThousands(val);
                          jumlahCtrl.selection = TextSelection.collapsed(offset: jumlahCtrl.text.length);
                        },
                      ),
                      const SizedBox(width: 8),
                      _buildQuickAmountChip(
                        label: '250 rb',
                        accentColor: const Color(0xFF059669),
                        onTap: () {
                          final val = item.limitTerpakai < 250000 ? item.limitTerpakai : 250000.0;
                          jumlahCtrl.text = CurrencyFormatter.formatThousands(val);
                          jumlahCtrl.selection = TextSelection.collapsed(offset: jumlahCtrl.text.length);
                        },
                      ),
                      const SizedBox(width: 8),
                      _buildQuickAmountChip(
                        label: '500 rb',
                        accentColor: const Color(0xFF059669),
                        onTap: () {
                          final val = item.limitTerpakai < 500000 ? item.limitTerpakai : 500000.0;
                          jumlahCtrl.text = CurrencyFormatter.formatThousands(val);
                          jumlahCtrl.selection = TextSelection.collapsed(offset: jumlahCtrl.text.length);
                        },
                      ),
                      const SizedBox(width: 8),
                      _buildQuickAmountChip(
                        label: 'Lunas',
                        accentColor: const Color(0xFF059669),
                        onTap: () {
                          jumlahCtrl.text = CurrencyFormatter.formatThousands(item.limitTerpakai);
                          jumlahCtrl.selection = TextSelection.collapsed(offset: jumlahCtrl.text.length);
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  Text('Keterangan (Opsional)', style: GoogleFonts.inter(fontSize: 12.5, fontWeight: FontWeight.w700, color: const Color(0xFF0F172A))),
                  const SizedBox(height: 6),
                  TextField(
                    controller: ketCtrl,
                    maxLength: 100,
                    decoration: _iosInputDeco('', hint: 'Contoh: Cicilan bulan ini / Pelunasan').copyWith(
                      prefixIcon: const Icon(Icons.description_outlined, size: 19, color: Color(0xFF64748B)),
                    ),
                  ),
                  const SizedBox(height: 6),

                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(color: _iosGroupedBg, borderRadius: BorderRadius.circular(14)),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Potong Saldo Kas Otomatis', style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w700, color: const Color(0xFF0F172A))),
                              Text('Catat sebagai pengeluaran kas saat bayar', style: GoogleFonts.inter(fontSize: 11, color: const Color(0xFF64748B))),
                            ],
                          ),
                        ),
                        CupertinoSwitch(
                          value: catatTransaksi,
                          activeTrackColor: _iosGreen,
                          onChanged: (v) => setModalState(() => catatTransaksi = v),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  CupertinoButton(
                    color: const Color(0xFF059669),
                    borderRadius: BorderRadius.circular(14),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    onPressed: () async {
                      final jml = CurrencyFormatter.parseRupiah(jumlahCtrl.text);
                      if (jml <= 0) {
                        _showSnack('Masukkan nominal pembayaran yang valid', isError: true);
                        return;
                      }
                      try {
                        await ref.read(financialControllerProvider.notifier).payCreditBill(
                              idKredit: item.id!,
                              jumlah: jml,
                              tanggal: tgl,
                              keterangan: ketCtrl.text,
                              catatTransaksi: catatTransaksi,
                            );
                        if (ctx.mounted) Navigator.pop(ctx);
                        _showSnack('Pembayaran tagihan berhasil! Sisa limit bertambah kembali.');
                      } catch (e) {
                        _showSnack(e.toString().replaceFirst('Exception: ', ''), isError: true);
                      }
                    },
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.check_circle_outline_rounded, color: Colors.white, size: 19),
                        const SizedBox(width: 8),
                        Text('Bayar Tagihan', style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 14.5, color: Colors.white)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _openEditModal(CreditModel item) {
    String tipe = item.tipe;
    final namaCtrl = TextEditingController(text: item.namaAkun);
    final limitCtrl = TextEditingController(text: CurrencyFormatter.formatThousands(item.totalLimit));
    final tempoCtrl = TextEditingController(text: item.jatuhTempoHari > 0 ? item.jatuhTempoHari.toString() : '');
    final ketCtrl = TextEditingController(text: item.keterangan ?? '');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => SafeArea(
          top: false,
          child: Padding(
            padding: _sheetPadding(ctx),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _sheetHandle(),
                  Text('Edit Akun & Limit', style: GoogleFonts.inter(fontSize: 17, fontWeight: FontWeight.w800, color: const Color(0xFF0F172A))),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(color: _iosBlue.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(10)),
                    child: Text(
                      'Sedang terpakai: ${CurrencyFormatter.formatRupiah(item.limitTerpakai)}. Total limit baru minimal sama dengan nominal terpakai.',
                      style: GoogleFonts.inter(fontSize: 11.5, color: _iosBlue, fontWeight: FontWeight.w600),
                    ),
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    value: tipe,
                    decoration: _iosInputDeco('Jenis Akun'),
                    items: const [
                      DropdownMenuItem(value: 'paylater', child: Text('Paylater')),
                      DropdownMenuItem(value: 'kartu_kredit', child: Text('Kartu Kredit')),
                    ],
                    onChanged: (v) => setModalState(() => tipe = v ?? 'paylater'),
                  ),
                  const SizedBox(height: 12),
                  TextField(controller: namaCtrl, decoration: _iosInputDeco('Nama Akun / Kartu')),
                  const SizedBox(height: 12),
                  TextField(
                    controller: limitCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly, ThousandsSeparatorInputFormatter()],
                    decoration: _iosInputDeco('Total Limit Baru (Rp)'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: tempoCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: _iosInputDeco('Tanggal Jatuh Tempo (1-31)'),
                  ),
                  const SizedBox(height: 12),
                  TextField(controller: ketCtrl, decoration: _iosInputDeco('Catatan (Opsional)')),
                  const SizedBox(height: 20),
                  CupertinoButton(
                    color: _iosBlue,
                    borderRadius: BorderRadius.circular(14),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    onPressed: () async {
                      final nama = namaCtrl.text.trim();
                      final limitBaru = CurrencyFormatter.parseRupiah(limitCtrl.text);
                      final tempo = (int.tryParse(tempoCtrl.text.trim()) ?? 0).clamp(0, 31);
                      if (nama.isEmpty || limitBaru <= 0) {
                        _showSnack('Nama akun dan total limit wajib diisi', isError: true);
                        return;
                      }
                      try {
                        await ref.read(financialControllerProvider.notifier).updateCreditLimit(
                              idKredit: item.id!,
                              namaAkun: nama,
                              tipe: tipe,
                              totalLimitBaru: limitBaru,
                              jatuhTempoHari: tempo,
                              keterangan: ketCtrl.text,
                            );
                        if (ctx.mounted) Navigator.pop(ctx);
                        _showSnack('Akun & limit berhasil diperbarui');
                      } catch (e) {
                        _showSnack(e.toString().replaceFirst('Exception: ', ''), isError: true);
                      }
                    },
                    child: Text('Simpan Perubahan', style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 14.5, color: Colors.white)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openHistorySheet({int? idKredit, String? title}) async {
    final db = ref.read(databaseProvider);
    var allHistory = await db.getCreditHistory(idKredit: idKredit);
    if (!mounted) return;

    final nowInit = DateTime.now();
    final currentYm = '${nowInit.year}-${nowInit.month.toString().padLeft(2, '0')}';
    // Default filter: Riwayat per-kartu -> bulan ini ('YYYY-MM'), Mutasi semua kartu -> '3_bulan'
    String selectedFilter = idKredit != null ? currentYm : '3_bulan';

    List<CreditHistoryModel> applyFilter(List<CreditHistoryModel> source, String filter) {
      if (filter == 'semua' || filter == 'all') return source;
      final now = DateTime.now();
      return source.where((h) {
        final dt = DateTime.tryParse(h.tanggal);
        if (dt == null) return true;
        if (filter == 'bulan_ini') {
          return dt.year == now.year && dt.month == now.month;
        }
        if (filter == '3_bulan' || filter == '6_bulan') {
          final monthsBack = filter == '3_bulan' ? 3 : 6;
          final cutoff = DateTime(now.year, now.month - monthsBack, now.day);
          return !dt.isBefore(cutoff);
        }
        // Format 'YYYY-MM' atau 'YYYY' dari MonthPickerModal
        if (RegExp(r'^\d{4}-\d{2}$').hasMatch(filter)) {
          return h.tanggal.startsWith(filter);
        }
        if (RegExp(r'^\d{4}$').hasMatch(filter)) {
          return h.tanggal.startsWith(filter);
        }
        return true;
      }).toList();
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => StatefulBuilder(
        builder: (sheetCtx, setSheetState) {
          final history = applyFilter(allHistory, selectedFilter);
          return SafeArea(
            top: false,
            child: DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.7,
              maxChildSize: 0.92,
              minChildSize: 0.4,
              builder: (_, scrollCtrl) {
                final navBottom = MediaQuery.of(ctx).viewPadding.bottom;
                return Padding(
                  padding: EdgeInsets.fromLTRB(20, 12, 20, navBottom + 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _sheetHandle(),
                      Text(
                        title != null ? 'Riwayat • $title' : 'Mutasi Paylater & Kartu Kredit',
                        style: GoogleFonts.inter(fontSize: 17, fontWeight: FontWeight.w800, color: const Color(0xFF0F172A)),
                      ),
                      const SizedBox(height: 10),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            // Tombol Pilih Bulan spesifik (termasuk bulan-bulan sebelumnya)
                            GestureDetector(
                              onTap: () {
                                final pickerCurrent = RegExp(r'^\d{4}(-\d{2})?$').hasMatch(selectedFilter)
                                    ? selectedFilter
                                    : currentYm;
                                MonthPickerModal.show(
                                  sheetCtx,
                                  currentMonth: pickerCurrent,
                                  onMonthSelected: (picked) {
                                    setSheetState(() {
                                      selectedFilter = picked == 'all' ? 'semua' : picked;
                                    });
                                  },
                                );
                              },
                              child: Container(
                                margin: const EdgeInsets.only(right: 8),
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                                decoration: BoxDecoration(
                                  color: RegExp(r'^\d{4}(-\d{2})?$').hasMatch(selectedFilter) ? _iosBlue : _iosGroupedBg,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.calendar_month_rounded,
                                      size: 14,
                                      color: RegExp(r'^\d{4}(-\d{2})?$').hasMatch(selectedFilter)
                                          ? Colors.white
                                          : const Color(0xFF475569),
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      RegExp(r'^\d{4}(-\d{2})?$').hasMatch(selectedFilter)
                                          ? MonthPickerModal.formatPeriodLabel(selectedFilter)
                                          : 'Pilih Bulan',
                                      style: GoogleFonts.inter(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: RegExp(r'^\d{4}(-\d{2})?$').hasMatch(selectedFilter)
                                            ? Colors.white
                                            : const Color(0xFF475569),
                                      ),
                                    ),
                                    const SizedBox(width: 2),
                                    Icon(
                                      Icons.keyboard_arrow_down_rounded,
                                      size: 15,
                                      color: RegExp(r'^\d{4}(-\d{2})?$').hasMatch(selectedFilter)
                                          ? Colors.white
                                          : const Color(0xFF475569),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            for (final opt in const [
                              ('3_bulan', '3 Bulan'),
                              ('6_bulan', '6 Bulan'),
                              ('semua', 'Semua'),
                            ]) ...[
                              GestureDetector(
                                onTap: () => setSheetState(() => selectedFilter = opt.$1),
                                child: Container(
                                  margin: const EdgeInsets.only(right: 8),
                                  padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
                                  decoration: BoxDecoration(
                                    color: selectedFilter == opt.$1 ? _iosBlue : _iosGroupedBg,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    opt.$2,
                                    style: GoogleFonts.inter(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: selectedFilter == opt.$1 ? Colors.white : const Color(0xFF475569),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Expanded(
                        child: history.isEmpty
                            ? Center(
                                child: Text('Belum ada riwayat pada periode ini.', style: GoogleFonts.inter(color: const Color(0xFF64748B))),
                              )
                            : ListView.separated(
                                controller: scrollCtrl,
                                itemCount: history.length,
                                separatorBuilder: (_, __) => Divider(height: 16, color: Colors.black.withValues(alpha: 0.06)),
                                itemBuilder: (_, idx) {
                                  final h = history[idx];
                                  final isPakai = h.tipeAksi == 'pakai';
                                  final isBayar = h.tipeAksi == 'bayar';
                                  final color = isPakai ? _iosRed : (isBayar ? const Color(0xFF059669) : _iosBlue);
                                  final label = isPakai ? 'Pemakaian' : (isBayar ? 'Bayar Tagihan' : 'Edit Limit');
                                  final prefix = isPakai ? '-' : (isBayar ? '+' : '');
                                  return Row(
                                    children: [
                                      Container(
                                        width: 38,
                                        height: 38,
                                        decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(11)),
                                        child: Icon(
                                          isPakai
                                              ? Icons.shopping_cart_rounded
                                              : (isBayar ? Icons.check_circle_rounded : Icons.tune_rounded),
                                          color: color,
                                          size: 18,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              title == null && h.namaAkun != null ? '$label • ${h.namaAkun}' : label,
                                              style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w700, color: const Color(0xFF0F172A)),
                                            ),
                                            Text(
                                              '${h.tanggal}${h.keterangan != null && h.keterangan!.isNotEmpty ? ' • ${h.keterangan}' : ''}',
                                              style: GoogleFonts.inter(fontSize: 11, color: const Color(0xFF64748B)),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Text(
                                        '$prefix${CurrencyFormatter.formatRupiah(h.jumlah)}',
                                        style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w800, color: color),
                                      ),
                                      if (h.id != null) ...[
                                        const SizedBox(width: 4),
                                        IconButton(
                                          icon: const Icon(Icons.delete_outline_rounded, size: 18, color: Color(0xFF94A3B8)),
                                          padding: EdgeInsets.zero,
                                          constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                                          onPressed: () async {
                                            final ok = await MaoneArtModal.showConfirmModal(
                                              context: sheetCtx,
                                              title: 'Hapus Riwayat?',
                                              message: 'Hapus catatan riwayat $label sebesar ${CurrencyFormatter.formatRupiah(h.jumlah)}? Limit terpakai & transaksi terkait akan otomatis disesuaikan.',
                                              confirmText: 'Hapus',
                                              cancelText: 'Batal',
                                              isDanger: true,
                                            );
                                            if (ok == true) {
                                              await db.deleteCreditHistoryItem(h.id!);
                                              ref.invalidate(creditsProvider);
                                              ref.invalidate(transactionsProvider);
                                              ref.invalidate(financialSummaryProvider);
                                              final refreshed = await db.getCreditHistory(idKredit: idKredit);
                                              setSheetState(() => allHistory = refreshed);
                                            }
                                          },
                                        ),
                                      ],
                                    ],
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }

  InputDecoration _iosInputDeco(String label, {String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      labelStyle: GoogleFonts.inter(fontSize: 13, color: const Color(0xFF64748B), fontWeight: FontWeight.w500),
      filled: true,
      fillColor: _iosGroupedBg,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: _iosBlue, width: 1.5)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
    );
  }
}

class _WalletCardWavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Subtle top-right violet glow
    final glowPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0.85, -0.35),
        radius: 0.9,
        colors: [
          const Color(0xFF7C3AED).withValues(alpha: 0.42),
          const Color(0xFF7C3AED).withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), glowPaint);

    // Back wave arc (bottom-right)
    final wave1 = Path()
      ..moveTo(w * 0.62, h)
      ..quadraticBezierTo(w * 0.72, h * 0.46, w, h * 0.34)
      ..lineTo(w, h)
      ..close();

    final wave1Paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          const Color(0xFF3B82F6).withValues(alpha: 0.55),
          const Color(0xFF1D4ED8).withValues(alpha: 0.35),
        ],
      ).createShader(Rect.fromLTWH(w * 0.6, h * 0.3, w * 0.4, h * 0.7));
    canvas.drawPath(wave1, wave1Paint);

    // Crisp luminous rim on wave 1
    final rim1 = Path()
      ..moveTo(w * 0.62, h)
      ..quadraticBezierTo(w * 0.72, h * 0.46, w, h * 0.34);
    canvas.drawPath(
      rim1,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..shader = LinearGradient(
          colors: [
            Colors.white.withValues(alpha: 0.12),
            Colors.white.withValues(alpha: 0.85),
          ],
        ).createShader(Rect.fromLTWH(w * 0.62, h * 0.34, w * 0.38, h * 0.66)),
    );

    // Front wave arc (bottom-right lower)
    final wave2 = Path()
      ..moveTo(w * 0.54, h)
      ..quadraticBezierTo(w * 0.76, h * 0.66, w, h * 0.60)
      ..lineTo(w, h)
      ..close();

    final wave2Paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          const Color(0xFF60A5FA).withValues(alpha: 0.48),
          const Color(0xFF2563EB).withValues(alpha: 0.65),
        ],
      ).createShader(Rect.fromLTWH(w * 0.54, h * 0.6, w * 0.46, h * 0.4));
    canvas.drawPath(wave2, wave2Paint);

    // Crisp luminous rim on wave 2
    final rim2 = Path()
      ..moveTo(w * 0.54, h)
      ..quadraticBezierTo(w * 0.76, h * 0.66, w, h * 0.60);
    canvas.drawPath(
      rim2,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = Colors.white.withValues(alpha: 0.65),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
