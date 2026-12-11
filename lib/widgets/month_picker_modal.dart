import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/currency_formatter.dart';

class MonthPickerModal extends StatefulWidget {
  final String currentMonth; // 'YYYY-MM', 'YYYY-Q1'..'YYYY-Q4', 'YYYY', atau 'all'
  final ValueChanged<String> onMonthSelected;

  const MonthPickerModal({
    super.key,
    required this.currentMonth,
    required this.onMonthSelected,
  });

  /// Format period key ('all', 'YYYY', 'YYYY-Q1', 'YYYY-MM') menjadi label ramah pengguna
  static String formatPeriodLabel(String periodKey) {
    if (periodKey.isEmpty || periodKey == 'all') return 'Semua Periode';

    if (RegExp(r'^\d{4}-Q[1-4]$').hasMatch(periodKey)) {
      final parts = periodKey.split('-');
      return '${parts[1]} ${parts[0]}';
    }

    if (RegExp(r'^\d{4}$').hasMatch(periodKey)) {
      return 'Tahun $periodKey';
    }

    if (RegExp(r'^\d{4}-\d{2}$').hasMatch(periodKey)) {
      final parts = periodKey.split('-');
      final y = int.tryParse(parts[0]) ?? DateTime.now().year;
      final m = int.tryParse(parts[1]) ?? DateTime.now().month;
      return AppDateFormatter.formatMonthYear(DateTime(y, m));
    }

    return 'Semua Periode';
  }

  static Future<void> show(
    BuildContext context, {
    required String currentMonth,
    required ValueChanged<String> onMonthSelected,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.48),
      builder: (ctx) => MonthPickerModal(
        currentMonth: currentMonth,
        onMonthSelected: onMonthSelected,
      ),
    );
  }

  @override
  State<MonthPickerModal> createState() => _MonthPickerModalState();
}

class _MonthPickerModalState extends State<MonthPickerModal> {
  static const Color _indigo = Color(0xFF4F46E5);
  static const Color _indigoLight = Color(0xFF6366F1);
  static const Color _surfaceBg = Color(0xFFF3F4FA);

  late int _selectedYear;
  late String _mode; // 'bulan', 'kuartal', 'tahun'
  late String _draftKey;

  final List<Map<String, String>> _months = const [
    {'code': '01', 'short': 'Jan'},
    {'code': '02', 'short': 'Feb'},
    {'code': '03', 'short': 'Mar'},
    {'code': '04', 'short': 'Apr'},
    {'code': '05', 'short': 'Mei'},
    {'code': '06', 'short': 'Jun'},
    {'code': '07', 'short': 'Jul'},
    {'code': '08', 'short': 'Agu'},
    {'code': '09', 'short': 'Sep'},
    {'code': '10', 'short': 'Okt'},
    {'code': '11', 'short': 'Nov'},
    {'code': '12', 'short': 'Des'},
  ];

  final List<Map<String, String>> _quarters = const [
    {'code': 'Q1', 'label': 'Kuartal 1', 'range': 'Jan – Mar'},
    {'code': 'Q2', 'label': 'Kuartal 2', 'range': 'Apr – Jun'},
    {'code': 'Q3', 'label': 'Kuartal 3', 'range': 'Jul – Sep'},
    {'code': 'Q4', 'label': 'Kuartal 4', 'range': 'Okt – Des'},
  ];

  @override
  void initState() {
    super.initState();
    _draftKey = widget.currentMonth;
    if (RegExp(r'^\d{4}-Q[1-4]$').hasMatch(_draftKey)) {
      _mode = 'kuartal';
      _selectedYear = int.tryParse(_draftKey.split('-')[0]) ?? DateTime.now().year;
    } else if (RegExp(r'^\d{4}$').hasMatch(_draftKey)) {
      _mode = 'tahun';
      _selectedYear = int.tryParse(_draftKey) ?? DateTime.now().year;
    } else if (RegExp(r'^\d{4}-\d{2}$').hasMatch(_draftKey)) {
      _mode = 'bulan';
      _selectedYear = int.tryParse(_draftKey.split('-')[0]) ?? DateTime.now().year;
    } else {
      _mode = 'bulan';
      _selectedYear = DateTime.now().year;
    }
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final navBottom = mq.viewPadding.bottom > 0 ? mq.viewPadding.bottom : mq.padding.bottom;
    final now = DateTime.now();
    final nowMonthKey = '${now.year}-${now.month.toString().padLeft(2, '0')}';
    final nowYearKey = '${now.year}';

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(20, 12, 20, navBottom + 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Grabber bar
          Container(
            width: 38,
            height: 4.5,
            margin: const EdgeInsets.only(bottom: 14),
            decoration: BoxDecoration(
              color: const Color(0xFFD1D5DB),
              borderRadius: BorderRadius.circular(99),
            ),
          ),

          // Header
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: _indigo.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.calendar_month_outlined, color: _indigo, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Filter Periode',
                      style: GoogleFonts.inter(
                        fontSize: 17.5,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF0F172A),
                        letterSpacing: -0.3,
                      ),
                    ),
                    Text(
                      'Pilih rentang waktu data keuangan',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: const Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: const BoxDecoration(
                    color: _surfaceBg,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.close_rounded, color: Color(0xFF64748B), size: 20),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // 3 Mode Tabs: Bulan | Kuartal | Tahun
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: _surfaceBg,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                _buildModeTab('Bulan', Icons.calendar_today_outlined, 'bulan'),
                const SizedBox(width: 4),
                _buildModeTab('Kuartal', Icons.bar_chart_rounded, 'kuartal'),
                const SizedBox(width: 4),
                _buildModeTab('Tahun', Icons.date_range_outlined, 'tahun'),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Year Stepper Bar (shown in Bulan & Kuartal, or jumps 6-year block in Tahun)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: _surfaceBg,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildYearArrow(
                  icon: Icons.chevron_left_rounded,
                  onTap: () => setState(() {
                    _selectedYear -= (_mode == 'tahun' ? 6 : 1);
                  }),
                ),
                Text(
                  _mode == 'tahun' ? '${_selectedYear - 2} – ${_selectedYear + 3}' : '$_selectedYear',
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF0F172A),
                  ),
                ),
                _buildYearArrow(
                  icon: Icons.chevron_right_rounded,
                  onTap: () => setState(() {
                    _selectedYear += (_mode == 'tahun' ? 6 : 1);
                  }),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Dynamic Grid based on _mode
          if (_mode == 'bulan')
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _months.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
                childAspectRatio: 2.05,
              ),
              itemBuilder: (_, idx) {
                final m = _months[idx];
                final key = '$_selectedYear-${m['code']}';
                return _buildPeriodTile(
                  label: m['short']!,
                  isSelected: _draftKey == key,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _draftKey = key);
                  },
                );
              },
            )
          else if (_mode == 'kuartal')
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _quarters.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 2.35,
              ),
              itemBuilder: (_, idx) {
                final q = _quarters[idx];
                final key = '$_selectedYear-${q['code']}';
                return _buildPeriodTile(
                  label: '${q['code']} • ${q['range']}',
                  isSelected: _draftKey == key,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _draftKey = key);
                  },
                );
              },
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: 6,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 2.2,
              ),
              itemBuilder: (_, idx) {
                final yr = (_selectedYear - 2 + idx).toString();
                return _buildPeriodTile(
                  label: yr,
                  isSelected: _draftKey == yr,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _draftKey = yr);
                  },
                );
              },
            ),

          const SizedBox(height: 16),
          const Divider(height: 1, color: Color(0xFFE2E8F0)),
          const SizedBox(height: 14),

          // Quick Preset Chips: Bulan Ini | Tahun Ini | Semua
          Row(
            children: [
              _buildQuickChip(
                label: 'Bulan Ini',
                icon: Icons.event_available_outlined,
                isActive: _draftKey == nowMonthKey,
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() {
                    _mode = 'bulan';
                    _selectedYear = now.year;
                    _draftKey = nowMonthKey;
                  });
                },
              ),
              const SizedBox(width: 8),
              _buildQuickChip(
                label: 'Tahun Ini',
                icon: Icons.calendar_today_outlined,
                isActive: _draftKey == nowYearKey,
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() {
                    _mode = 'tahun';
                    _selectedYear = now.year;
                    _draftKey = nowYearKey;
                  });
                },
              ),
              const SizedBox(width: 8),
              _buildQuickChip(
                label: 'Semua',
                icon: Icons.all_inclusive_rounded,
                isActive: _draftKey == 'all',
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _draftKey = 'all');
                },
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Primary Gradient Apply Button
          GestureDetector(
            onTap: () {
              widget.onMonthSelected(_draftKey);
              Navigator.of(context).pop();
            },
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 15),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                gradient: const LinearGradient(
                  colors: [_indigo, _indigoLight],
                ),
                boxShadow: [
                  BoxShadow(
                    color: _indigo.withValues(alpha: 0.30),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.filter_alt_outlined, color: Colors.white, size: 19),
                  const SizedBox(width: 8),
                  Text(
                    'Terapkan Filter',
                    style: GoogleFonts.inter(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModeTab(String label, IconData icon, String modeValue) {
    final active = _mode == modeValue;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          setState(() => _mode = modeValue);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            gradient: active ? const LinearGradient(colors: [_indigo, _indigoLight]) : null,
            color: active ? null : Colors.white,
            borderRadius: BorderRadius.circular(11),
            boxShadow: active
                ? [
                    BoxShadow(
                      color: _indigo.withValues(alpha: 0.25),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 15, color: active ? Colors.white : const Color(0xFF475569)),
              const SizedBox(width: 5),
              Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: active ? Colors.white : const Color(0xFF334155),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildYearArrow({required IconData icon, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Icon(icon, size: 20, color: const Color(0xFF1E293B)),
      ),
    );
  }

  Widget _buildPeriodTile({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        decoration: BoxDecoration(
          gradient: isSelected ? const LinearGradient(colors: [_indigo, _indigoLight]) : null,
          color: isSelected ? null : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? _indigo : const Color(0xFFE2E8F0),
            width: 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: _indigo.withValues(alpha: 0.26),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        alignment: Alignment.center,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (isSelected) ...[
              const Icon(Icons.check_circle_rounded, color: Colors.white, size: 14),
              const SizedBox(width: 4),
            ],
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: isSelected ? Colors.white : const Color(0xFF1E293B),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickChip({
    required String label,
    required IconData icon,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: isActive ? _indigo.withValues(alpha: 0.10) : const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isActive ? _indigo : const Color(0xFFE2E8F0),
              width: 1.1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 14, color: isActive ? _indigo : const Color(0xFF475569)),
              const SizedBox(width: 4),
              Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: isActive ? _indigo : const Color(0xFF334155),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
