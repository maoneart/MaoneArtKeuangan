import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/category_model.dart';
import '../models/debt_model.dart';
import '../models/saving_model.dart';
import '../models/transaction_model.dart';
import '../providers/financial_provider.dart';
import '../services/gemini_service.dart';
import '../utils/app_theme.dart';
import '../utils/currency_formatter.dart';
import '../widgets/glass_card.dart';
import 'settings_screen.dart';
import 'api_key_tutorial_screen.dart';

class ChatBubbleMessage {
  final String sender; // 'user' atau 'ai'
  final String text;
  final List<ParsedTransaction> detectedTransactions;
  final DateTime timestamp;
  final bool isError;

  ChatBubbleMessage({
    required this.sender,
    required this.text,
    this.detectedTransactions = const [],
    required this.timestamp,
    this.isError = false,
  });
}

class AiChatScreen extends ConsumerStatefulWidget {
  const AiChatScreen({super.key});

  @override
  ConsumerState<AiChatScreen> createState() => _AiChatScreenState();
}

class _AiChatScreenState extends ConsumerState<AiChatScreen> {
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<ChatBubbleMessage> _messages = [];
  bool _isLoading = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _messages.add(
      ChatBubbleMessage(
        sender: 'ai',
        text: 'Halo! Saya **MaoneArt AI Assistant** 🤖✨\n\nAnda bisa curhat tentang segala hal seputar keuangan Anda:\n• 💸 **Pemasukan & Pengeluaran** *(misal: "Makan siang 25rb & bensin 30rb")*\n• 🤝 **Hutang & Piutang** *(misal: "Pinjam uang ke Budi 500rb")*\n• 🎯 **Target Tabungan & Setoran** *(misal: "Bikin target nabung beli HP 3jt")*\n\nSemua akan otomatis saya rangkum dan bisa langsung Anda simpan dengan 1 klik!',
        timestamp: DateTime.now(),
      ),
    );
  }

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _sendMessage([String? presetText]) async {
    final text = (presetText ?? _textController.text).trim();
    if (text.isEmpty || _isLoading) return;

    _textController.clear();
    setState(() {
      _messages.add(
        ChatBubbleMessage(
          sender: 'user',
          text: text,
          timestamp: DateTime.now(),
        ),
      );
      _isLoading = true;
    });
    _scrollToBottom();

    final categories = ref.read(categoriesProvider).valueOrNull ?? [];
    final savings = ref.read(savingsProvider).valueOrNull ?? [];
    final debts = ref.read(debtsProvider).valueOrNull ?? [];
    final summary = ref.read(financialSummaryProvider).valueOrNull;

    // Riwayat percakapan terakhir
    final history = _messages
        .take(_messages.length - 1)
        .map((m) => {
              'role': m.sender == 'user' ? 'user' : 'model',
              'text': m.text,
            })
        .toList();

    final response = await GeminiService.sendMessage(
      userMessage: text,
      categories: categories,
      existingDebts: debts,
      existingSavings: savings,
      summary: summary,
      history: history,
    );

    if (mounted) {
      setState(() {
        _isLoading = false;
        _messages.add(
          ChatBubbleMessage(
            sender: 'ai',
            text: response.replyText,
            detectedTransactions: response.detectedTransactions,
            timestamp: DateTime.now(),
            isError: response.isError,
          ),
        );
      });
      _scrollToBottom();
    }
  }

  void _saveTransactions(List<ParsedTransaction> txs, List<CategoryModel> categories, List<SavingModel> savings, List<DebtModel> debts) async {
    if (_isSaving) return;
    setState(() {
      _isSaving = true;
    });

    try {
      final savedCount = await ref.read(financialControllerProvider.notifier).saveBatchParsedTransactions(
        transactions: txs,
        categories: categories,
        savings: savings,
        debts: debts,
      );

      if (mounted) {
        setState(() {});
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('$savedCount catatan berhasil disimpan ke database keuangan! 🎉'),
            backgroundColor: AppTheme.greenMain,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal menyimpan catatan: $e'),
            backgroundColor: AppTheme.redMain,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories = ref.watch(categoriesProvider).valueOrNull ?? [];
    final savings = ref.watch(savingsProvider).valueOrNull ?? [];
    final debts = ref.watch(debtsProvider).valueOrNull ?? [];
    final savedApiKey = ref.watch(geminiApiKeyProvider);
    final hasApiKey = savedApiKey.trim().isNotEmpty;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final bottomSafe = MediaQuery.of(context).padding.bottom;

    final isLandscape = MediaQuery.of(context).orientation == Orientation.landscape;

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
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              // ==================== 1. CUSTOM iOS GLASS HEADER ====================
              Padding(
                padding: EdgeInsets.fromLTRB(16, isLandscape ? 8 : 10, 16, 8),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFF6366F1), Color(0xFF2563EB)],
                        ),
                        borderRadius: BorderRadius.circular(13),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF2563EB).withValues(alpha: 0.25),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 21),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'MaoneArt AI Assistant',
                            style: GoogleFonts.inter(
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                              color: const Color(0xFF0F172A),
                              letterSpacing: -0.3,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            'Curhat Transaksi, Hutang & Tabungan',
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
                    const SizedBox(width: 6),
                    _buildHeaderCircleBtn(
                      icon: Icons.menu_book_rounded,
                      color: const Color(0xFF6366F1),
                      tooltip: 'Panduan API Key',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const ApiKeyTutorialScreen()),
                      ),
                    ),
                    const SizedBox(width: 6),
                    _buildHeaderCircleBtn(
                      icon: Icons.vpn_key_rounded,
                      color: const Color(0xFF2563EB),
                      tooltip: 'Atur API Key',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const SettingsScreen()),
                      ),
                    ),
                    const SizedBox(width: 6),
                    _buildHeaderCircleBtn(
                      icon: Icons.refresh_rounded,
                      color: const Color(0xFF475569),
                      tooltip: 'Bersihkan Chat',
                      onTap: () {
                        setState(() {
                          _messages.clear();
                          _messages.add(
                            ChatBubbleMessage(
                              sender: 'ai',
                              text: 'Percakapan telah dibersihkan. Silakan ceritakan transaksi, hutang, atau tabungan apa saja!',
                              timestamp: DateTime.now(),
                            ),
                          );
                        });
                      },
                    ),
                  ],
                ),
              ),

              // Warning Banner if API Key is not configured
              if (!hasApiKey)
                Container(
                  margin: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFFDE68A)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.info_outline_rounded, color: Color(0xFFD97706), size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Gemini API Key belum dimasukkan. Dapatkan kunci gratis dan masukkan di Pengaturan.',
                          style: GoogleFonts.inter(color: const Color(0xFF92400E), fontSize: 11.5),
                        ),
                      ),
                      const SizedBox(width: 6),
                      OutlinedButton(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const ApiKeyTutorialScreen()),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF92400E),
                          side: const BorderSide(color: Color(0xFFD97706)),
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          minimumSize: Size.zero,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        child: const Text('Tutorial', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold)),
                      ),
                      const SizedBox(width: 4),
                      ElevatedButton(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const SettingsScreen()),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFD97706),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          minimumSize: Size.zero,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          elevation: 0,
                        ),
                        child: const Text('Isi Key', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                ),

              // ==================== 2. CHAT MESSAGES / WELCOME CARD ====================
              Expanded(
                child: _messages.length <= 1
                    ? SingleChildScrollView(
                        controller: _scrollController,
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                        physics: const BouncingScrollPhysics(),
                        child: _buildWelcomeHeroCard(),
                      )
                    : ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                        physics: const BouncingScrollPhysics(),
                        itemCount: _messages.length,
                        itemBuilder: (ctx, i) {
                          final msg = _messages[i];
                          final isUser = msg.sender == 'user';
                          return _buildChatBubble(msg, isUser, categories, savings, debts);
                        },
                      ),
              ),

              // Loading Indicator
              if (_isLoading)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                  alignment: Alignment.centerLeft,
                  child: Row(
                    children: [
                      const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF0066FF))),
                      const SizedBox(width: 10),
                      Text(
                        'AI sedang menganalisis curhat Anda...',
                        style: GoogleFonts.inter(color: const Color(0xFF64748B), fontSize: 12, fontStyle: FontStyle.italic),
                      ),
                    ],
                  ),
                ),

              // Suggestion Chips
              if (_messages.length <= 2 && !_isLoading)
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
                  child: Row(
                    children: [
                      _buildSuggestionChip('🍜 Makan siang 25rb & bensin 30rb'),
                      const SizedBox(width: 8),
                      _buildSuggestionChip('🤝 Pinjam uang ke Budi 500rb'),
                      const SizedBox(width: 8),
                      _buildSuggestionChip('📱 Bikin target nabung HP 3jt'),
                      const SizedBox(width: 8),
                      _buildSuggestionChip('💰 Setor 100rb tabungan HP'),
                    ],
                  ),
                ),

              // ==================== 3. FLOATING PILL INPUT BAR ====================
              Padding(
                padding: EdgeInsets.fromLTRB(
                  16,
                  4,
                  16,
                  bottomInset > 0
                      ? bottomInset + 8
                      : bottomSafe + (isLandscape ? 14 : 10),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.94),
                          borderRadius: BorderRadius.circular(28),
                          border: Border.all(color: Colors.white, width: 1.5),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF0F172A).withValues(alpha: 0.06),
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: Row(
                          children: [
                            const Icon(Icons.auto_awesome_rounded, color: Color(0xFF6366F1), size: 19),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextField(
                                controller: _textController,
                                style: GoogleFonts.inter(color: const Color(0xFF0F172A), fontSize: 13.5),
                                minLines: 1,
                                maxLines: 4,
                                keyboardType: TextInputType.multiline,
                                textInputAction: TextInputAction.newline,
                                decoration: const InputDecoration(
                                  hintText: 'Curhat transaksi, hutang, tabungan...',
                                  hintMaxLines: 1,
                                  hintStyle: TextStyle(color: Color(0xFF64748B), fontSize: 13),
                                  border: InputBorder.none,
                                  isDense: true,
                                  contentPadding: EdgeInsets.symmetric(vertical: 12),
                                ),
                                onSubmitted: (_) => _sendMessage(),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    GestureDetector(
                      onTap: _isLoading ? null : () => _sendMessage(),
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFF3B82F6), Color(0xFF0066FF)],
                          ),
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF0066FF).withValues(alpha: 0.32),
                              blurRadius: 14,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: const Icon(Icons.send_rounded, color: Colors.white, size: 20),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderCircleBtn({
    required IconData icon,
    required Color color,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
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
          child: Icon(icon, color: color, size: 18),
        ),
      ),
    );
  }

  Widget _buildWelcomeHeroCard() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.055),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Robot Hero Banner (Chat ai.png)
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            child: Image.asset(
              'assets/images/chat_ai_hero.png',
              width: double.infinity,
              height: 132,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                height: 110,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF3B82F6), Color(0xFF0066FF)],
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Halo! Saya MaoneArt AI Assistant 👋✨',
                  style: GoogleFonts.inter(
                    color: const Color(0xFF0F172A),
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Anda bisa curhat tentang segala hal seputar keuangan Anda:',
                  style: GoogleFonts.inter(
                    color: const Color(0xFF475569),
                    fontSize: 12.5,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 12),
                _buildExampleRow(
                  icon: Icons.payments_rounded,
                  iconColor: const Color(0xFF10B981),
                  iconBg: const Color(0xFFD1FAE5),
                  title: 'Pemasukan & Pengeluaran',
                  subtitle: 'Contoh: "Makan siang 25rb & bensin 30rb"',
                  samplePrompt: 'Makan siang 25rb & bensin 30rb',
                ),
                const SizedBox(height: 8),
                _buildExampleRow(
                  icon: Icons.handshake_rounded,
                  iconColor: const Color(0xFFF59E0B),
                  iconBg: const Color(0xFFFEF3C7),
                  title: 'Hutang & Piutang',
                  subtitle: 'Contoh: "Pinjam uang ke Budi 500rb"',
                  samplePrompt: 'Pinjam uang ke Budi 500rb',
                ),
                const SizedBox(height: 8),
                _buildExampleRow(
                  icon: Icons.track_changes_rounded,
                  iconColor: const Color(0xFFEC4899),
                  iconBg: const Color(0xFFFCE7F3),
                  title: 'Target Tabungan & Setoran',
                  subtitle: 'Contoh: "Bikin target nabung beli HP 3jt"',
                  samplePrompt: 'Bikin target nabung beli HP 3jt',
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEEF4FF),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.auto_awesome_rounded, color: Color(0xFF6366F1), size: 18),
                      const SizedBox(width: 10),
                      Expanded(
                        child: RichText(
                          text: TextSpan(
                            style: GoogleFonts.inter(
                              color: const Color(0xFF334155),
                              fontSize: 12,
                              height: 1.35,
                            ),
                            children: const [
                              TextSpan(text: 'Semua akan otomatis saya rangkum dan bisa langsung Anda simpan dengan '),
                              TextSpan(
                                text: '1 klik!',
                                style: TextStyle(color: Color(0xFF2563EB), fontWeight: FontWeight.w700),
                              ),
                            ],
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
    );
  }

  Widget _buildExampleRow({
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required String title,
    required String subtitle,
    required String samplePrompt,
  }) {
    return InkWell(
      onTap: () {
        _textController.text = samplePrompt;
      },
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFF),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE2E8F0).withValues(alpha: 0.7)),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, color: iconColor, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.inter(
                      color: const Color(0xFF0F172A),
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    subtitle,
                    style: GoogleFonts.inter(
                      color: const Color(0xFF64748B),
                      fontSize: 11,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: Color(0xFF94A3B8), size: 18),
          ],
        ),
      ),
    );
  }

  Widget _buildSuggestionChip(String text) {
    return GestureDetector(
      onTap: () => _sendMessage(text),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: Colors.white, width: 1.2),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0F172A).withValues(alpha: 0.045),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Text(
          text,
          style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w500, color: const Color(0xFF1E293B)),
        ),
      ),
    );
  }

  Widget _buildChatBubble(ChatBubbleMessage msg, bool isUser, List<CategoryModel> categories, List<SavingModel> savings, List<DebtModel> debts) {
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.84),
        child: Column(
          crossAxisAlignment: isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: isUser ? AppTheme.bluePrimary : AppTheme.cardBg,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(18),
                  topRight: const Radius.circular(18),
                  bottomLeft: isUser ? const Radius.circular(18) : const Radius.circular(4),
                  bottomRight: isUser ? const Radius.circular(4) : const Radius.circular(18),
                ),
                border: isUser ? null : Border.all(color: AppTheme.borderLight),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Text(
                msg.text,
                style: GoogleFonts.plusJakartaSans(
                  color: isUser ? Colors.white : AppTheme.textDark,
                  fontSize: 13.5,
                  height: 1.45,
                ),
              ),
            ),

            // Detected Transactions Action Card
            if (!isUser && msg.detectedTransactions.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: GlassCard(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.bolt_rounded, color: Color(0xFFD97706), size: 16),
                          const SizedBox(width: 6),
                          Text(
                            '${msg.detectedTransactions.length} CATATAN TERDETEKSI',
                            style: GoogleFonts.plusJakartaSans(
                              color: const Color(0xFFD97706),
                              fontWeight: FontWeight.w800,
                              fontSize: 11,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      for (final tx in msg.detectedTransactions)
                        _buildDetectedTransactionItem(tx),
                      const SizedBox(height: 6),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: (_isSaving || msg.detectedTransactions.every((t) => t.isSaved))
                              ? null
                              : () => _saveTransactions(msg.detectedTransactions, categories, savings, debts),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.greenMain,
                            foregroundColor: Colors.white,
                            disabledBackgroundColor: const Color(0xFFE2E8F0),
                            disabledForegroundColor: AppTheme.textMuted,
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            elevation: 0,
                          ),
                          icon: _isSaving
                              ? const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                )
                              : Icon(
                                  msg.detectedTransactions.every((t) => t.isSaved)
                                      ? Icons.check_circle_rounded
                                      : Icons.save_rounded,
                                  size: 16,
                                ),
                          label: Text(
                            _isSaving
                                ? 'Menyimpan ke Database...'
                                : (msg.detectedTransactions.every((t) => t.isSaved)
                                    ? 'Semua Catatan Telah Disimpan ✅'
                                    : 'Simpan ke Catatan Keuangan'),
                            style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 12),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetectedTransactionItem(ParsedTransaction tx) {
    IconData iconData;
    Color iconColor;
    Color iconBg;
    String badgeLabel;
    String mainTitle;
    String subTitle;
    String amountPrefix;
    double displayAmount = tx.amount;

    if (tx.type == 'pemasukan') {
      iconData = Icons.arrow_downward_rounded;
      iconColor = AppTheme.greenMain;
      iconBg = AppTheme.greenSoft;
      badgeLabel = 'Pemasukan';
      mainTitle = tx.note;
      subTitle = tx.categoryName;
      amountPrefix = '+';
    } else if (tx.type == 'pengeluaran') {
      iconData = Icons.arrow_upward_rounded;
      iconColor = AppTheme.redMain;
      iconBg = AppTheme.redSoft;
      badgeLabel = 'Pengeluaran';
      mainTitle = tx.note;
      subTitle = tx.categoryName;
      amountPrefix = '-';
    } else if (tx.type == 'bayar_hutang') {
      iconData = Icons.receipt_long_rounded;
      iconColor = AppTheme.redMain;
      iconBg = AppTheme.redSoft;
      badgeLabel = 'Bayar Hutang';
      mainTitle = 'Bayar ke ${tx.personName ?? "Pemberi Pinjaman"}';
      subTitle = tx.note;
      amountPrefix = '-';
    } else if (tx.type == 'hutang') {
      iconData = Icons.handshake_rounded;
      iconColor = const Color(0xFFD97706);
      iconBg = const Color(0xFFFEF3C7);
      badgeLabel = 'Hutang Saya';
      mainTitle = 'Hutang ke ${tx.personName ?? "Pihak Lain"}';
      subTitle = tx.note;
      amountPrefix = '';
    } else if (tx.type == 'piutang') {
      iconData = Icons.account_balance_wallet_rounded;
      iconColor = AppTheme.bluePrimary;
      iconBg = AppTheme.blueLight;
      badgeLabel = 'Piutang';
      mainTitle = 'Piutang di ${tx.personName ?? "Pihak Lain"}';
      subTitle = tx.note;
      amountPrefix = '';
    } else if (tx.type == 'target_tabungan') {
      iconData = Icons.savings_rounded;
      iconColor = const Color(0xFF8B5CF6);
      iconBg = const Color(0xFFEDE9FE);
      badgeLabel = 'Target Tabungan';
      mainTitle = tx.targetName ?? 'Target Impian';
      subTitle = tx.note;
      amountPrefix = 'Target ';
      displayAmount = tx.targetAmount != null && tx.targetAmount! > 0 ? tx.targetAmount! : tx.amount;
    } else {
      // setoran_tabungan
      iconData = Icons.add_circle_rounded;
      iconColor = const Color(0xFF059669);
      iconBg = const Color(0xFFD1FAE5);
      badgeLabel = 'Setoran Tabungan';
      mainTitle = 'Setor ke ${tx.targetName ?? "Tabungan"}';
      subTitle = tx.note;
      amountPrefix = '+';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.borderLight),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: iconBg,
              shape: BoxShape.circle,
            ),
            child: Icon(iconData, color: iconColor, size: 14),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                      decoration: BoxDecoration(
                        color: iconBg,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        badgeLabel,
                        style: GoogleFonts.plusJakartaSans(color: iconColor, fontSize: 9, fontWeight: FontWeight.bold),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE2E8F0),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.calendar_today_rounded, size: 8.5, color: Color(0xFF64748B)),
                          const SizedBox(width: 2.5),
                          Text(
                            AppDateFormatter.formatShort(tx.date),
                            style: GoogleFonts.plusJakartaSans(color: const Color(0xFF475569), fontSize: 8.5, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        mainTitle,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 11.5, color: AppTheme.textDark),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  subTitle,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.plusJakartaSans(color: AppTheme.textMuted, fontSize: 10),
                ),
              ],
            ),
          ),
          Text(
            '$amountPrefix${CurrencyFormatter.formatRupiah(displayAmount)}',
            style: GoogleFonts.plusJakartaSans(
              color: iconColor,
              fontWeight: FontWeight.w800,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
