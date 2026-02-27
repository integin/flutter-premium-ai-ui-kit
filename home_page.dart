import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../../core/services/game_progress_service.dart';
import '../../../../core/services/profile_service.dart';
import '../../../../core/utils/responsive_helper.dart';
import '../../../game/presentation/pages/game_page.dart';
import '../../../profile/presentation/pages/login_page.dart';
import '../../../profile/presentation/pages/register_page.dart';
import '../../../multiplayer/presentation/pages/multiplayer_lobby_page.dart';
import '../../../multiplayer/presentation/pages/online_matchmaking_page.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../widgets/island_carousel.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with TickerProviderStateMixin {
  // Merkezi ilerleme servisi
  final GameProgressService _progressService = GameProgressService();
  final ProfileService _profileService = ProfileService();

  // Aktif ada index'i
  int _currentIslandIndex = 1; // Başlangıçta orta ada (Dünyayı Keşfet)

  // Ada verileri
  late List<IslandData> _islands;

  // Atmosferik animasyonlar
  late AnimationController _cloudController;
  late AnimationController _sparkleController;

  @override
  void initState() {
    super.initState();
    _progressService.addListener(_onProgressChanged);
    _profileService.addListener(_onProfileChanged);

    // Bulut hareketi için
    _cloudController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    )..repeat();

    // Işık parlamaları için
    _sparkleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000),
    )..repeat();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _updateIslands();
  }

  void _updateIslands() {
    final activeCity = _progressService.activeCity;

    _islands = [
      // Sol Ada - Online Maç (Pastel yeşil-gri ton)
      IslandData(
        id: 'online_match',
        title: context.l10n.mode_onlinePlay_title,
        subtitle: context.l10n.home_island_online_subtitle,
        imagePath: context.l10n.home_island_online_image,
        buttonText: context.l10n.button_findOpponent,
        buttonIcon: Icons.public_rounded,
        accentColor: const Color(0xFF7D9A8C), // Pastel sage green
        requiresLogin: true,
        sideLabel: context.l10n.home_sideLabel_online,
      ),
      // Orta Ada - Dünyayı Keşfet (Ana CTA - Premium bronze)
      IslandData(
        id: 'explore',
        title: activeCity.name,
        subtitle: activeCity.moodText,
        imagePath: activeCity.imagePath,
        buttonText: context.l10n.home_island_explore_button,
        buttonIcon: Icons.explore_rounded,
        accentColor: const Color(0xFFB8956A), // Premium warm bronze
        requiresLogin: false,
        sideLabel: context.l10n.home_sideLabel_explore,
      ),
      // Sağ Ada - Arkadaşlarla Oyna (Pastel mavi-gri ton)
      IslandData(
        id: 'friends_play',
        title: context.l10n.mode_playWithFriend_title,
        subtitle: context.l10n.home_island_friends_subtitle,
        imagePath: context.l10n.home_island_friends_image,
        buttonText: context.l10n.home_island_friends_subtitle,
        buttonIcon: Icons.people_rounded,
        accentColor: const Color(0xFF8A9AAD), // Pastel steel blue
        requiresLogin: true,
        sideLabel: context.l10n.home_sideLabel_friends,
      ),
    ];
  }

  void _onProgressChanged() {
    setState(() {
      _updateIslands();
    });
  }

  void _onProfileChanged() {
    setState(() {});
  }

  @override
  void dispose() {
    _progressService.removeListener(_onProgressChanged);
    _profileService.removeListener(_onProfileChanged);
    _cloudController.dispose();
    _sparkleController.dispose();
    super.dispose();
  }

  /// Buton tıklandığında - login kontrolü ve navigasyon
  void _onButtonTapped() {
    final island = _islands[_currentIslandIndex];

    // Login kontrolü
    if (island.requiresLogin && !_profileService.isLoggedIn) {
      _showLoginRequiredDialog(island);
      return;
    }

    // Navigasyon
    switch (island.id) {
      case 'online_match':
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => const OnlineMatchmakingPage(),
          ),
        );
        break;
      case 'explore':
        _navigateToGame();
        break;
      case 'friends_play':
        Navigator.of(context).push(
          MaterialPageRoute(builder: (context) => const MultiplayerLobbyPage()),
        );
        break;
    }
  }

  void _navigateToGame() {
    final activeCity = _progressService.activeCity;
    Navigator.of(context).push<bool>(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => GamePage(
          cityId: activeCity.id,
          cityName: activeCity.name,
          cityMoodText: activeCity.moodText,
          cityImagePath: activeCity.imagePath,
          onGameComplete: (completedCityId, completed) async {
            if (completed) {
              await _progressService.completeCity(completedCityId);
            }
          },
        ),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
        transitionDuration: const Duration(milliseconds: 400),
      ),
    );
  }

  void _showLoginRequiredDialog(IslandData island) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: Colors.white,
        title: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: island.accentColor.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(
                island.buttonIcon,
                color: island.accentColor,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                context.l10n.dialog_loginRequired_title,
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
          island.id == 'explore'
              ? context.l10n.dialog_loginRequired_contentCity
              : (island.id == 'online_match'
                  ? context.l10n.dialog_loginRequired_contentOnline
                  : context.l10n.dialog_loginRequired_contentFriend),
          style: GoogleFonts.poppins(
            fontSize: 14,
            color: const Color(0xFF8D6E63),
            height: 1.5,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              context.l10n.common_cancel,
              style: GoogleFonts.poppins(
                fontSize: 14,
                color: const Color(0xFF8D6E63),
              ),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.of(context).push(
                MaterialPageRoute(builder: (context) => const RegisterPage()),
              );
            },
            child: Text(
              context.l10n.button_register,
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: island.accentColor,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.of(context).push(
                MaterialPageRoute(builder: (context) => const LoginPage()),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: island.accentColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              context.l10n.button_login,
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

  /// Şehir görseli oluştur - lokal veya remote
  Widget _buildCityImage(IslandData island) {
    if (island.imagePath.startsWith('http')) {
      return CachedNetworkImage(
        imageUrl: island.imagePath,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,
        placeholder: (context, url) => const Center(
          child: CircularProgressIndicator(
            color: Color(0xFFD4A574),
            strokeWidth: 2,
          ),
        ),
        errorWidget: (context, url, error) => _buildPlaceholder(),
      );
    } else {
      return Image.asset(
        island.imagePath,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,
        gaplessPlayback: true,
        isAntiAlias: true,
        errorBuilder: (context, error, stackTrace) => _buildPlaceholder(),
      );
    }
  }

  Widget _buildPlaceholder() {
    return Container(
      color: Colors.transparent,
      child: const Center(
        child: Icon(
          Icons.location_city_rounded,
          size: 100,
          color: Color(0xFFD4A574),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentIsland = _islands[_currentIslandIndex];
    final responsive = ResponsiveHelper(context);

    // Alt menü için boşluk (MainNavigationPage'deki AppBottomNavigation için)
    final bottomPadding = responsive.spacing(
      small: 90,
      medium: 100,
      large: 110,
      tablet: 120,
    );
    final contentPadding = responsive.spacing(
      small: 12,
      medium: 24,
      large: 28,
      tablet: 40,
    );

    return Stack(
      fit: StackFit.expand,
      children: [
        // 1. Background Layer
        Positioned.fill(
          child: Container(
            color: const Color(0xFF87CEEB), // Sky blue placeholder
            child: Image.asset(
              'assets/images/background.png',
              fit: BoxFit.cover,
            ),
          ),
        ),

        // 2. Atmosferik Detaylar - Subtil bulut ve ışık efektleri
        _buildAtmosphericEffects(responsive),

        // 3. Ana içerik - ada carousel ve bilgi kartı
        SafeArea(
          child: Padding(
            padding: EdgeInsets.only(bottom: bottomPadding),
            child: Column(
              children: [
                // Üst boşluk
                const SizedBox(height: 16),

                // Ada carousel - BÜYÜK ALAN
                Expanded(
                  child: IslandCarousel(
                    islands: _islands,
                    initialIndex: _currentIslandIndex,
                    onIndexChanged: (index) {
                      setState(() {
                        _currentIslandIndex = index;
                      });
                    },
                    centerImageBuilder: (island) {
                      if (island.id == 'explore') {
                        return _buildCityImage(island);
                      }
                      return null;
                    },
                  ),
                ),

                // Bilgi kartı - adanın hemen altında, kompakt
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: contentPadding),
                  child: IslandInfoCard(
                    island: currentIsland,
                    onButtonTap: _onButtonTapped,
                  ),
                ),

                SizedBox(
                  height: responsive.spacing(
                    small: 8,
                    medium: 12,
                    large: 16,
                    tablet: 20,
                  ),
                ),

                // Sayfa İndikatörü - Dinamik Slider Noktaları
                _buildPageIndicator(responsive),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Pagination/Slider İndikatörü
  Widget _buildPageIndicator(ResponsiveHelper responsive) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(_islands.length, (index) {
        final isActive = index == _currentIslandIndex;
        // Aktif ise adanın rengini al, değilse beyaz opak
        final color = isActive
            ? _islands[index].accentColor
            : Colors.white.withValues(alpha: 0.4);

        return AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          width: isActive ? 28 : 8, // Aktif pill, pasif dot
          height: 8,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
            boxShadow: isActive
                ? [
                    BoxShadow(
                      color: color.withValues(alpha: 0.5),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
        );
      }),
    );
  }

  /// Atmosferik efektler - subtil bulut ve ışık parlamaları
  Widget _buildAtmosphericEffects(ResponsiveHelper responsive) {
    return AnimatedBuilder(
      animation: Listenable.merge([_cloudController, _sparkleController]),
      builder: (context, _) {
        return Stack(
          children: [
            // Subtil bulut hareketi - sol üst
            Positioned(
              top: responsive.spacing(
                small: 60,
                medium: 80,
                large: 100,
                tablet: 120,
              ),
              left: -50 + (_cloudController.value * 30),
              child: Opacity(
                opacity: 0.15,
                child: Container(
                  width: 120,
                  height: 40,
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      colors: [
                        Colors.white.withValues(alpha: 0.8),
                        Colors.white.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // Subtil bulut hareketi - sağ üst
            Positioned(
              top: responsive.spacing(
                small: 100,
                medium: 120,
                large: 140,
                tablet: 160,
              ),
              right: -30 + (_cloudController.value * -20),
              child: Opacity(
                opacity: 0.12,
                child: Container(
                  width: 100,
                  height: 35,
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      colors: [
                        Colors.white.withValues(alpha: 0.7),
                        Colors.white.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // Işık parlamaları - explore adası aktifken
            if (_currentIslandIndex == 1) ...[
              // Sol üst parlama
              Positioned(
                top: responsive.spacing(
                  small: 150,
                  medium: 180,
                  large: 200,
                  tablet: 220,
                ),
                left: responsive.spacing(
                  small: 30,
                  medium: 50,
                  large: 70,
                  tablet: 100,
                ),
                child: _buildSparkle(size: 4, delay: 0),
              ),
              // Sağ parlama
              Positioned(
                top: responsive.spacing(
                  small: 200,
                  medium: 230,
                  large: 260,
                  tablet: 280,
                ),
                right: responsive.spacing(
                  small: 40,
                  medium: 60,
                  large: 80,
                  tablet: 110,
                ),
                child: _buildSparkle(size: 3, delay: 0.3),
              ),
              // Alt parlama
              Positioned(
                bottom: responsive.spacing(
                  small: 250,
                  medium: 280,
                  large: 300,
                  tablet: 340,
                ),
                left: MediaQuery.of(context).size.width * 0.3,
                child: _buildSparkle(size: 3.5, delay: 0.6),
              ),
            ],

            // Hafif atmosferik derinlik - alt gradient
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              height: 150,
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.03),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildSparkle({required double size, required double delay}) {
    final progress = (_sparkleController.value + delay) % 1.0;
    final opacity = math.sin(progress * math.pi) * 0.6;
    final scale = 0.8 + math.sin(progress * math.pi) * 0.4;

    return Transform.scale(
      scale: scale,
      child: Container(
        width: size * 2,
        height: size * 2,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.white.withValues(alpha: opacity),
              blurRadius: size * 3,
              spreadRadius: size * 0.5,
            ),
          ],
        ),
        child: Center(
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: opacity * 0.8),
            ),
          ),
        ),
      ),
    );
  }
}
