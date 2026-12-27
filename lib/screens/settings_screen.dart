import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../widgets/ios_mesh_background.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../providers/financial_provider.dart';
import '../services/biometric_service.dart';
import '../utils/app_theme.dart';
import '../widgets/glass_card.dart';
import 'api_key_tutorial_screen.dart';
import 'onboarding_screen.dart';
import 'about_screen.dart';
import '../services/phpmyadmin_service.dart';
import '../services/gemini_service.dart';
import '../services/auth_service.dart';
import '../widgets/maoneart_modal.dart';
import 'login_screen.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final TextEditingController _apiKeyController = TextEditingController();
  final TextEditingController _serverUrlController = TextEditingController();
  bool _obscureKey = true;
  bool _isInitialized = false;

  String _serverStatus = 'idle'; // 'idle', 'checking', 'connected', 'error'
  String _serverStatusMessage = '';
  Map<String, dynamic>? _serverCounts;
  bool _isSyncing = false;
  bool _biometricEnabled = false;

  @override
  void initState() {
    super.initState();
    _initServerUrl();
    BiometricService.isEnabled().then((val) {
      if (mounted) setState(() => _biometricEnabled = val);
    });
  }

  Future<void> _toggleBiometric(bool value) async {
    if (value) {
      final supported = await BiometricService.isDeviceSupported();
      if (!supported) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Perangkat belum mengaktifkan Sidik Jari / Kunci Layar'),
              backgroundColor: Color(0xFFE11D48),
            ),
          );
        }
        return;
      }
      final ok = await BiometricService.authenticate(
        reason: 'Verifikasi untuk mengaktifkan Kunci Aplikasi',
      );
      if (!ok) return;
    }
    await BiometricService.setEnabled(value);
    if (mounted) {
      setState(() => _biometricEnabled = value);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(value ? 'Kunci Aplikasi Biometrik diaktifkan' : 'Kunci Aplikasi Biometrik dinonaktifkan'),
        ),
      );
    }
  }

  void _initServerUrl() async {
    final url = await PhpMyAdminService.getServerUrl();
    _serverUrlController.text = url;
    _checkServer();

    // Load Gemini API Key hanya dari penyimpanan lokal HP (privat)
    final localKey = await GeminiService.getApiKey();
    if (localKey != null && localKey.isNotEmpty && mounted) {
      ref.read(geminiApiKeyProvider.notifier).setKey(localKey);
      _apiKeyController.text = localKey;
    }
  }

  void _checkServer([void Function(void Function())? setModalState]) async {
    final url = _serverUrlController.text.trim();
    if (url.isNotEmpty) {
      await PhpMyAdminService.saveServerUrl(url);
    }

    setState(() {
      _serverStatus = 'checking';
      _serverStatusMessage = 'Menghubungi cloud server...';
    });
    setModalState?.call(() {});

    final res = await PhpMyAdminService.checkStatus(url.isNotEmpty ? url : null);
    if (!mounted) return;

    setState(() {
      if (res['status'] == 'connected') {
        _serverStatus = 'connected';
        _serverStatusMessage = 'Terhubung ke cloud server';
        _serverCounts = res['counts'] as Map<String, dynamic>?;
      } else {
        _serverStatus = 'error';
        _serverStatusMessage = res['message'] ?? 'Cloud server offline';
        _serverCounts = null;
      }
    });
    setModalState?.call(() {});
  }

  void _saveServerUrl([void Function(void Function())? setModalState]) async {
    final url = _serverUrlController.text.trim();
    if (url.isNotEmpty) {
      await PhpMyAdminService.saveServerUrl(url);
      _checkServer(setModalState);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Alamat server berhasil disimpan!')),
        );
      }
    }
  }

  void _syncData() async {
    setState(() => _isSyncing = true);
    final res = await ref.read(financialControllerProvider.notifier).syncWithPhpMyAdmin();
    if (!mounted) return;
    setState(() => _isSyncing = false);

    if (res['status'] == 'success') {
      final restored = res['restored_to_local'] as Map<String, dynamic>? ?? {};
      final pushed = res['pushed_new'] as Map<String, dynamic>? ?? {};
      MaoneArtModal.showAlertModal(
        context: context,
        title: 'Sinkronisasi Berhasil! 🎉',
        message: 'Catatan kas berhasil disinkronkan dengan cloud server:\n\n'
            '• Data Baru Terkirim: ${pushed['transactions'] ?? 0} transaksi, ${pushed['debts'] ?? 0} hutang, ${pushed['savings'] ?? 0} tabungan\n'
            '• Data Diperbarui: ${restored['transactions'] ?? 0} transaksi, ${restored['debts'] ?? 0} hutang, ${restored['savings'] ?? 0} tabungan\n\n'
            'Data kas Anda aman tersimpan dan selalu terhubung secara real-time!',
        accentColor: AppTheme.greenMain,
        icon: Icons.cloud_done_rounded,
        buttonText: 'Mantap',
      );
      _checkServer();
    } else {
      MaoneArtModal.showAlertModal(
        context: context,
        title: 'Gagal Sinkronisasi',
        message: 'Keterangan: ${res['message']}\n\nPastikan koneksi internet Anda aktif.',
        accentColor: AppTheme.redMain,
        icon: Icons.error_outline_rounded,
        buttonText: 'Tutup',
      );
    }
  }

  @override
  void dispose() {
    _apiKeyController.dispose();
    _serverUrlController.dispose();
    super.dispose();
  }

  void _saveApiKey() async {
    final key = _apiKeyController.text.trim();
    final user = await AuthService.getCurrentUser();
    final uid = user?['id'] as int? ?? 0;

    if (key.isEmpty) {
      await ref.read(geminiApiKeyProvider.notifier).removeKey();
      if (uid > 0) {
        PhpMyAdminService.saveGeminiApiKeyForUser(uid, '').ignore();
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gemini API Key telah dihapus.')),
        );
      }
      return;
    }

    await ref.read(geminiApiKeyProvider.notifier).setKey(key);
    if (uid > 0) {
      PhpMyAdminService.saveGeminiApiKeyForUser(uid, key).ignore();
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gemini API Key berhasil disimpan ke akun Anda! ✨'),
          backgroundColor: AppTheme.greenMain,
        ),
      );
    }
  }

  // ==================== MODAL 1: PENGATURAN GEMINI API ====================
  void _showGeminiSettingsModal(BuildContext context, bool hasSavedKey) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (modalCtx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final currentSavedKey = ref.watch(geminiApiKeyProvider);
            final isKeyActive = currentSavedKey.trim().isNotEmpty;
            final bottomInsets = MediaQuery.of(context).viewInsets.bottom;
            final bottomPadding = MediaQuery.of(context).padding.bottom;

            return Padding(
              padding: EdgeInsets.only(bottom: bottomInsets),
              child: Container(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                ),
                padding: EdgeInsets.fromLTRB(20, 12, 20, 24 + bottomPadding),
                child: SafeArea(
                  top: false,
                  bottom: true,
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE2E8F0),
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(colors: [Color(0xFF8B5CF6), Color(0xFF0047CC)]),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 20),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Pengaturan Google Gemini AI',
                                style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 16, color: AppTheme.textDark),
                              ),
                              Text(
                                isKeyActive ? 'Status: Kunci AI Aktif ✅' : 'Status: Belum Terhubung ⚠️',
                                style: GoogleFonts.inter(
                                  fontSize: 11.5,
                                  color: isKeyActive ? AppTheme.greenMain : const Color(0xFFD97706),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Kunci Gemini API digunakan untuk fitur "Chat AI" agar asisten dapat menganalisis dan mencatat curhat keuangan Anda secara otomatis.',
                      style: GoogleFonts.inter(color: AppTheme.textMuted, fontSize: 12, height: 1.45),
                    ),
                    const SizedBox(height: 14),

                    TextField(
                      controller: _apiKeyController,
                      obscureText: _obscureKey,
                      style: GoogleFonts.inter(color: AppTheme.textDark, fontSize: 13),
                      decoration: InputDecoration(
                        labelText: 'Gemini API Key',
                        hintText: 'Tempel API Key (AIzaSy... / AQ...)',
                        hintStyle: const TextStyle(color: AppTheme.textMuted, fontSize: 12),
                        filled: true,
                        fillColor: const Color(0xFFF8FAFC),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppTheme.borderLight)),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppTheme.borderLight)),
                        suffixIcon: IconButton(
                          icon: Icon(_obscureKey ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 18, color: AppTheme.textMuted),
                          onPressed: () => setModalState(() => _obscureKey = !_obscureKey),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Symmetrical 2-Column Action Buttons
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 44,
                            child: OutlinedButton.icon(
                              onPressed: () {
                                Navigator.pop(modalCtx);
                                Navigator.of(context).push(
                                  MaterialPageRoute(builder: (_) => const ApiKeyTutorialScreen()),
                                );
                              },
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFF6366F1),
                                side: const BorderSide(color: Color(0xFFC7D2FE)),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              icon: const Icon(Icons.help_outline_rounded, size: 16),
                              label: Text('Panduan Key', style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 12)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: SizedBox(
                            height: 44,
                            child: ElevatedButton.icon(
                              onPressed: () {
                                _saveApiKey();
                                Navigator.pop(modalCtx);
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.bluePrimary,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              icon: const Icon(Icons.save_rounded, size: 16),
                              label: Text('Simpan Key', style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 12)),
                            ),
                          ),
                        ),
                      ],
                    ),

                    if (isKeyActive) ...[
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        height: 40,
                        child: TextButton.icon(
                          onPressed: () {
                            _apiKeyController.clear();
                            _saveApiKey();
                            Navigator.pop(modalCtx);
                          },
                          icon: const Icon(Icons.delete_outline_rounded, color: AppTheme.redMain, size: 16),
                          label: Text(
                            'Hapus API Key dari Perangkat & Database',
                            style: GoogleFonts.inter(color: AppTheme.redMain, fontSize: 12, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ],
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  // ==================== MODAL 2: RESET / KOSONGKAN DATA ====================
  void _showResetDataModal(BuildContext context) async {
    final confirmed = await MaoneArtModal.showConfirmModal(
      context: context,
      title: 'Kosongkan Seluruh Data?',
      message: 'Seluruh data catatan transaksi, hutang piutang, dan tabungan akan di-reset dari nol (0).\n\nKategori dan pengaturan AI akan tetap tersimpan.',
      confirmText: 'Ya, Kosongkan',
      cancelText: 'Batal',
      accentColor: AppTheme.redMain,
      icon: Icons.delete_sweep_rounded,
      isDanger: true,
    );

    if (confirmed == true) {
      await ref.read(financialControllerProvider.notifier).resetAllData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Buku kas telah direset ke 0! 🧹'),
            backgroundColor: AppTheme.redMain,
          ),
        );
      }
    }
  }

  // ==================== MODAL 4: LOGOUT AKUN ====================
  void _handleLogout(BuildContext context) async {
    final confirmed = await MaoneArtModal.showConfirmModal(
      context: context,
      title: 'Keluar dari Akun?',
      message: 'Anda akan keluar dari sesi login aplikasi MaoneArt Keuangan.\n\nData lokal di HP tetap tersimpan dan aman di cloud server.',
      confirmText: 'Ya, Keluar',
      cancelText: 'Batal',
      accentColor: AppTheme.redMain,
      icon: Icons.logout_rounded,
      isDanger: true,
    );

    if (confirmed == true) {
      await AuthService.logout();
      await ref.read(databaseProvider).resetAllTransactionsData();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  // ==================== MAIN SCREEN BUILD ====================
  @override
  Widget build(BuildContext context) {
    final savedKey = ref.watch(geminiApiKeyProvider);
    final hasSavedKey = savedKey.trim().isNotEmpty;
    final safePadding = MediaQuery.of(context).padding;
    final isLandscape = MediaQuery.of(context).orientation == Orientation.landscape;
    final bottomPadding = safePadding.bottom + (isLandscape ? 20 : 20);

    if (!_isInitialized && savedKey.isNotEmpty) {
      _apiKeyController.text = savedKey;
      _isInitialized = true;
    } else if (savedKey.isNotEmpty && _apiKeyController.text.isEmpty) {
      _apiKeyController.text = savedKey;
    }

    return Scaffold(
      backgroundColor: const Color(0xFFEEF4FC),
      body: IosMeshBackground(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(16, safePadding.top + (isLandscape ? 8 : 12), 16, bottomPadding),
          physics: const BouncingScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Custom iOS Glass Header (same as Laporan & Transaksi)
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
                    child: const Icon(Icons.settings_rounded, color: Colors.white, size: 22),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Pengaturan',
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
                          'Akun, sinkronisasi & preferensi',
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
              const SizedBox(height: 16),
              // ==================== 1. HERO BRANDING & QUICK STATUS ====================
              GlassCard(
                padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: AppTheme.bluePrimary.withValues(alpha: 0.15),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          padding: const EdgeInsets.all(6),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.asset(
                              'assets/images/logo.png',
                              fit: BoxFit.contain,
                              errorBuilder: (_, __, ___) => const Icon(Icons.account_balance_wallet_rounded, size: 30, color: AppTheme.bluePrimary),
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'MaoneArt Keuangan',
                                style: GoogleFonts.inter(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 17,
                                  color: AppTheme.textDark,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Developer: Hermawan • v1.2.1',
                                style: GoogleFonts.inter(
                                  color: AppTheme.textMuted,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    const Divider(color: AppTheme.borderLight, height: 1),
                    const SizedBox(height: 12),

                    // Quick Live Status Badges
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            decoration: BoxDecoration(
                              color: hasSavedKey ? const Color(0xFFF0FDF4) : const Color(0xFFFEF3C7),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: hasSavedKey ? const Color(0xFFBBF7D0) : const Color(0xFFFDE68A)),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.auto_awesome_rounded, size: 14, color: hasSavedKey ? const Color(0xFF16A34A) : const Color(0xFFD97706)),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    hasSavedKey ? 'AI: Aktif ✅' : 'AI: Belum ⚠️',
                                    style: GoogleFonts.inter(
                                      color: hasSavedKey ? const Color(0xFF15803D) : const Color(0xFFB45309),
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            decoration: BoxDecoration(
                              color: _serverStatus == 'connected' ? const Color(0xFFF0FDF4) : const Color(0xFFFEE2E2),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: _serverStatus == 'connected' ? const Color(0xFFBBF7D0) : const Color(0xFFFECACA)),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.storage_rounded, size: 14, color: _serverStatus == 'connected' ? const Color(0xFF16A34A) : AppTheme.redMain),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    _serverStatus == 'connected' ? 'Server: Aktif 🟢' : 'Server: Off 🔴',
                                    style: GoogleFonts.inter(
                                      color: _serverStatus == 'connected' ? const Color(0xFF15803D) : const Color(0xFFB91C1C),
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // ==================== SECTION 1: KECERDASAN BUATAN & AI ====================
              _buildSectionTitle('KECERDASAN BUATAN & AI'),
              _buildIosGroupedSection([
                _buildIosRow(
                  icon: Icons.auto_awesome_rounded,
                  iconBg: const Color(0xFF5856D6),
                  title: 'Google Gemini AI',
                  subtitle: 'Atur API Key, koneksi AI & curhat transaksi',
                  badgeText: hasSavedKey ? 'Aktif' : 'Belum Diatur',
                  badgeColor: hasSavedKey ? const Color(0xFFD1FAE5) : const Color(0xFFFEF3C7),
                  badgeTextColor: hasSavedKey ? const Color(0xFF047857) : const Color(0xFFD97706),
                  onTap: () => _showGeminiSettingsModal(context, hasSavedKey),
                ),
                _buildIosRow(
                  icon: Icons.menu_book_rounded,
                  iconBg: const Color(0xFF007AFF),
                  title: 'Panduan Gemini API Key',
                  subtitle: 'Tutorial langkah demi langkah buat key gratis',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const ApiKeyTutorialScreen()),
                  ),
                ),
              ]),
              const SizedBox(height: 18),

              // ==================== SECTION 2: SINKRONISASI DATA ====================
              _buildSectionTitle('SINKRONISASI DATA'),
              _buildIosGroupedSection([
                _buildIosRow(
                  icon: Icons.sync_rounded,
                  iconBg: const Color(0xFF34C759),
                  title: 'Sinkronisasi Data Kas',
                  subtitle: 'Tarik & selaraskan seluruh catatan kas dari cloud',
                  badgeText: _isSyncing ? 'Sync...' : 'Sync',
                  badgeColor: _isSyncing ? const Color(0xFFFEF3C7) : const Color(0xFFD1FAE5),
                  badgeTextColor: _isSyncing ? const Color(0xFFD97706) : const Color(0xFF047857),
                  onTap: () {
                    if (!_isSyncing) _syncData();
                  },
                ),
              ]),
              const SizedBox(height: 18),

              // ==================== SECTION 3: PANDUAN & KELOLA DATA ====================
              _buildSectionTitle('KEAMANAN & MANAJEMEN DATA'),
              _buildIosGroupedSection([
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  child: Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: const Color(0xFF5856D6),
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: const Icon(Icons.fingerprint_rounded, color: Colors.white, size: 19),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Kunci Aplikasi (Biometrik)',
                              style: GoogleFonts.inter(fontSize: 13.5, fontWeight: FontWeight.w700, color: const Color(0xFF0F172A)),
                            ),
                            Text(
                              'Sidik jari / kunci layar saat membuka aplikasi',
                              style: GoogleFonts.inter(fontSize: 11.5, color: const Color(0xFF64748B)),
                            ),
                          ],
                        ),
                      ),
                      CupertinoSwitch(
                        value: _biometricEnabled,
                        activeTrackColor: const Color(0xFF34C759),
                        onChanged: _toggleBiometric,
                      ),
                    ],
                  ),
                ),
                _buildIosRow(
                  icon: Icons.slideshow_rounded,
                  iconBg: const Color(0xFF007AFF),
                  title: 'Panduan & Intro Aplikasi',
                  subtitle: '4 Slide interaktif penjelasan fitur & tips buku kas',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const OnboardingScreen(isFromSettings: true)),
                  ),
                ),
                _buildIosRow(
                  icon: Icons.delete_sweep_rounded,
                  iconBg: const Color(0xFFFF3B30),
                  title: 'Reset / Kosongkan Data Transaksi',
                  subtitle: 'Bersihkan seluruh catatan kas untuk mulai dari 0',
                  isDestructive: true,
                  onTap: () => _showResetDataModal(context),
                ),
              ]),
              const SizedBox(height: 18),

              // ==================== SECTION 4: TENTANG & AKUN ====================
              _buildSectionTitle('INFORMASI & AKUN'),
              _buildIosGroupedSection([
                _buildIosRow(
                  icon: Icons.info_outline_rounded,
                  iconBg: const Color(0xFF34C759),
                  title: 'Tentang MaoneArt Keuangan',
                  subtitle: 'Pengembang (Hermawan), fitur lengkap & info rilis',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const AboutScreen()),
                  ),
                ),
                _buildIosRow(
                  icon: Icons.logout_rounded,
                  iconBg: const Color(0xFFFF3B30),
                  title: 'Keluar Akun (Logout)',
                  subtitle: 'Keluar dari sesi akun MaoneArt Keuangan',
                  isDestructive: true,
                  onTap: () => _handleLogout(context),
                ),
              ]),
              const SizedBox(height: 24),

              Center(
                child: Text(
                  '© 2026 MaoneArt • Developer: Hermawan',
                  style: GoogleFonts.inter(
                    color: const Color(0xFF0F172A),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title,
        style: GoogleFonts.inter(
          color: AppTheme.textMuted,
          fontSize: 11,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.1,
        ),
      ),
    );
  }

  Widget _buildIosGroupedSection(List<Widget> rows) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.045),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Column(
          children: [
            for (int i = 0; i < rows.length; i++) ...[
              rows[i],
              if (i < rows.length - 1)
                const Divider(height: 1, thickness: 1, indent: 58, color: Color(0xFFF1F5F9)),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildIosRow({
    required IconData icon,
    required Color iconBg,
    required String title,
    required String subtitle,
    String? badgeText,
    Color? badgeColor,
    Color? badgeTextColor,
    bool isDestructive = false,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: Colors.white, size: 18),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.inter(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        color: isDestructive ? const Color(0xFFFF3B30) : const Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        color: const Color(0xFF64748B),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              if (badgeText != null) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: badgeColor ?? const Color(0xFFEEF4FF),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    badgeText,
                    style: GoogleFonts.inter(
                      color: badgeTextColor ?? const Color(0xFF007AFF),
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
              const SizedBox(width: 6),
              const Icon(Icons.chevron_right_rounded, color: Color(0xFFC7C7CC), size: 20),
            ],
          ),
        ),
      ),
    );
  }
}
