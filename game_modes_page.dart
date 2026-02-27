import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../l10n/app_localizations.dart';
import 'dart:ui';
import '../../../map/presentation/pages/map_page.dart';
import '../../../multiplayer/presentation/pages/multiplayer_lobby_page.dart';
import '../../../multiplayer/presentation/pages/online_matchmaking_page.dart';
import '../../../profile/presentation/pages/login_page.dart';
import '../../../profile/presentation/pages/register_page.dart';
import '../../../../core/services/joker_service.dart';
import '../../../../core/services/profile_service.dart';
import '../../../../core/services/game_progress_service.dart';
import '../../../../core/services/category_game_service.dart';
import '../../../../shared/widgets/language_selector.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../game/presentation/pages/category_game_page.dart';


/// Anasayfa - Oyun Modları Sayfası
///
/// Kullanıcının farklı oyun modlarını seçebileceği ana sayfa.
/// Glassmorphism tasarım dili ile modern görünüm.
class GameModesPage extends StatefulWidget {
  const GameModesPage({super.key});

  @override
  State<GameModesPage> createState() => _GameModesPageState();
}

class _GameModesPageState extends State<GameModesPage> {
  final JokerService _jokerService = JokerService();
  final ProfileService _profileService = ProfileService();
  final GameProgressService _progressService = GameProgressService();

  // Kategori Carousel için
  int _currentCategoryIndex = 0; // Tarih = 0 (ilk kart)

  @override
  void initState() {
    super.initState();
    _jokerService.addListener(_onJokerChanged);
    _profileService.addListener(_onProfileChanged);
    _progressService.addListener(_onProgressChanged);
    _loadProgress();
  }

  @override
  void dispose() {
    _jokerService.removeListener(_onJokerChanged);
    _profileService.removeListener(_onProfileChanged);
    _progressService.removeListener(_onProgressChanged);
    super.dispose();
  }

  void _onJokerChanged() {
    setState(() {});
  }

  void _onProfileChanged() {
    setState(() {});
  }

  void _onProgressChanged() {
    setState(() {});
  }

  Future<void> _loadProgress() async {
    await _progressService.loadSavedProgress();
    await _progressService.loadRemoteCities();
  }

  /// Tamamlanan şehir sayısını hesapla
  int get _completedCitiesCount {
    return _progressService.cities
        .where((c) => c.status == CityStatus.completed)
        .length;
  }

  /// Toplam şehir sayısı
  int get _totalCitiesCount {
    return _progressService.cities.length;
  }

  /// Arkadaşınla Oyna moduna tıklandığında
  void _onMultiplayerTap() {
    if (_profileService.isLoggedIn) {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (context) => const MultiplayerLobbyPage()),
      );
    } else {
      _showLoginRequiredDialog();
    }
  }

  /// Online Oyna moduna tıklandığında
  void _onOnlinePlayTap() {
    if (_profileService.isLoggedIn) {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (context) => const OnlineMatchmakingPage()),
      );
    } else {
      _showLoginRequiredDialog(isOnline: true);
    }
  }

  /// Giriş gerekli modalı
  void _showLoginRequiredDialog({bool isOnline = false}) {
    final l10n = AppLocalizations.of(context)!;
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: Colors.white,
        title: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: isOnline
                    ? const Color(0xFF7D9A8C).withValues(alpha: 0.15)
                    : const Color(0xFF8A9AAD).withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(
                isOnline ? Icons.public_rounded : Icons.people_rounded,
                color: isOnline
                    ? const Color(0xFF7D9A8C)
                    : const Color(0xFF8A9AAD),
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                l10n.dialog_loginRequired_title,
                style: GoogleFonts.poppins(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF5D4037),
                ),
              ),
            ),
          ],
        ),
        content: Text(
          isOnline
              ? l10n.dialog_loginRequired_contentOnline
              : l10n.dialog_loginRequired_contentFriend,
          style: GoogleFonts.poppins(
            fontSize: 14,
            color: const Color(0xFF8D6E63),
            height: 1.5,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(
              l10n.common_cancel,
              style: GoogleFonts.poppins(
                fontSize: 14,
                color: const Color(0xFF8D6E63),
              ),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              Navigator.of(context).push(
                MaterialPageRoute(builder: (context) => const RegisterPage()),
              );
            },
            child: Text(
              l10n.button_register,
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: const Color(0xFFD4A574),
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              Navigator.of(context).push(
                MaterialPageRoute(builder: (context) => const LoginPage()),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFD4A574),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              l10n.button_login,
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // Arka plan
        Positioned.fill(
          child: Image.asset('assets/images/background.png', fit: BoxFit.cover),
        ),

        // İçerik
        SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Üst Bar
                _buildTopBar(context),

                const SizedBox(height: 28),

                // Başlık
                Text(
                  context.l10n.pageTitle_gameModes,
                  style: GoogleFonts.poppins(
                    fontSize: 26,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF5D4037),
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  context.l10n.subtitle_startAdventure,
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    color: const Color(0xFF8D6E63),
                  ),
                ),

                const SizedBox(height: 20),

                // Dünyayı Keşfet Kartı (Geniş - Glassmorphism)
                _GlassModeCard(
                  title: context.l10n.mode_exploreWorld_title,
                  subtitle: context.l10n.mode_exploreWorld_subtitle,
                  description: context.l10n.mode_exploreWorld_description,
                  iconPath: 'assets/icons/dunyayi_kesfet.png',
                  isLocked: false,
                  isWide: true,
                  showProgress: true,
                  currentLevel: _completedCitiesCount,
                  totalLevels: _totalCitiesCount > 0 ? _totalCitiesCount : 3,
                  onTap: () {
                    Navigator.of(context).push(
                      PageRouteBuilder(
                        pageBuilder: (context, animation, secondaryAnimation) =>
                            const MapPage(),
                        transitionsBuilder:
                            (context, animation, secondaryAnimation, child) {
                              return FadeTransition(
                                opacity: animation,
                                child: child,
                              );
                            },
                        transitionDuration: const Duration(milliseconds: 300),
                      ),
                    );
                  },
                ),

                const SizedBox(height: 14),

                // Yan yana 2 kart - Arkadaşla ve Online
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Arkadaşınla Oyna
                      Expanded(
                        child: _GlassModeCard(
                          title: context.l10n.mode_playWithFriend_title,
                          subtitle: context.l10n.mode_playWithFriend_subtitle,
                          iconPath: 'assets/icons/arkadaslarinla_oyna.png',
                          isLocked: false,
                          isWide: false,
                          isBlueTheme: true,
                          onTap: _onMultiplayerTap,
                        ),
                      ),

                      const SizedBox(width: 14),

                      // Online Oyna
                      Expanded(
                        child: _GlassModeCard(
                          title: context.l10n.mode_onlinePlay_title,
                          subtitle: context.l10n.mode_onlinePlay_subtitle,
                          iconPath: 'assets/ikonlar/online.png',
                          isLocked: false,
                          isWide: false,
                          isGreenTheme: true,
                          onTap: _onOnlinePlayTap,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 28),

                // Kategori Meydan Okumaları Bölümü
                _buildCategorySectionTitle(context),

                const SizedBox(height: 14),

                // 4 Kategori Kartı - Carousel Slider
                _buildCategoryCarousel(context),

                const SizedBox(height: 28),

                // Yakında - Avrupa ve Asya
                Text(
                  'Yakında',
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF8D6E63),
                  ),
                ),

                const SizedBox(height: 10),

                // Yan yana 2 kart - Avrupa ve Asya
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Avrupa Keşfi
                      Expanded(
                        child: _GlassModeCard(
                          title: context.l10n.mode_europeDiscovery_title,
                          subtitle: context.l10n.mode_europeDiscovery_subtitle,
                          iconPath: 'assets/icons/avrupa.png',
                          isLocked: true,
                          isWide: false,
                          comingSoonText: context.l10n.common_comingSoon,
                        ),
                      ),

                      const SizedBox(width: 14),

                      // Asya Bozkırları
                      Expanded(
                        child: _GlassModeCard(
                          title: context.l10n.mode_asiaSteppes_title,
                          subtitle: context.l10n.mode_asiaSteppes_subtitle,
                          iconPath: 'assets/icons/asya.png',
                          isLocked: true,
                          isWide: false,
                          comingSoonText: context.l10n.common_comingSoon,
                        ),
                      ),
                    ],
                  ),
                ),

                // Alt menü için boşluk
                const SizedBox(height: 100),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTopBar(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        // Logo/Başlık - Uygulama iconu ile
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Özel uygulama iconu
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.asset(
                'assets/images/app_icon.png',
                width: 36,
                height: 36,
                fit: BoxFit.cover,
                filterQuality: FilterQuality.high,
                errorBuilder: (context, error, stackTrace) => Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFE8A87C), Color(0xFFD4956A)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.public_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              context.l10n.appName,
              style: GoogleFonts.poppins(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF5D4037),
              ),
            ),
          ],
        ),

        // Sağ taraf - Dil Seçici + Joker göstergesi
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Dil Seçici
            const LanguageSelector(),
            const SizedBox(width: 10),
            // Joker göstergesi
            _JokerIndicator(
              revealLetterCount: _jokerService.revealLetterCount,
              skipCount: _jokerService.skipCount,
              randomHintCount: _jokerService.randomHintCount,
            ),
          ],
        ),
      ],
    );
  }

  /// Kategori bölümü başlığı
  Widget _buildCategorySectionTitle(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 20,
          decoration: BoxDecoration(
            color: const Color(0xFFD4A574),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          context.l10n.category_challenges,
          style: GoogleFonts.poppins(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF5D4037),
          ),
        ),
      ],
    );
  }

  /// 3D Wheel Carousel - Parmakla kaydırmalı, 3 kart görünür
  Widget _buildCategoryCarousel(BuildContext context) {
    final l10n = context.l10n;
    
    // Kategori verileri - Tarih ilk (index 0)
    final categories = [
      _CategoryData(
        type: CategoryType.tarih,
        title: l10n.category_history,
        subtitle: l10n.category_subtitle_random,
        mascotPath: 'assets/mascots/tarih.png',
        themeColor: const Color(0xFF8D6E63),
      ),
      _CategoryData(
        type: CategoryType.sinema,
        title: l10n.category_cinema,
        subtitle: l10n.category_subtitle_random,
        mascotPath: 'assets/mascots/film.png',
        themeColor: const Color(0xFFE53935),
      ),
      _CategoryData(
        type: CategoryType.yemek,
        title: l10n.category_food,
        subtitle: l10n.category_subtitle_random,
        mascotPath: 'assets/mascots/yemek.png',
        themeColor: const Color(0xFFFF9800),
      ),
      _CategoryData(
        type: CategoryType.teknoloji,
        title: l10n.category_technology,
        subtitle: l10n.category_subtitle_random,
        mascotPath: 'assets/mascots/teknoloji.png',
        themeColor: const Color(0xFF7C4DFF),
      ),
    ];

    final int count = categories.length;
    
    // İndeksleri hesapla (infinite loop için modulo)
    int getIndex(int offset) {
      int idx = (_currentCategoryIndex + offset) % count;
      if (idx < 0) idx += count;
      return idx;
    }

    return Column(
      children: [
        // Swipe destekli 3D Carousel
        GestureDetector(
          onHorizontalDragEnd: (details) {
            if (details.primaryVelocity! > 0) {
              // Sağa kaydırma - önceki
              setState(() {
                _currentCategoryIndex = getIndex(-1);
              });
            } else if (details.primaryVelocity! < 0) {
              // Sola kaydırma - sonraki
              setState(() {
                _currentCategoryIndex = getIndex(1);
              });
            }
          },
          child: SizedBox(
            height: 380,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final screenWidth = constraints.maxWidth;
                final cardWidth = screenWidth * 0.50; // Orta kart genişliği
                final sideCardWidth = cardWidth * 0.80; // Yan kartlar daha küçük
                final centerX = (screenWidth - cardWidth) / 2;
                
                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // SOL KART (arkada, küçük, yarım görünür)
                    Positioned(
                      left: -sideCardWidth * 0.20,
                      top: 30,
                      child: GestureDetector(
                        onTap: () => setState(() => _currentCategoryIndex = getIndex(-1)),
                        child: Transform.scale(
                          scale: 0.85,
                          child: Opacity(
                            opacity: 0.6,
                            child: SizedBox(
                              width: sideCardWidth,
                              child: _CategoryCarouselCard(
                                title: categories[getIndex(-1)].title,
                                subtitle: categories[getIndex(-1)].subtitle,
                                mascotPath: categories[getIndex(-1)].mascotPath,
                                themeColor: categories[getIndex(-1)].themeColor,
                                isSmall: true,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),

                    // SAĞ KART (arkada, küçük, yarım görünür)
                    Positioned(
                      right: -sideCardWidth * 0.20,
                      top: 30,
                      child: GestureDetector(
                        onTap: () => setState(() => _currentCategoryIndex = getIndex(1)),
                        child: Transform.scale(
                          scale: 0.85,
                          child: Opacity(
                            opacity: 0.6,
                            child: SizedBox(
                              width: sideCardWidth,
                              child: _CategoryCarouselCard(
                                title: categories[getIndex(1)].title,
                                subtitle: categories[getIndex(1)].subtitle,
                                mascotPath: categories[getIndex(1)].mascotPath,
                                themeColor: categories[getIndex(1)].themeColor,
                                isSmall: true,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),

                    // ORTA KART (önde, büyük, ortalanmış)
                    Positioned(
                      left: centerX,
                      top: 0,
                      child: GestureDetector(
                        onTap: () => _onCategoryTap(
                          categories[_currentCategoryIndex].type,
                          categories[_currentCategoryIndex].title,
                          categories[_currentCategoryIndex].mascotPath,
                          categories[_currentCategoryIndex].themeColor,
                        ),
                        child: SizedBox(
                          width: cardWidth,
                          child: _CategoryCarouselCard(
                            title: categories[_currentCategoryIndex].title,
                            subtitle: categories[_currentCategoryIndex].subtitle,
                            mascotPath: categories[_currentCategoryIndex].mascotPath,
                            themeColor: categories[_currentCategoryIndex].themeColor,
                            isSmall: false,
                          ),
                        ),
                      ),
                    ),

                    // Sol Ok
                    Positioned(
                      left: 4,
                      top: 0,
                      bottom: 40,
                      child: Center(
                        child: GestureDetector(
                          onTap: () => setState(() => _currentCategoryIndex = getIndex(-1)),
                          child: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.15),
                                  blurRadius: 8,
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.chevron_left_rounded,
                              color: Color(0xFF5D4037),
                              size: 24,
                            ),
                          ),
                        ),
                      ),
                    ),

                    // Sağ Ok
                    Positioned(
                      right: 4,
                      top: 0,
                      bottom: 40,
                      child: Center(
                        child: GestureDetector(
                          onTap: () => setState(() => _currentCategoryIndex = getIndex(1)),
                          child: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.15),
                                  blurRadius: 8,
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.chevron_right_rounded,
                              color: Color(0xFF5D4037),
                              size: 24,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),

        const SizedBox(height: 8),

        // Pagination Dots
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(
            count,
            (index) => GestureDetector(
              onTap: () => setState(() => _currentCategoryIndex = index),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: _currentCategoryIndex == index ? 24 : 8,
                height: 8,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  color: _currentCategoryIndex == index
                      ? const Color(0xFFD4A574)
                      : const Color(0xFFD4A574).withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// Kategori kartına tıklandığında
  void _onCategoryTap(
    CategoryType category,
    String categoryName,
    String mascotPath,
    Color themeColor,
  ) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => CategoryGamePage(
          category: category,
          categoryName: categoryName,
          mascotPath: mascotPath,
          themeColor: themeColor,
        ),
      ),
    );
  }
}

/// Glassmorphism Oyun Modu Kartı
class _GlassModeCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String? description;
  final String iconPath;
  final bool isLocked;
  final bool isWide;
  final String? comingSoonText;
  final bool isBlueTheme;
  final bool isGreenTheme;
  final VoidCallback? onTap;
  // Progress bar parametreleri
  final int? currentLevel;
  final int? totalLevels;
  final bool showProgress;

  const _GlassModeCard({
    required this.title,
    required this.subtitle,
    required this.iconPath,
    required this.isLocked,
    required this.isWide,
    this.description,
    this.comingSoonText,
    this.isBlueTheme = false,
    this.isGreenTheme = false,
    this.onTap,
    this.currentLevel,
    this.totalLevels,
    this.showProgress = false,
  });

  @override
  Widget build(BuildContext context) {
    // Tema rengini belirle - Pastel/Premium tonlar
    Color cardColor;
    if (isLocked) {
      cardColor = Colors.white.withValues(alpha: 0.6);
    } else if (isGreenTheme) {
      // Pastel sage arka plan
      cardColor = const Color(0xFFF2F6F4).withValues(alpha: 0.90);
    } else if (isBlueTheme) {
      // Pastel steel arka plan
      cardColor = const Color(0xFFF3F5F7).withValues(alpha: 0.90);
    } else {
      // Varsayılan krem-beyaz
      cardColor = Colors.white.withValues(alpha: 0.88);
    }

    return GestureDetector(
      onTap: isLocked ? null : onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            width: double.infinity,
            padding: EdgeInsets.all(isWide ? 20 : 16),
            decoration: BoxDecoration(
              // Glassmorphism efekti
              color: cardColor,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.6),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: isWide ? _buildWideContent() : _buildCompactContent(),
          ),
        ),
      ),
    );
  }

  Widget _buildWideContent() {
    final textColor = const Color(0xFF5D4037);
    final subtitleColor = const Color(0xFF8D6E63);

    // Tema renklerini belirle - Pastel/Premium tonlar
    Color arrowBgColor;
    Color arrowColor;
    Color progressColor;

    if (isGreenTheme) {
      // Pastel sage green - Online Oyna
      arrowBgColor = const Color(0xFF7D9A8C).withValues(alpha: 0.2);
      arrowColor = const Color(0xFF5C786A);
      progressColor = const Color(0xFF7D9A8C);
    } else if (isBlueTheme) {
      // Pastel steel blue - Arkadaşınla Oyna
      arrowBgColor = const Color(0xFF8A9AAD).withValues(alpha: 0.2);
      arrowColor = const Color(0xFF6B7A8C);
      progressColor = const Color(0xFF8A9AAD);
    } else {
      // Premium warm bronze - Dünyayı Keşfet (Ana CTA)
      arrowBgColor = const Color(0xFFB8956A).withValues(alpha: 0.2);
      arrowColor = const Color(0xFFA07D54);
      progressColor = const Color(0xFFB8956A);
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            // İkon (PNG görsel - şeffaf arkaplan)
            Image.asset(
              iconPath,
              width: 60,
              height: 60,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.high,
              gaplessPlayback: true,
              isAntiAlias: true,
              errorBuilder: (context, error, stackTrace) => Icon(
                Icons.image_not_supported_outlined,
                color: Colors.grey.withValues(alpha: 0.5),
                size: 30,
              ),
            ),

            const SizedBox(width: 16),

            // Metin
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.poppins(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: textColor,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: subtitleColor,
                    ),
                  ),
                  if (description != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      description!,
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        color: subtitleColor.withValues(alpha: 0.8),
                      ),
                    ),
                  ],
                ],
              ),
            ),

            // Sağ taraf - Ok butonu
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: arrowBgColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.arrow_forward_rounded,
                color: arrowColor,
                size: 22,
              ),
            ),
          ],
        ),

        // Progress Bar (showProgress true ise göster)
        if (showProgress && currentLevel != null && totalLevels != null) ...[
          const SizedBox(height: 14),
          _buildProgressBar(progressColor, textColor),
        ],
      ],
    );
  }

  /// İlerleme çubuğu widget'ı
  Widget _buildProgressBar(Color progressColor, Color textColor) {
    final progress = totalLevels! > 0 ? currentLevel! / totalLevels! : 0.0;

    // Alt widget'larda localization'a erişebilmek için Builder kullanıyoruz
    return Builder(
      builder: (context) {
        final l10n = AppLocalizations.of(context)!;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Seviye bilgisi
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  l10n.label_levelProgress(currentLevel ?? 0, totalLevels ?? 1),
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: textColor,
                  ),
                ),
                Text(
                  '${(progress * 100).toInt()}%',
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: textColor.withValues(alpha: 0.7),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            // Progress bar
            Container(
              height: 8,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(4),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: Stack(
                  children: [
                    // Dolgu
                    FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: progress.clamp(0.0, 1.0),
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              progressColor,
                              progressColor.withValues(alpha: 0.8),
                            ],
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                          ),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildCompactContent() {
    final textColor = isLocked
        ? const Color(0xFF9E9E9E)
        : const Color(0xFF5D4037);
    final subtitleColor = isLocked
        ? const Color(0xFFBDBDBD)
        : const Color(0xFF8D6E63);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // İkon (PNG görsel - kutu ile)
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.6),
            borderRadius: BorderRadius.circular(10),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: ColorFiltered(
              colorFilter: isLocked
                  ? const ColorFilter.mode(Colors.grey, BlendMode.saturation)
                  : const ColorFilter.mode(
                      Colors.transparent,
                      BlendMode.multiply,
                    ),
              child: Image.asset(
                iconPath,
                width: 44,
                height: 44,
                fit: BoxFit.cover,
                filterQuality: FilterQuality.high,
                gaplessPlayback: true,
                isAntiAlias: true,
                errorBuilder: (context, error, stackTrace) => Icon(
                  Icons.image_not_supported_outlined,
                  color: Colors.grey.withValues(alpha: 0.5),
                  size: 22,
                ),
              ),
            ),
          ),
        ),

        const SizedBox(height: 10),

        // Başlık
        Text(
          title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.poppins(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: textColor,
            height: 1.2,
          ),
        ),

        const SizedBox(height: 2),

        // Alt başlık
        Text(
          subtitle,
          style: GoogleFonts.poppins(fontSize: 10, color: subtitleColor),
        ),

        // Alt kısım - Yakında badge
        if (isLocked && comingSoonText != null) ...[
          const SizedBox(height: 8),
          _buildComingSoonBadge(),
        ],
      ],
    );
  }

  Widget _buildComingSoonBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFF9E9E9E).withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.lock_rounded, size: 10, color: Color(0xFF9E9E9E)),
          const SizedBox(width: 4),
          Text(
            comingSoonText!,
            style: GoogleFonts.poppins(
              fontSize: 10,
              fontWeight: FontWeight.w500,
              color: const Color(0xFF9E9E9E),
            ),
          ),
        ],
      ),
    );
  }
}

/// Joker Göstergesi - 3 Joker Türü
class _JokerIndicator extends StatelessWidget {
  final int revealLetterCount;
  final int skipCount;
  final int randomHintCount;

  const _JokerIndicator({
    required this.revealLetterCount,
    required this.skipCount,
    required this.randomHintCount,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.85),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.6),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 1. Harf Açma (Turuncu)
              const Icon(
                Icons.lightbulb_outline_rounded,
                color: Color(0xFFFFB74D),
                size: 14,
              ),
              const SizedBox(width: 2),
              Text(
                "$revealLetterCount",
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                  color: const Color(0xFF5D4037),
                ),
              ),
              const SizedBox(width: 6),
              // 2. Soruyu Çöz (Mavi)
              const Icon(
                Icons.check_circle_outline_rounded,
                color: Color(0xFF64B5F6),
                size: 14,
              ),
              const SizedBox(width: 2),
              Text(
                "$skipCount",
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                  color: const Color(0xFF5D4037),
                ),
              ),
              const SizedBox(width: 6),
              // 3. İpucu (Mor)
              const Icon(
                Icons.auto_awesome_rounded,
                color: Color(0xFFBA68C8),
                size: 14,
              ),
              const SizedBox(width: 2),
              Text(
                "$randomHintCount",
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                  color: const Color(0xFF5D4037),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Kategori verisi için helper class
class _CategoryData {
  final CategoryType type;
  final String title;
  final String subtitle;
  final String mascotPath;
  final Color themeColor;

  _CategoryData({
    required this.type,
    required this.title,
    required this.subtitle,
    required this.mascotPath,
    required this.themeColor,
  });
}

/// Carousel için Kategori Kartı - Referans tasarıma uygun
class _CategoryCarouselCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String mascotPath;
  final Color themeColor;
  final bool isSmall;

  const _CategoryCarouselCard({
    required this.title,
    required this.subtitle,
    required this.mascotPath,
    required this.themeColor,
    this.isSmall = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 220,
      margin: const EdgeInsets.symmetric(horizontal: 2, vertical: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Kart içeriği
          Padding(
            padding: const EdgeInsets.only(top: 130, left: 16, right: 16, bottom: 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Başlık
                SizedBox(
                  width: double.infinity,
                  child: Text(
                    title,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF5D4037),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                // Alt yazı
                SizedBox(
                  width: double.infinity,
                  child: Text(
                    subtitle,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: themeColor,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                // Başla butonu
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                  decoration: BoxDecoration(
                    color: themeColor,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: themeColor.withValues(alpha: 0.35),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Text(
                    context.l10n.category_start,
                    style: GoogleFonts.poppins(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Maskot (Taşan - Üstte)
          Positioned(
            top: -40,
            left: 0,
            right: 0,
            child: Center(
              child: Image.asset(
                mascotPath,
                width: 180,
                height: 180,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) => Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    color: themeColor.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.extension_rounded,
                    color: themeColor,
                    size: 60,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
