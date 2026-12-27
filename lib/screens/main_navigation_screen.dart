import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../providers/financial_provider.dart';
import '../utils/app_theme.dart';
import '../widgets/maoneart_modal.dart';
import 'home_screen.dart';
import 'transaction_screen.dart';
import 'ai_chat_screen.dart';
import 'reports_screen.dart';
import 'settings_screen.dart';

class MainNavigationScreen extends ConsumerStatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  ConsumerState<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends ConsumerState<MainNavigationScreen> {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    // Otomatis sinkronisasi latar belakang dengan database phpMyAdmin saat aplikasi dibuka
    Future.microtask(() {
      if (mounted) {
        ref.read(financialControllerProvider.notifier).syncWithPhpMyAdmin().ignore();
      }
    });
  }

  void _onTabChanged(int index) {
    setState(() => _currentIndex = index);
  }

  Future<void> _handleBackPress() async {
    if (_currentIndex != 0) {
      setState(() => _currentIndex = 0);
      return;
    }
    final shouldExit = await MaoneArtModal.showConfirmModal(
      context: context,
      title: 'Keluar Aplikasi?',
      message: 'Apakah Anda yakin ingin keluar dari MaoneArt Keuangan?',
      confirmText: 'Ya, Keluar',
      cancelText: 'Tidak',
      isDanger: true,
      icon: Icons.exit_to_app_rounded,
    );
    if (shouldExit == true) {
      SystemNavigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final safePadding = MediaQuery.of(context).padding;
    final isLandscape = MediaQuery.of(context).orientation == Orientation.landscape;

    final screens = [
      HomeScreen(onNavigateTab: _onTabChanged),
      const TransactionScreen(),
      const AiChatScreen(),
      const ReportsScreen(),
      const SettingsScreen(),
    ];

    if (isLandscape) {
      // Hitung lebar sidebar agar tidak terpotong oleh notch / punch-hole kamera di samping
      final leftInset = safePadding.left;
      final railContentWidth = 92.0;
      final totalRailWidth = railContentWidth + leftInset;

      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _handleBackPress();
        },
        child: Scaffold(
        backgroundColor: AppTheme.bgApp,
        body: Row(
          children: [
            // Left Navigation Rail for Landscape Mode (High-Contrast Deep Navy Theme)
            Container(
              width: totalRailWidth,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFF071228),
                    Color(0xFF0B1B3D),
                    Color(0xFF060F24),
                  ],
                ),
                border: Border(
                  right: BorderSide(
                    color: Color(0x2EFFFFFF),
                    width: 1.0,
                  ),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Color(0x50000000),
                    blurRadius: 18,
                    offset: Offset(4, 0),
                  ),
                ],
              ),
              child: SafeArea(
                top: true,
                bottom: true,
                left: true,
                right: false,
                child: SizedBox(
                  width: railContentWidth,
                  child: Column(
                    children: [
                      const SizedBox(height: 8),
                      // Brand Logo Box
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          gradient: AppTheme.royalBlueGradient,
                          borderRadius: BorderRadius.circular(13),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x660056FB),
                              blurRadius: 10,
                              offset: Offset(0, 3),
                            ),
                          ],
                        ),
                        padding: const EdgeInsets.all(5),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.asset(
                            'assets/images/logo.png',
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) => const Icon(
                              Icons.account_balance_wallet_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        height: 1,
                        margin: const EdgeInsets.symmetric(horizontal: 14),
                        color: Colors.white.withValues(alpha: 0.12),
                      ),
                      const SizedBox(height: 6),
                      // Navigation Items List
                      Expanded(
                        child: SingleChildScrollView(
                          physics: const BouncingScrollPhysics(),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: Column(
                              children: [
                                _buildRailItem(0, Icons.home_rounded, 'Beranda'),
                                _buildRailItem(1, Icons.receipt_long_rounded, 'Transaksi'),
                                _buildRailItem(2, Icons.auto_awesome_rounded, 'Chat AI', activeColor: const Color(0xFF8B5CF6)),
                                _buildRailItem(3, Icons.bar_chart_rounded, 'Laporan'),
                                _buildRailItem(4, Icons.settings_rounded, 'Pengaturan'),
                                const SizedBox(height: 8),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            // Screen Content (Safe from right camera notch/nav insets)
            Expanded(
              child: SafeArea(
                top: false,
                bottom: false,
                left: false,
                right: true,
                child: IndexedStack(
                  index: _currentIndex,
                  children: screens,
                ),
              ),
            ),
          ],
        ),
      ),
    );
    }

    // Portrait Mode Floating Glassmorphism Bottom Navigation Bar
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBackPress();
      },
      child: Scaffold(
      backgroundColor: const Color(0xFFF4F7FF),
      extendBody: true,
      body: IndexedStack(
        index: _currentIndex,
        children: screens,
      ),
      bottomNavigationBar: Padding(
        padding: EdgeInsets.fromLTRB(16, 0, 16, safePadding.bottom + 10),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(32),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
            child: Container(
              height: 68,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.88),
                borderRadius: BorderRadius.circular(32),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.85),
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF0F172A).withValues(alpha: 0.08),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildFloatingNavItem(0, Icons.home_rounded, 'Beranda'),
                  _buildFloatingNavItem(1, Icons.swap_horiz_rounded, 'Transaksi'),
                  _buildCenterSparkleButton(),
                  _buildFloatingNavItem(3, Icons.bar_chart_rounded, 'Laporan'),
                  _buildFloatingNavItem(4, Icons.settings_rounded, 'Pengaturan'),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
    );
  }

  Widget _buildFloatingNavItem(int index, IconData icon, String label) {
    final isSelected = _currentIndex == index;
    return Expanded(
      child: InkWell(
        onTap: () => _onTabChanged(index),
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 6),
          decoration: isSelected
              ? BoxDecoration(
                  color: const Color(0xFFE0EDFF).withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(22),
                )
              : null,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 22,
                color: isSelected ? const Color(0xFF0066FF) : const Color(0xFF64748B),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  fontSize: 10,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected ? const Color(0xFF0066FF) : const Color(0xFF64748B),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCenterSparkleButton() {
    final isSelected = _currentIndex == 2;
    return GestureDetector(
      onTap: () => _onTabChanged(2),
      child: Container(
        width: 54,
        height: 54,
        margin: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF60A5FA),
              Color(0xFF0066FF),
            ],
          ),
          border: Border.all(
            color: isSelected ? const Color(0xFF00C6FF) : Colors.white.withValues(alpha: 0.9),
            width: isSelected ? 2.5 : 2.0,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0066FF).withValues(alpha: isSelected ? 0.50 : 0.34),
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: const Icon(
          Icons.auto_awesome_rounded,
          color: Colors.white,
          size: 25,
        ),
      ),
    );
  }

  Widget _buildRailItem(int index, IconData icon, String label, {Color? activeColor}) {
    final isSelected = _currentIndex == index;
    final primaryColor = activeColor ?? const Color(0xFF0056FB);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _onTabChanged(index),
          borderRadius: BorderRadius.circular(14),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
            decoration: BoxDecoration(
              gradient: isSelected
                  ? LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        primaryColor,
                        primaryColor.withValues(alpha: 0.85),
                      ],
                    )
                  : null,
              color: isSelected ? null : Colors.transparent,
              borderRadius: BorderRadius.circular(14),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: primaryColor.withValues(alpha: 0.45),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ]
                  : null,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  color: isSelected ? Colors.white : const Color(0xFF94A3B8),
                  size: 22,
                ),
                const SizedBox(height: 4),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    color: isSelected ? Colors.white : const Color(0xFF94A3B8),
                    fontSize: 10.5,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                    letterSpacing: -0.2,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
