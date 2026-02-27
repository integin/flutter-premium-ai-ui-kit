import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/services/profile_service.dart';
import '../../../../core/services/game_progress_service.dart';
import '../../../../core/services/joker_service.dart';
import 'login_page.dart';
import 'register_page.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/services/locale_service.dart';
import '../../../../features/store/presentation/pages/store_page.dart';

/// Profil Sayfası
///
/// İki mod:
/// 1. Giriş yapılmamış: Kayıt/Giriş prompt'u
/// 2. Giriş yapılmış: Profil dashboard'u
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final ProfileService _profileService = ProfileService();
  final GameProgressService _progressService = GameProgressService();
  final JokerService _jokerService = JokerService();

  @override
  void initState() {
    super.initState();
    _profileService.addListener(_onDataChanged);
    _progressService.addListener(_onDataChanged);
    _jokerService.addListener(_onDataChanged);

    // Profil yükle (eğer giriş yapılmışsa)
    if (_profileService.isLoggedIn) {
      _profileService.loadProfile();
    }
  }

  @override
  void dispose() {
    _profileService.removeListener(_onDataChanged);
    _progressService.removeListener(_onDataChanged);
    _jokerService.removeListener(_onDataChanged);
    super.dispose();
  }

  void _onDataChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Arka plan
          Positioned.fill(
            child: Image.asset(
              'assets/images/background.png',
              fit: BoxFit.cover,
            ),
          ),

          // İçerik
          SafeArea(
            child: Column(
              children: [
                // Üst Bar
                _buildTopBar(context),

                // Ana içerik
                Expanded(
                  child: _profileService.isLoggedIn
                      ? _buildLoggedInView()
                      : _buildLoggedOutView(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          // Boş alan (simetri için)
          const SizedBox(width: 48),

          const Spacer(),

          // Başlık
          Text(
            context.l10n.pageTitle_profile,
            style: GoogleFonts.poppins(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF5D4037),
            ),
          ),

          const Spacer(),

          // Placeholder (simetri için)
          const SizedBox(width: 48),
        ],
      ),
    );
  }

  /// Giriş yapılmamış görünüm
  Widget _buildLoggedOutView() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const SizedBox(height: 40),

          // İkon
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              color: const Color(0xFFD4A574).withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.person_outline_rounded,
              size: 60,
              color: Color(0xFFD4A574),
            ),
          ),

          const SizedBox(height: 32),

          // Başlık
          Text(
            context.l10n.profile_createProfile,
            style: GoogleFonts.poppins(
              fontSize: 24,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF5D4037),
            ),
          ),

          const SizedBox(height: 16),

          // Açıklama
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.8),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: const Color(0xFFD4A574).withValues(alpha: 0.2),
              ),
            ),
            child: Text(
              context.l10n.profile_createProfileDescription,
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 15,
                color: const Color(0xFF8D6E63),
                height: 1.5,
              ),
            ),
          ),

          const SizedBox(height: 40),

          // Kayıt Ol Butonu
          _buildPrimaryButton(
            text: context.l10n.profile_registerWithEmail,
            icon: Icons.email_outlined,
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (context) => const RegisterPage()),
              );
            },
          ),

          const SizedBox(height: 16),

          // Giriş Yap Butonu
          _buildSecondaryButton(
            text: context.l10n.profile_alreadyHaveAccount,
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (context) => const LoginPage()),
              );
            },
          ),

          const SizedBox(height: 32),

          // Bilgi notu
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.info_outline_rounded,
                size: 16,
                color: const Color(0xFF8D6E63).withValues(alpha: 0.6),
              ),
              const SizedBox(width: 8),
              Text(
                context.l10n.profile_playWithoutAccount,
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: const Color(0xFF8D6E63).withValues(alpha: 0.6),
                ),
              ),
            ],
          ),

          const SizedBox(height: 32),

          // Footer - Politika ve Versiyon
          _buildFooter(),

          // Alt menü için boşluk
          const SizedBox(height: 100),
        ],
      ),
    );
  }

  /// Giriş yapılmış görünüm
  Widget _buildLoggedInView() {
    final profile = _profileService.currentProfile;
    final completedCities = _progressService.cities
        .where((c) => c.status == CityStatus.completed)
        .length;
    final totalCities = _progressService.cities.length;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          // Profil Kartı
          _buildProfileCard(profile),

          const SizedBox(height: 20),

          // İstatistikler + Jokerler Yan Yana (Grid)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // İstatistikler (Sol)
              Expanded(child: _buildStatsCard(completedCities, totalCities)),
              const SizedBox(width: 12),
              // Jokerler (Sağ)
              Expanded(child: _buildJokerCard()),
            ],
          ),

          const SizedBox(height: 20),

          // Ayarlar
          _buildSettingsSection(),

          const SizedBox(height: 24),

          // Footer - Politika ve Versiyon
          _buildFooter(),

          // Alt menü için boşluk
          const SizedBox(height: 100),
        ],
      ),
    );
  }

  Widget _buildProfileCard(profile) {
    final avatarId = profile?.avatarId ?? 1;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFD4A574).withValues(alpha: 0.2),
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFD4A574).withValues(alpha: 0.1),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          // Avatar - Tıklanabilir
          GestureDetector(
            onTap: () => _showAvatarPickerDialog(),
            child: Stack(
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: const Color(0xFFD4A574).withValues(alpha: 0.3),
                      width: 3,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFD4A574).withValues(alpha: 0.2),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ClipOval(
                    child: Image.asset(
                      'assets/avatars/$avatarId.png',
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        // Fallback - ismin ilk harfi
                        return Container(
                          color: const Color(
                            0xFFD4A574,
                          ).withValues(alpha: 0.15),
                          child: Center(
                            child: Text(
                              (profile?.displayName ??
                                      context.l10n.leaderboard_anonymous)
                                  .substring(0, 1)
                                  .toUpperCase(),
                              style: GoogleFonts.poppins(
                                fontSize: 28,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFFD4A574),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                // Değiştir ikonu
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: const Color(0xFFD4A574),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: const Icon(
                      Icons.camera_alt_rounded,
                      color: Colors.white,
                      size: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 16),

          // Bilgiler
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  profile?.displayName ?? context.l10n.leaderboard_anonymous,
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF5D4037),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _profileService.userEmail ?? '',
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    color: const Color(0xFF8D6E63),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),

          // Düzenle butonu
          IconButton(
            onPressed: () {
              _showEditNameDialog();
            },
            icon: const Icon(
              Icons.edit_outlined,
              color: Color(0xFF8D6E63),
              size: 20,
            ),
          ),
        ],
      ),
    );
  }

  /// İstatistikler Kartı (Sol)
  Widget _buildStatsCard(int completedCities, int totalCities) {
    final progress = totalCities > 0 ? completedCities / totalCities : 0.0;
    final progressPercent = (progress * 100).toInt();

    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                const Color(0xFF81C784).withValues(alpha: 0.85),
                const Color(0xFF66BB6A).withValues(alpha: 0.75),
              ],
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.3),
              width: 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Başlık
              Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.bar_chart_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    context.l10n.label_statistics,
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Şehir sayısı
              Center(
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '$completedCities',
                          style: GoogleFonts.poppins(
                            fontSize: 36,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            height: 1,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Text(
                            '/$totalCities',
                            style: GoogleFonts.poppins(
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                              color: Colors.white.withValues(alpha: 0.8),
                            ),
                          ),
                        ),
                      ],
                    ),
                    Text(
                      context.l10n.label_citiesCompleted,
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        color: Colors.white.withValues(alpha: 0.9),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // İlerleme çubuğu
              Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        context.l10n.label_progress,
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          color: Colors.white.withValues(alpha: 0.9),
                        ),
                      ),
                      Text(
                        '%$progressPercent',
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Container(
                    height: 8,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: progress,
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Jokerler Kartı (Sağ)
  Widget _buildJokerCard() {
    final revealLetterCount = _jokerService.revealLetterCount;
    final skipCount = _jokerService.skipCount;
    final randomHintCount = _jokerService.randomHintCount;

    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                const Color(0xFFBA68C8).withValues(alpha: 0.85),
                const Color(0xFFAB47BC).withValues(alpha: 0.75),
              ],
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.3),
              width: 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Başlık
              Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.auto_awesome_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    context.l10n.label_jokers,
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Joker listesi
              _buildJokerRow(
                icon: Icons.lightbulb_outline_rounded,
                label: context.l10n.joker_revealLetter,
                count: revealLetterCount,
              ),
              const SizedBox(height: 10),
              _buildJokerRow(
                icon: Icons.check_circle_outline_rounded,
                label: context.l10n.joker_solve,
                count: skipCount,
              ),
              const SizedBox(height: 10),
              _buildJokerRow(
                icon: Icons.bolt_rounded,
                label: context.l10n.joker_hint,
                count: randomHintCount,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildJokerRow({
    required IconData icon,
    required String label,
    required int count,
  }) {
    return Row(
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(7),
          ),
          child: Icon(icon, color: Colors.white, size: 16),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: 12,
              color: Colors.white.withValues(alpha: 0.9),
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.25),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            '$count',
            style: GoogleFonts.poppins(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSettingsSection() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.8),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: const Color(0xFFD4A574).withValues(alpha: 0.2),
            ),
          ),
          child: Column(
            children: [
              _buildSettingItem(
                icon: Icons.language_rounded,
                label: context.l10n.settings_language,
                onTap: () {
                  _showLanguageSelector();
                },
              ),
              Divider(
                height: 1,
                indent: 56,
                endIndent: 16,
                color: const Color(0xFFD4A574).withValues(alpha: 0.15),
              ),
              _buildSettingItem(
                icon: Icons.refresh_rounded,
                label: context.l10n.profile_resetProgress,
                iconColor: const Color(0xFF8D6E63),
                onTap: () {
                  _showResetProgressDialog();
                },
              ),
              Divider(
                height: 1,
                indent: 56,
                endIndent: 16,
                color: const Color(0xFFD4A574).withValues(alpha: 0.15),
              ),
              _buildSettingItem(
                icon: Icons.logout_rounded,
                label: context.l10n.button_logout,
                isDestructive: true,
                onTap: () {
                  _showLogoutDialog();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Footer - Politika Linkleri ve Versiyon
  Widget _buildFooter() {
    // TODO: Bu URL'leri kendi politika sayfalarınızla değiştirin
    const String privacyPolicyUrl = 'https://example.com/privacy';
    const String termsOfServiceUrl = 'https://example.com/terms';
    const String appVersion = '1.0.0';

    return Column(
      children: [
        // Ayırıcı çizgi
        Container(
          width: 60,
          height: 1,
          color: const Color(0xFF8D6E63).withValues(alpha: 0.2),
        ),

        const SizedBox(height: 16),

        // Politika linkleri
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            GestureDetector(
              onTap: () => _openUrl(privacyPolicyUrl),
              child: Text(
                context.l10n.profile_privacyPolicy,
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: const Color(0xFF8D6E63).withValues(alpha: 0.8),
                  decoration: TextDecoration.underline,
                  decorationColor: const Color(
                    0xFF8D6E63,
                  ).withValues(alpha: 0.5),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                '•',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: const Color(0xFF8D6E63).withValues(alpha: 0.5),
                ),
              ),
            ),
            GestureDetector(
              onTap: () => _openUrl(termsOfServiceUrl),
              child: Text(
                context.l10n.profile_termsOfService,
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: const Color(0xFF8D6E63).withValues(alpha: 0.8),
                  decoration: TextDecoration.underline,
                  decorationColor: const Color(
                    0xFF8D6E63,
                  ).withValues(alpha: 0.5),
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 10),

        // Versiyon ve marka
        Text(
          'v$appVersion - ${context.l10n.appName}',
          style: GoogleFonts.poppins(
            fontSize: 11,
            color: const Color(0xFF8D6E63).withValues(alpha: 0.5),
          ),
        ),
      ],
    );
  }

  /// URL açma (şimdilik SnackBar gösteriyor)
  void _openUrl(String url) {
    // TODO: url_launcher paketi eklendiğinde bu fonksiyonu güncelleyin:
    // await launchUrl(Uri.parse(url));

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          context.l10n.profile_openUrlMessage(url),
          style: GoogleFonts.poppins(fontSize: 12),
        ),
        backgroundColor: const Color(0xFFD4A574),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        action: SnackBarAction(
          label: context.l10n.button_copy,
          textColor: Colors.white,
          onPressed: () {
            Clipboard.setData(ClipboardData(text: url));
          },
        ),
      ),
    );
  }

  Widget _buildSettingItem({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool isDestructive = false,
    Color? iconColor,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Row(
          children: [
            Icon(
              icon,
              color: isDestructive
                  ? const Color(0xFFE57373)
                  : (iconColor ?? const Color(0xFF8D6E63)),
              size: 22,
            ),
            const SizedBox(width: 16),
            Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 15,
                color: isDestructive
                    ? const Color(0xFFE57373)
                    : const Color(0xFF5D4037),
              ),
            ),
            const Spacer(),
            Icon(
              Icons.chevron_right_rounded,
              color: const Color(0xFF8D6E63).withValues(alpha: 0.5),
              size: 20,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPrimaryButton({
    required String text,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFD4A574), Color(0xFFE8A87C)],
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFD4A574).withValues(alpha: 0.3),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white, size: 22),
            const SizedBox(width: 12),
            Text(
              text,
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSecondaryButton({
    required String text,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.8),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: const Color(0xFFD4A574).withValues(alpha: 0.3),
          ),
        ),
        child: Center(
          child: Text(
            text,
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: const Color(0xFFD4A574),
            ),
          ),
        ),
      ),
    );
  }

  void _showEditNameDialog() {
    final controller = TextEditingController(
      text: _profileService.currentProfile?.displayName ?? '',
    );

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          context.l10n.dialog_editName_title,
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.w600,
            color: const Color(0xFF5D4037),
          ),
        ),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(
            hintText: context.l10n.profile_displayName,
            hintStyle: GoogleFonts.poppins(
              color: const Color(0xFF8D6E63).withValues(alpha: 0.5),
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: const Color(0xFFD4A574).withValues(alpha: 0.3),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFD4A574)),
            ),
          ),
          style: GoogleFonts.poppins(color: const Color(0xFF5D4037)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              context.l10n.common_cancel,
              style: GoogleFonts.poppins(color: const Color(0xFF8D6E63)),
            ),
          ),
          TextButton(
            onPressed: () async {
              if (controller.text.trim().isNotEmpty) {
                await _profileService.updateProfile(
                  displayName: controller.text.trim(),
                );
                if (context.mounted) Navigator.pop(context);
              }
            },
            child: Text(
              context.l10n.common_save,
              style: GoogleFonts.poppins(
                color: const Color(0xFFD4A574),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showResetProgressDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          context.l10n.dialog_resetProgress_title,
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.w600,
            color: const Color(0xFF5D4037),
          ),
        ),
        content: Text(
          context.l10n.dialog_resetProgress_content,
          style: GoogleFonts.poppins(color: const Color(0xFF8D6E63)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              context.l10n.common_cancel,
              style: GoogleFonts.poppins(color: const Color(0xFF8D6E63)),
            ),
          ),
          TextButton(
            onPressed: () async {
              await _progressService.resetProgress();
              if (!context.mounted) return;
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    context.l10n.toast_progressReset,
                    style: GoogleFonts.poppins(),
                  ),
                  backgroundColor: const Color(0xFFD4A574),
                ),
              );
            },
            child: Text(
              context.l10n.common_reset,
              style: GoogleFonts.poppins(
                color: const Color(0xFFE57373),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showLogoutDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          context.l10n.dialog_logout_title,
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.w600,
            color: const Color(0xFF5D4037),
          ),
        ),
        content: Text(
          context.l10n.dialog_logout_content,
          style: GoogleFonts.poppins(color: const Color(0xFF8D6E63)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              context.l10n.common_cancel,
              style: GoogleFonts.poppins(color: const Color(0xFF8D6E63)),
            ),
          ),
          TextButton(
            onPressed: () async {
              await _profileService.signOut();
              if (context.mounted) Navigator.pop(context);
            },
            child: Text(
              context.l10n.button_logout,
              style: GoogleFonts.poppins(
                color: const Color(0xFFE57373),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Avatar Seçici Dialog
  void _showAvatarPickerDialog() {
    final currentAvatarId = _profileService.currentProfile?.avatarId ?? 1;
    int selectedAvatarId = currentAvatarId;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          contentPadding: const EdgeInsets.all(20),
          title: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: const Color(0xFFD4A574).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.face_rounded,
                  color: Color(0xFFD4A574),
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                context.l10n.dialog_selectAvatar_title,
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF5D4037),
                  fontSize: 18,
                ),
              ),
            ],
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  context.l10n.dialog_selectAvatar_content,
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    color: const Color(0xFF8D6E63),
                  ),
                ),
                const SizedBox(height: 20),
                // Avatar Grid (7 avatar, 4-3 düzeni)
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  alignment: WrapAlignment.center,
                  children: List.generate(7, (index) {
                    final avatarId = index + 1;
                    final isSelected = selectedAvatarId == avatarId;
                    // Avatar 5, 6, 7 premium olsun
                    final isPremiumAvatar = avatarId > 4;
                    final isLocked =
                        isPremiumAvatar && !_profileService.currentProfile!.isPremium;

                    return GestureDetector(
                      onTap: () {
                        if (isLocked) {
                          Navigator.pop(context);
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (context) => const StorePage(),
                            ),
                          );
                          return;
                        }
                        setDialogState(() {
                          selectedAvatarId = avatarId;
                        });
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: 70,
                        height: 70,
                        foregroundDecoration: isLocked
                            ? BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.4),
                                shape: BoxShape.circle,
                              )
                            : null,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isSelected
                                ? const Color(0xFFD4A574)
                                : Colors.transparent,
                            width: 3,
                          ),
                          boxShadow: isSelected
                              ? [
                                  BoxShadow(
                                    color: const Color(0xFFD4A574).withValues(alpha: 0.3),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ]
                              : null,
                        ),
                        child: Stack(
                          children: [
                            ClipOval(
                              child: Image.asset(
                                'assets/avatars/$avatarId.png',
                                width: 64,
                                height: 64,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) {
                                  return Container(
                                    width: 64,
                                    height: 64,
                                    color: const Color(0xFFD4A574).withValues(alpha: 0.2),
                                    child: Center(
                                      child: Text(
                                        '$avatarId',
                                        style: GoogleFonts.poppins(
                                          fontSize: 20,
                                          fontWeight: FontWeight.w600,
                                          color: const Color(0xFFD4A574),
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                            if (isSelected)
                              Positioned(
                                right: 0,
                                bottom: 0,
                                child: Container(
                                  width: 22,
                                  height: 22,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFD4A574),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white,
                                      width: 2,
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.check_rounded,
                                    color: Colors.white,
                                    size: 12,
                                  ),
                                ),
                              ),
                            if (isLocked)
                              const Center(
                                child: Icon(
                                  Icons.lock_outline_rounded,
                                  color: Colors.white,
                                  size: 24,
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                context.l10n.common_cancel,
                style: GoogleFonts.poppins(color: const Color(0xFF8D6E63)),
              ),
            ),
            ElevatedButton(
              onPressed: () async {
                if (selectedAvatarId != currentAvatarId) {
                  await _profileService.updateAvatar(selectedAvatarId);
                }
                if (context.mounted) Navigator.pop(context);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFD4A574),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 10,
                ),
              ),
              child: Text(
                context.l10n.common_save,
                style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // / Dil Seçici Dialog
  void _showLanguageSelector() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.l10n.settings_language,
                style: GoogleFonts.poppins(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF5D4037),
                ),
              ),
              const SizedBox(height: 24),
              _buildLanguageOption('tr', context.l10n.language_turkish),
              const SizedBox(height: 12),
              _buildLanguageOption('en', context.l10n.language_english),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  Widget _buildLanguageOption(String code, String label) {
    final isSelected =
        _profileService.currentProfile?.language == code ||
        (_profileService.currentProfile == null &&
            Localizations.localeOf(context).languageCode == code);

    return ListTile(
      onTap: () async {
        Navigator.pop(context);
        if (isSelected) return;

        // 1. LocaleService'i güncelle
        await LocaleService().setLocale(Locale(code));

        // 2. Eğer giriş yapmışsa profilini güncelle
        if (_profileService.isLoggedIn) {
          await _profileService.updateProfile(language: code);
        }
      },
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFFD4A574).withValues(alpha: 0.1)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
          Icons.language,
          color: isSelected ? const Color(0xFFD4A574) : const Color(0xFF8D6E63),
        ),
      ),
      title: Text(
        label,
        style: GoogleFonts.poppins(
          fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
          color: isSelected ? const Color(0xFF5D4037) : const Color(0xFF8D6E63),
        ),
      ),
      trailing: isSelected
          ? const Icon(Icons.check_circle, color: Color(0xFFD4A574))
          : null,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    );
  }
}
