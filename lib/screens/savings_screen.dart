import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/saving_model.dart';
import '../providers/financial_provider.dart';
import '../utils/app_theme.dart';
import '../utils/currency_formatter.dart';
import '../widgets/maoneart_modal.dart';
import '../widgets/saving_modals.dart';

class SavingsScreen extends ConsumerStatefulWidget {
  const SavingsScreen({super.key});

  @override
  ConsumerState<SavingsScreen> createState() => _SavingsScreenState();
}

class _SavingsScreenState extends ConsumerState<SavingsScreen> {
  String _statusFilter = 'berlangsung'; // 'berlangsung', 'tercapai', 'all'
  bool _showSearch = false;
  bool _sortByTargetDesc = false;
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
    final keys = prefs.getKeys().where((k) => k.startsWith('saving_photo_'));
    final loaded = <int, String>{};
    for (final k in keys) {
      final id = int.tryParse(k.replaceFirst('saving_photo_', ''));
      final path = prefs.getString(k);
      if (id != null && path != null && path.isNotEmpty && File(path).existsSync()) {
        loaded[id] = path;
      }
    }
    if (mounted && loaded.isNotEmpty) {
      setState(() => _photoPaths.addAll(loaded));
    }
  }

  Future<void> _pickSavingPhoto(SavingModel item) async {
    if (item.id == null) return;
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(source: ImageSource.gallery, imageQuality: 85, maxWidth: 800);
      if (picked == null) return;

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('saving_photo_${item.id}', picked.path);
      if (mounted) {
        setState(() => _photoPaths[item.id!] = picked.path);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Foto untuk "${item.name}" berhasil diperbarui!'),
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

  void _showDepositHistoryModal(BuildContext context, SavingModel saving) {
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
                        'Riwayat Setoran Tabungan',
                        style: GoogleFonts.inter(color: AppTheme.textDark, fontWeight: FontWeight.w700, fontSize: 16),
                      ),
                      Text(
                        '${saving.deposits.length} Kali',
                        style: GoogleFonts.inter(color: const Color(0xFF007AFF), fontWeight: FontWeight.w700, fontSize: 13),
                      ),
                    ],
                  ),
                  Text(
                    '${saving.name} • Target: ${saving.formattedTarget}',
                    style: GoogleFonts.inter(color: AppTheme.textMuted, fontSize: 12),
                  ),
                  const SizedBox(height: 16),
                  if (saving.deposits.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(24),
                      alignment: Alignment.center,
                      child: Text('Belum ada riwayat setoran.', style: GoogleFonts.inter(color: AppTheme.textMuted, fontSize: 13)),
                    )
                  else
                    ...saving.deposits.map((d) => Container(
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
                                    Text(d.formattedDate, style: GoogleFonts.inter(color: AppTheme.textDark, fontWeight: FontWeight.w700, fontSize: 13)),
                                    if (d.note != null && d.note!.isNotEmpty)
                                      Text(d.note!, style: GoogleFonts.inter(color: AppTheme.textMuted, fontSize: 11)),
                                  ],
                                ),
                              ),
                              Text(
                                d.formattedAmount,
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

  Future<void> _confirmDeleteSaving(BuildContext context, SavingModel item) async {
    final confirm = await MaoneArtModal.showConfirmModal(
      context: context,
      title: 'Hapus Target Tabungan?',
      message: 'Yakin ingin menghapus target "${item.name}"?',
      confirmText: 'Hapus',
      cancelText: 'Batal',
      accentColor: const Color(0xFFFF3B30),
      icon: Icons.delete_outline_rounded,
    );
    if (confirm == true && item.id != null) {
      await ref.read(financialControllerProvider.notifier).deleteSaving(item.id!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final savingsAsync = ref.watch(savingsProvider);
    final safePadding = MediaQuery.of(context).padding;
    final isLandscape = MediaQuery.of(context).orientation == Orientation.landscape;
    final bottomPadding = safePadding.bottom + (isLandscape ? 20 : 28);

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
                          'Savings & Target Goals',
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
                          'Rencanakan target impian & setor secara berkala',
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
                    onTap: () => setState(() => _sortByTargetDesc = !_sortByTargetDesc),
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

              // ==================== 2. DUAL SUMMARY CARDS ====================
              savingsAsync.when(
                data: (savings) {
                  final totalTerkumpul = savings.fold<double>(0.0, (sum, s) => sum + s.collectedAmount);
                  final totalTargetAktif = savings.where((s) => !s.isAchieved).fold<double>(0.0, (sum, s) => sum + s.targetAmount);
                  final countAktif = savings.where((s) => !s.isAchieved).length;
                  final countTercapai = savings.where((s) => s.isAchieved).length;

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: _buildDualSummaryCard(
                                title: 'SALDO TERKUMPUL',
                                amount: CurrencyFormatter.formatRupiah(totalTerkumpul),
                                subtitle: '$countTercapai Target Tercapai',
                                icon: Icons.savings_rounded,
                                accentColor: const Color(0xFF34C759),
                                bgTint: const Color(0xFFECFDF3),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _buildDualSummaryCard(
                                title: 'TOTAL TARGET AKTIF',
                                amount: CurrencyFormatter.formatRupiah(totalTargetAktif),
                                subtitle: '$countAktif Target Berjalan',
                                icon: Icons.track_changes_rounded,
                                accentColor: const Color(0xFF007AFF),
                                bgTint: const Color(0xFFEEF4FF),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // ==================== 3. FILTER PILLS + SEARCH & SORT ====================
                      Row(
                        children: [
                          Expanded(
                            child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: [
                                  _buildStatusPill('Berlangsung ($countAktif)', 'berlangsung'),
                                  const SizedBox(width: 6),
                                  _buildStatusPill('Tercapai ($countTercapai)', 'tercapai'),
                                  const SizedBox(width: 6),
                                  _buildStatusPill('Semua (${savings.length})', 'all'),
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
                            active: _sortByTargetDesc,
                            onTap: () => setState(() => _sortByTargetDesc = !_sortByTargetDesc),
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
                              hintText: 'Cari nama target tabungan...',
                              hintStyle: TextStyle(color: Color(0xFF64748B), fontSize: 12.5),
                              border: InputBorder.none,
                              icon: Icon(Icons.search_rounded, size: 18, color: Color(0xFF64748B)),
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),

                      // ==================== 4. SECTION HEADER ====================
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.list_alt_rounded, color: Color(0xFF007AFF), size: 18),
                              const SizedBox(width: 7),
                              Text(
                                'Daftar Target Impian',
                                style: GoogleFonts.inter(
                                  color: const Color(0xFF0F172A),
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                          InkWell(
                            onTap: () => AddSavingModal.show(context),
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
                                    'Buat Target',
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

                      // ==================== 5. SAVING CARDS LIST ====================
                      Builder(
                        builder: (ctx) {
                          var filtered = savings;
                          if (_statusFilter == 'berlangsung') {
                            filtered = filtered.where((s) => !s.isAchieved).toList();
                          } else if (_statusFilter == 'tercapai') {
                            filtered = filtered.where((s) => s.isAchieved).toList();
                          }

                          final q = _searchController.text.trim().toLowerCase();
                          if (q.isNotEmpty) {
                            filtered = filtered.where((s) => s.name.toLowerCase().contains(q)).toList();
                          }
                          if (_sortByTargetDesc) {
                            filtered = [...filtered]..sort((a, b) => b.targetAmount.compareTo(a.targetAmount));
                          }

                          if (filtered.isEmpty) {
                            return Container(
                              padding: const EdgeInsets.all(32),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.92),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: Colors.white, width: 1.5),
                              ),
                              alignment: Alignment.center,
                              child: Column(
                                children: [
                                  const Icon(Icons.savings_outlined, color: Color(0xFF94A3B8), size: 44),
                                  const SizedBox(height: 10),
                                  Text(
                                    'Belum ada target tabungan.',
                                    style: GoogleFonts.inter(color: const Color(0xFF64748B), fontSize: 13),
                                  ),
                                ],
                              ),
                            );
                          }

                          return ListView.separated(
                            padding: EdgeInsets.zero,
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: filtered.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 12),
                            itemBuilder: (ctx, i) => _buildSavingCardItem(context, filtered[i]),
                          );
                        },
                      ),
                      const SizedBox(height: 18),

                      // ==================== 6. BOTTOM CTA BUTTON ====================
                      Container(
                        height: 50,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                            colors: [Color(0xFF34C759), Color(0xFF24A847)],
                          ),
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF34C759).withValues(alpha: 0.28),
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: ElevatedButton.icon(
                          onPressed: () => AddSavingModal.show(context),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            shadowColor: Colors.transparent,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                          ),
                          icon: const Icon(Icons.add_rounded, size: 20),
                          label: Text(
                            'Buat Target Impian',
                            style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 14.5),
                          ),
                        ),
                      ),
                    ],
                  );
                },
                loading: () => const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator())),
                error: (_, __) => const Center(child: Text('Gagal memuat target tabungan')),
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
            decoration: BoxDecoration(color: bgTint, borderRadius: BorderRadius.circular(12)),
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
            BoxShadow(color: const Color(0xFF0F172A).withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 3)),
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
          gradient: isSelected ? const LinearGradient(colors: [Color(0xFF007AFF), Color(0xFF0055E6)]) : null,
          color: isSelected ? null : Colors.white.withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isSelected ? Colors.transparent : Colors.white, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: isSelected ? const Color(0xFF007AFF).withValues(alpha: 0.25) : const Color(0xFF0F172A).withValues(alpha: 0.04),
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

  Widget _buildSavingCardItem(BuildContext context, SavingModel item) {
    final isAchieved = item.isAchieved;
    final progressInt = (item.progressPercentage * 100).round();
    final photoPath = item.id != null ? _photoPaths[item.id!] : null;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white, width: 1.5),
        boxShadow: [
          BoxShadow(color: const Color(0xFF0F172A).withValues(alpha: 0.05), blurRadius: 18, offset: const Offset(0, 6)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GestureDetector(
                onTap: () => _pickSavingPhoto(item),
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
                          colors: [Color(0xFFD1FAE5), Color(0xFFECFDF5)],
                        ),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.white, width: 1.5),
                      ),
                      child: photoPath != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(15),
                              child: Image.file(File(photoPath), fit: BoxFit.cover),
                            )
                          : const Icon(Icons.savings_rounded, color: Color(0xFF34C759), size: 30),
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
                          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.12), blurRadius: 4)],
                        ),
                        child: const Icon(Icons.camera_alt_rounded, size: 12, color: Color(0xFF007AFF)),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFFECFDF3),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.flag_rounded, size: 12, color: Color(0xFF34C759)),
                              const SizedBox(width: 4),
                              Text(
                                'Target Impian',
                                style: GoogleFonts.inter(color: const Color(0xFF047857), fontWeight: FontWeight.w700, fontSize: 10.5),
                              ),
                            ],
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: isAchieved ? const Color(0xFFD1FAE5) : const Color(0xFFEEF4FF),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            isAchieved ? 'Tercapai' : 'Berlangsung',
                            style: GoogleFonts.inter(
                              color: isAchieved ? const Color(0xFF047857) : const Color(0xFF007AFF),
                              fontWeight: FontWeight.w700,
                              fontSize: 10.5,
                            ),
                          ),
                        ),
                        PopupMenuButton<String>(
                          padding: EdgeInsets.zero,
                          icon: const Icon(Icons.more_vert_rounded, color: Color(0xFF475569), size: 20),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          color: Colors.white,
                          onSelected: (val) {
                            if (val == 'deposit') {
                              DepositSavingModal.show(context, item);
                            } else if (val == 'log') {
                              _showDepositHistoryModal(context, item);
                            } else if (val == 'photo') {
                              _pickSavingPhoto(item);
                            } else if (val == 'delete') {
                              _confirmDeleteSaving(context, item);
                            }
                          },
                          itemBuilder: (ctx) => [
                            if (!isAchieved)
                              PopupMenuItem(
                                value: 'deposit',
                                child: Row(
                                  children: [
                                    const Icon(Icons.add_card_rounded, size: 18, color: Color(0xFF34C759)),
                                    const SizedBox(width: 10),
                                    Text('Setor Tabungan', style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 13)),
                                  ],
                                ),
                              ),
                            PopupMenuItem(
                              value: 'log',
                              child: Row(
                                children: [
                                  const Icon(Icons.history_rounded, size: 18, color: Color(0xFF475569)),
                                  const SizedBox(width: 10),
                                  Text('Log Setoran (${item.deposits.length})', style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 13)),
                                ],
                              ),
                            ),
                            PopupMenuItem(
                              value: 'photo',
                              child: Row(
                                children: [
                                  const Icon(Icons.photo_camera_rounded, size: 18, color: Color(0xFF007AFF)),
                                  const SizedBox(width: 10),
                                  Text(photoPath != null ? 'Ganti Foto' : 'Upload Foto', style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 13)),
                                ],
                              ),
                            ),
                            PopupMenuItem(
                              value: 'delete',
                              child: Row(
                                children: [
                                  const Icon(Icons.delete_outline_rounded, size: 18, color: Color(0xFFFF3B30)),
                                  const SizedBox(width: 10),
                                  Text('Hapus', style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 13, color: const Color(0xFFFF3B30))),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.name,
                      style: GoogleFonts.inter(color: const Color(0xFF0F172A), fontWeight: FontWeight.w800, fontSize: 16),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.calendar_today_rounded, size: 12, color: Color(0xFF64748B)),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            'Target: ${item.formattedDueDate}',
                            style: GoogleFonts.inter(color: const Color(0xFF475569), fontSize: 11),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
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
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Target', style: GoogleFonts.inter(color: const Color(0xFF64748B), fontSize: 10.5)),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(item.formattedTarget, style: GoogleFonts.inter(color: const Color(0xFF0F172A), fontWeight: FontWeight.w800, fontSize: 13.5)),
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
                      Text('Terkumpul ($progressInt%)', style: GoogleFonts.inter(color: const Color(0xFF64748B), fontSize: 10.5)),
                      const SizedBox(height: 2),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(item.formattedCollected, style: GoogleFonts.inter(color: const Color(0xFF34C759), fontWeight: FontWeight.w800, fontSize: 13.5)),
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
                      Text('Kurang', style: GoogleFonts.inter(color: const Color(0xFF64748B), fontSize: 10.5)),
                      const SizedBox(height: 2),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(item.formattedRemaining, style: GoogleFonts.inter(color: const Color(0xFF007AFF), fontWeight: FontWeight.w800, fontSize: 13.5)),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Stack(
            alignment: Alignment.center,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: item.progressPercentage,
                  minHeight: 14,
                  backgroundColor: const Color(0xFFE2E8F0),
                  valueColor: AlwaysStoppedAnimation<Color>(isAchieved ? const Color(0xFF34C759) : const Color(0xFF007AFF)),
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
          Row(
            children: [
              const Icon(Icons.history_rounded, size: 14, color: Color(0xFF64748B)),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  'Riwayat: ${item.deposits.length}x setoran',
                  style: GoogleFonts.inter(color: const Color(0xFF334155), fontSize: 11.5, fontWeight: FontWeight.w600),
                ),
              ),
              InkWell(
                onTap: () => isAchieved ? _showDepositHistoryModal(context, item) : DepositSavingModal.show(context, item),
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(color: const Color(0xFFEEF4FF), borderRadius: BorderRadius.circular(13)),
                  child: const Icon(Icons.chevron_right_rounded, color: Color(0xFF007AFF), size: 18),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
