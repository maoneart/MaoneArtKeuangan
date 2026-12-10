import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/credit_model.dart';
import '../providers/financial_provider.dart';
import '../utils/currency_formatter.dart';
import '../widgets/ios_mesh_background.dart';
import '../widgets/maoneart_modal.dart';

class CreditsScreen extends ConsumerStatefulWidget {
  const CreditsScreen({super.key});

  @override
  ConsumerState<CreditsScreen> createState() => _CreditsScreenState();
}

class _CreditsScreenState extends ConsumerState<CreditsScreen> {
  String _filterType = 'all'; // 'all', 'paylater', 'kartu_kredit'

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 12)),
        backgroundColor: isError ? const Color(0xFFE11D48) : const Color(0xFF059669),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 20),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final creditsAsync = ref.watch(creditsProvider);
    final safePadding = MediaQuery.of(context).padding;

    return Scaffold(
      backgroundColor: const Color(0xFFF3F6FC),
      body: IosMeshBackground(
        child: Column(
          children: [
            // Header
            Container(
              padding: EdgeInsets.fromLTRB(16, safePadding.top + 10, 16, 14),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.88),
                border: Border(bottom: BorderSide(color: const Color(0xFFE2E8F0).withValues(alpha: 0.7))),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      InkWell(
                        onTap: () => Navigator.of(context).pop(),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.chevron_left_rounded, color: Color(0xFF0F172A)),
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
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFF0F172A),
                                letterSpacing: -0.3,
                              ),
                            ),
                            Text(
                              'Pantau limit, pemakaian, tagihan & kenaikan limit',
                              style: GoogleFonts.inter(
                                fontSize: 11.5,
                                color: const Color(0xFF64748B),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      InkWell(
                        onTap: () => _openHistorySheet(),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.history_rounded, size: 16, color: Color(0xFF0F172A)),
                              const SizedBox(width: 4),
                              Text(
                                'Mutasi',
                                style: GoogleFonts.inter(fontSize: 11.5, fontWeight: FontWeight.w700, color: const Color(0xFF0F172A)),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      InkWell(
                        onTap: _openAddModal,
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: const Color(0xFF0066FF),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.add_rounded, color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Filter Chips
                  Row(
                    children: [
                      _buildFilterChip('Semua', 'all'),
                      const SizedBox(width: 8),
                      _buildFilterChip('Paylater', 'paylater'),
                      const SizedBox(width: 8),
                      _buildFilterChip('Kartu Kredit', 'kartu_kredit'),
                    ],
                  ),
                ],
              ),
            ),

            // Body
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
                    padding: EdgeInsets.fromLTRB(16, 16, 16, safePadding.bottom + 24),
                    children: [
                      // Summary Card
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF0F172A).withValues(alpha: 0.18),
                              blurRadius: 16,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'TOTAL SISA LIMIT TERSEDIA',
                              style: GoogleFonts.inter(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: Colors.white.withValues(alpha: 0.68),
                                letterSpacing: 0.6,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              CurrencyFormatter.formatRupiah(totalSisa),
                              style: GoogleFonts.inter(
                                fontSize: 26,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                letterSpacing: -0.5,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Container(
                              padding: const EdgeInsets.only(top: 12),
                              decoration: BoxDecoration(
                                border: Border(top: BorderSide(color: Colors.white.withValues(alpha: 0.12))),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text('Total Limit Gabungan', style: GoogleFonts.inter(fontSize: 11, color: Colors.white60)),
                                        const SizedBox(height: 2),
                                        Text(
                                          CurrencyFormatter.formatRupiah(totalLimit),
                                          style: GoogleFonts.inter(fontSize: 13.5, fontWeight: FontWeight.w800, color: const Color(0xFF93C5FD)),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text('Total Terpakai (Tagihan)', style: GoogleFonts.inter(fontSize: 11, color: Colors.white60)),
                                        const SizedBox(height: 2),
                                        Text(
                                          CurrencyFormatter.formatRupiah(totalTerpakai),
                                          style: GoogleFonts.inter(fontSize: 13.5, fontWeight: FontWeight.w800, color: const Color(0xFFFCA5A5)),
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

                      if (items.isEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          child: Column(
                            children: [
                              const Icon(Icons.credit_card_outlined, size: 46, color: Color(0xFF94A3B8)),
                              const SizedBox(height: 10),
                              Text(
                                'Belum ada akun Paylater atau Kartu Kredit',
                                style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w700, color: const Color(0xFF334155)),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Tambahkan limit kartu kredit atau paylater untuk mulai memantau pemakaian dan pembayaran.',
                                style: GoogleFonts.inter(fontSize: 12, color: const Color(0xFF64748B)),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 16),
                              ElevatedButton.icon(
                                onPressed: _openAddModal,
                                icon: const Icon(Icons.add_rounded, size: 18),
                                label: const Text('Tambah Akun'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF0066FF),
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        ...items.map((item) => _buildCreditCard(item)),
                    ],
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(child: Text('Gagal memuat data: $e')),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, String value) {
    final active = _filterType == value;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _filterType = value),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: active ? const Color(0xFF0066FF) : const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(10),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: active ? Colors.white : const Color(0xFF475569),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCreditCard(CreditModel item) {
    final ratio = item.usageRatio;
    final pct = (ratio * 100).round();
    final barColor = pct >= 80
        ? const Color(0xFFE11D48)
        : (pct >= 50 ? const Color(0xFFD97706) : const Color(0xFF059669));
    final isCc = item.isKartuKredit;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.04),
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
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: isCc ? const Color(0xFFEFF6FF) : const Color(0xFFECFDF5),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  isCc ? Icons.credit_card_rounded : Icons.bolt_rounded,
                  color: isCc ? const Color(0xFF0066FF) : const Color(0xFF059669),
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.namaAkun,
                      style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w800, color: const Color(0xFF0F172A)),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: isCc ? const Color(0xFFDBEAFE) : const Color(0xFFD1FAE5),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            isCc ? 'Kartu Kredit' : 'Paylater',
                            style: GoogleFonts.inter(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: isCc ? const Color(0xFF1D4ED8) : const Color(0xFF047857),
                            ),
                          ),
                        ),
                        if (item.jatuhTempoHari > 0) ...[
                          const SizedBox(width: 8),
                          Text(
                            'Jatuh tempo tgl ${item.jatuhTempoHari}',
                            style: GoogleFonts.inter(fontSize: 11, color: const Color(0xFF64748B), fontWeight: FontWeight.w600),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => _confirmDelete(item),
                icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFFE11D48), size: 20),
                tooltip: 'Hapus',
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Pemakaian Limit', style: GoogleFonts.inter(fontSize: 11.5, fontWeight: FontWeight.w600, color: const Color(0xFF64748B))),
              Text('$pct%', style: GoogleFonts.inter(fontSize: 11.5, fontWeight: FontWeight.w800, color: barColor)),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 8,
              backgroundColor: const Color(0xFFF1F5F9),
              valueColor: AlwaysStoppedAnimation<Color>(barColor),
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('TERPAKAI', style: GoogleFonts.inter(fontSize: 9.5, fontWeight: FontWeight.w700, color: const Color(0xFF64748B))),
                      const SizedBox(height: 2),
                      Text(
                        CurrencyFormatter.formatRupiah(item.limitTerpakai),
                        style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w800, color: const Color(0xFFE11D48)),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('SISA LIMIT', style: GoogleFonts.inter(fontSize: 9.5, fontWeight: FontWeight.w700, color: const Color(0xFF64748B))),
                      const SizedBox(height: 2),
                      Text(
                        CurrencyFormatter.formatRupiah(item.sisaLimit),
                        style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w800, color: const Color(0xFF059669)),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('TOTAL LIMIT', style: GoogleFonts.inter(fontSize: 9.5, fontWeight: FontWeight.w700, color: const Color(0xFF64748B))),
                      const SizedBox(height: 2),
                      Text(
                        CurrencyFormatter.formatRupiah(item.totalLimit),
                        style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w800, color: const Color(0xFF0F172A)),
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
          Row(
            children: [
              Expanded(
                child: _buildActionBtn(
                  label: 'Pakai',
                  icon: Icons.shopping_cart_checkout_rounded,
                  bg: const Color(0xFFFFF1F2),
                  fg: const Color(0xFFE11D48),
                  onTap: () => _openPakaiModal(item),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _buildActionBtn(
                  label: 'Bayar',
                  icon: Icons.check_circle_outline_rounded,
                  bg: const Color(0xFFECFDF5),
                  fg: const Color(0xFF059669),
                  onTap: item.limitTerpakai > 0 ? () => _openBayarModal(item) : null,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _buildActionBtn(
                  label: 'Limit',
                  icon: Icons.tune_rounded,
                  bg: const Color(0xFFEFF6FF),
                  fg: const Color(0xFF0066FF),
                  onTap: () => _openEditModal(item),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _buildActionBtn(
                  label: 'Riwayat',
                  icon: Icons.history_rounded,
                  bg: const Color(0xFFF1F5F9),
                  fg: const Color(0xFF334155),
                  onTap: () => _openHistorySheet(idKredit: item.id, title: item.namaAkun),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActionBtn({
    required String label,
    required IconData icon,
    required Color bg,
    required Color fg,
    VoidCallback? onTap,
  }) {
    final disabled = onTap == null;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Opacity(
        opacity: disabled ? 0.45 : 1.0,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 14, color: fg),
              const SizedBox(width: 4),
              Text(
                label,
                style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w700, color: fg),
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
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(width: 40, height: 4, decoration: BoxDecoration(color: const Color(0xFFCBD5E1), borderRadius: BorderRadius.circular(99))),
                ),
                const SizedBox(height: 14),
                Text('Tambah Paylater / Kartu Kredit', style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w800)),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  value: tipe,
                  decoration: _inputDeco('Jenis Akun'),
                  items: const [
                    DropdownMenuItem(value: 'paylater', child: Text('Paylater (SPayLater, GoPay Later, Kredivo)')),
                    DropdownMenuItem(value: 'kartu_kredit', child: Text('Kartu Kredit (BCA, Mandiri, BRI, dll)')),
                  ],
                  onChanged: (v) => setModalState(() => tipe = v ?? 'paylater'),
                ),
                const SizedBox(height: 12),
                TextField(controller: namaCtrl, decoration: _inputDeco('Nama Akun / Kartu', hint: 'Contoh: SPayLater / BCA Visa')),
                const SizedBox(height: 12),
                TextField(
                  controller: limitCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly, ThousandsSeparatorInputFormatter()],
                  decoration: _inputDeco('Total Limit (Rp)', hint: '5.000.000'),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: terpakaiCtrl,
                        keyboardType: TextInputType.number,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly, ThousandsSeparatorInputFormatter()],
                        decoration: _inputDeco('Terpakai Awal (Rp)'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: tempoCtrl,
                        keyboardType: TextInputType.number,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        decoration: _inputDeco('Tgl Jatuh Tempo', hint: '1 - 31'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(controller: ketCtrl, decoration: _inputDeco('Catatan (Opsional)')),
                const SizedBox(height: 18),
                ElevatedButton(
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
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0066FF),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: Text('Simpan Akun', style: GoogleFonts.inter(fontWeight: FontWeight.w700)),
                ),
              ],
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

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: const Color(0xFFCBD5E1), borderRadius: BorderRadius.circular(99)))),
              const SizedBox(height: 14),
              Text('Pakai Limit • ${item.namaAkun}', style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text(
                'Sisa limit tersedia: ${CurrencyFormatter.formatRupiah(item.sisaLimit)} (Saldo Kas tidak berkurang)',
                style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: const Color(0xFF059669)),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: jumlahCtrl,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly, ThousandsSeparatorInputFormatter()],
                decoration: _inputDeco('Nominal Pemakaian (Rp)', hint: '0'),
              ),
              const SizedBox(height: 12),
              TextField(controller: ketCtrl, decoration: _inputDeco('Keterangan', hint: 'Contoh: Belanja / Tiket')),
              const SizedBox(height: 18),
              ElevatedButton(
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
                    _showSnack('Pemakaian limit berhasil dicatat');
                  } catch (e) {
                    _showSnack(e.toString().replaceFirst('Exception: ', ''), isError: true);
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFE11D48),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: Text('Catat Pemakaian', style: GoogleFonts.inter(fontWeight: FontWeight.w700)),
              ),
            ],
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

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: const Color(0xFFCBD5E1), borderRadius: BorderRadius.circular(99)))),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text('Bayar • ${item.namaAkun}', style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w800)),
                    ),
                    TextButton(
                      onPressed: () => jumlahCtrl.text = CurrencyFormatter.formatThousands(item.limitTerpakai),
                      child: Text('Bayar Lunas', style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 12)),
                    ),
                  ],
                ),
                Text(
                  'Tagihan terpakai saat ini: ${CurrencyFormatter.formatRupiah(item.limitTerpakai)}',
                  style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: const Color(0xFFE11D48)),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: jumlahCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly, ThousandsSeparatorInputFormatter()],
                  decoration: _inputDeco('Nominal Pembayaran (Rp)'),
                ),
                const SizedBox(height: 12),
                TextField(controller: ketCtrl, decoration: _inputDeco('Keterangan', hint: 'Contoh: Cicilan / Pelunasan')),
                const SizedBox(height: 10),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: catatTransaksi,
                  onChanged: (v) => setModalState(() => catatTransaksi = v),
                  title: Text('Potong Saldo Kas Otomatis', style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w700)),
                  subtitle: Text('Catat sebagai pengeluaran kas saat membayar tagihan', style: GoogleFonts.inter(fontSize: 11, color: const Color(0xFF64748B))),
                ),
                const SizedBox(height: 12),
                ElevatedButton(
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
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF059669),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: Text('Bayar Tagihan', style: GoogleFonts.inter(fontWeight: FontWeight.w700)),
                ),
              ],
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
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: const Color(0xFFCBD5E1), borderRadius: BorderRadius.circular(99)))),
                const SizedBox(height: 14),
                Text('Edit Akun & Limit', style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                Text(
                  'Sedang terpakai: ${CurrencyFormatter.formatRupiah(item.limitTerpakai)}. Total limit baru tidak boleh lebih kecil dari nominal terpakai.',
                  style: GoogleFonts.inter(fontSize: 11.5, color: const Color(0xFF1D4ED8), fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  value: tipe,
                  decoration: _inputDeco('Jenis Akun'),
                  items: const [
                    DropdownMenuItem(value: 'paylater', child: Text('Paylater')),
                    DropdownMenuItem(value: 'kartu_kredit', child: Text('Kartu Kredit')),
                  ],
                  onChanged: (v) => setModalState(() => tipe = v ?? 'paylater'),
                ),
                const SizedBox(height: 12),
                TextField(controller: namaCtrl, decoration: _inputDeco('Nama Akun / Kartu')),
                const SizedBox(height: 12),
                TextField(
                  controller: limitCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly, ThousandsSeparatorInputFormatter()],
                  decoration: _inputDeco('Total Limit Baru (Rp)'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: tempoCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: _inputDeco('Tanggal Jatuh Tempo (1-31)'),
                ),
                const SizedBox(height: 12),
                TextField(controller: ketCtrl, decoration: _inputDeco('Catatan (Opsional)')),
                const SizedBox(height: 18),
                ElevatedButton(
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
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0066FF),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: Text('Simpan Perubahan', style: GoogleFonts.inter(fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openHistorySheet({int? idKredit, String? title}) async {
    final db = ref.read(databaseProvider);
    final history = await db.getCreditHistory(idKredit: idKredit);
    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.65,
        maxChildSize: 0.9,
        minChildSize: 0.4,
        builder: (_, scrollCtrl) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: const Color(0xFFCBD5E1), borderRadius: BorderRadius.circular(99)))),
              const SizedBox(height: 14),
              Text(
                title != null ? 'Riwayat • $title' : 'Mutasi Paylater & Kartu Kredit',
                style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: history.isEmpty
                    ? Center(
                        child: Text('Belum ada riwayat mutasi.', style: GoogleFonts.inter(color: const Color(0xFF64748B))),
                      )
                    : ListView.separated(
                        controller: scrollCtrl,
                        itemCount: history.length,
                        separatorBuilder: (_, __) => const Divider(height: 14),
                        itemBuilder: (_, idx) {
                          final h = history[idx];
                          final isPakai = h.tipeAksi == 'pakai';
                          final isBayar = h.tipeAksi == 'bayar';
                          final color = isPakai
                              ? const Color(0xFFE11D48)
                              : (isBayar ? const Color(0xFF059669) : const Color(0xFF0066FF));
                          final label = isPakai ? 'Pemakaian' : (isBayar ? 'Bayar Tagihan' : 'Edit Limit');
                          final prefix = isPakai ? '-' : (isBayar ? '+' : '');
                          return Row(
                            children: [
                              Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
                                child: Icon(
                                  isPakai ? Icons.shopping_cart_checkout_rounded : (isBayar ? Icons.check_circle_rounded : Icons.tune_rounded),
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
                                      style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w700),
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
                            ],
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDeco(String label, {String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      filled: true,
      fillColor: const Color(0xFFF8FAFC),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF0066FF), width: 1.5)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    );
  }
}
