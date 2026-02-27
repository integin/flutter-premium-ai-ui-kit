
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../../core/utils/responsive_helper.dart';

/// Ada verisi modeli
class IslandData {
  final String id;
  final String title;
  final String subtitle;
  final String imagePath;
  final String buttonText;
  final IconData buttonIcon;
  final Color accentColor;
  final bool requiresLogin;
  final String sideLabel;

  const IslandData({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.imagePath,
    required this.buttonText,
    required this.buttonIcon,
    required this.accentColor,
    this.requiresLogin = false,
    this.sideLabel = '',
  });
}

/// Smooth 3-Ada Carousel - Final Version
class IslandCarousel extends StatefulWidget {
  final List<IslandData> islands;
  final int initialIndex;
  final Function(int index) onIndexChanged;
  final Widget? Function(IslandData island)? centerImageBuilder;

  const IslandCarousel({
    super.key,
    required this.islands,
    this.initialIndex = 1,
    required this.onIndexChanged,
    this.centerImageBuilder,
  });

  @override
  State<IslandCarousel> createState() => _IslandCarouselState();
}

class _IslandCarouselState extends State<IslandCarousel>
    with TickerProviderStateMixin {
  late int _currentIndex;
  late AnimationController _animController;
  late AnimationController _floatController;

  // Animasyonlu değerler
  late double _animatedIndex;
  double _dragStartX = 0;
  double _dragDelta = 0;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _animatedIndex = widget.initialIndex.toDouble();

    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );

    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2500),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _animController.dispose();
    _floatController.dispose();
    super.dispose();
  }

  void _animateToIndex(int targetIndex) {
    final startValue = _animatedIndex;
    final endValue = targetIndex.toDouble();

    _animController.reset();

    _animController.addListener(() {
      setState(() {
        _animatedIndex =
            startValue +
            (endValue - startValue) *
                Curves.easeOutCubic.transform(_animController.value);
      });
    });

    _animController.forward().then((_) {
      _animController.removeListener(() {});
      setState(() {
        _animatedIndex = endValue;
        _currentIndex = targetIndex;
      });
      widget.onIndexChanged(targetIndex);
    });
  }

  void _onPanStart(DragStartDetails details) {
    _dragStartX = details.localPosition.dx;
    _animController.stop();
  }

  void _onPanUpdate(DragUpdateDetails details) {
    final screenWidth = MediaQuery.of(context).size.width;
    _dragDelta = (details.localPosition.dx - _dragStartX) / screenWidth;

    setState(() {
      // Drag sırasında index'i güncelle
      _animatedIndex = (_currentIndex - _dragDelta * 1.5).clamp(
        0.0,
        (widget.islands.length - 1).toDouble(),
      );
    });
  }

  void _onPanEnd(DragEndDetails details) {
    final velocity = details.velocity.pixelsPerSecond.dx;

    int targetIndex = _currentIndex;

    // Velocity veya drag miktarına göre hedef belirle
    if (velocity > 300 || _dragDelta > 0.15) {
      targetIndex = (_currentIndex - 1).clamp(0, widget.islands.length - 1);
    } else if (velocity < -300 || _dragDelta < -0.15) {
      targetIndex = (_currentIndex + 1).clamp(0, widget.islands.length - 1);
    }

    _dragDelta = 0;
    _animateToIndex(targetIndex);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final height = constraints.maxHeight;

        return GestureDetector(
          onPanStart: _onPanStart,
          onPanUpdate: _onPanUpdate,
          onPanEnd: _onPanEnd,
          behavior: HitTestBehavior.opaque,
          child: AnimatedBuilder(
            animation: _floatController,
            builder: (context, _) {
              return Stack(
                clipBehavior: Clip.none,
                children: _buildIslands(width, height),
              );
            },
          ),
        );
      },
    );
  }

  List<Widget> _buildIslands(double width, double height) {
    final List<Widget> islands = [];

    // Tüm adaları çiz (arka plandakiler önce)
    for (int i = 0; i < widget.islands.length; i++) {
      final diff = i - _animatedIndex;

      // Çok uzaktaki adaları çizme
      if (diff.abs() > 1.5) continue;

      islands.add(
        _buildIsland(
          index: i,
          island: widget.islands[i],
          diff: diff,
          width: width,
          height: height,
        ),
      );
    }

    // Z-order: ortadaki en üstte
    islands.sort((a, b) {
      final aKey = (a.key as ValueKey<int>).value;
      final bKey = (b.key as ValueKey<int>).value;
      final aDiff = (aKey - _animatedIndex).abs();
      final bDiff = (bKey - _animatedIndex).abs();
      return bDiff.compareTo(aDiff); // Uzak olan arkada
    });

    return islands;
  }

  Widget _buildIsland({
    required int index,
    required IslandData island,
    required double diff,
    required double width,
    required double height,
  }) {
    // Responsive helper
    final responsive = ResponsiveHelper(context);

    // Pozisyon hesaplama
    final centerX = width / 2;
    final xOffset =
        diff *
        width *
        responsive.value(
          smallPhone: 0.50,
          mediumPhone: 0.55,
          largePhone: 0.55,
          smallTablet: 0.45,
          largeTablet: 0.40,
        ); // Yatay kayma

    // Boyut hesaplama - responsive ada boyutu
    final scale = (1.0 - diff.abs() * 0.25).clamp(0.6, 1.0);
    final baseSize = width * responsive.islandSizeMultiplier;
    final size = baseSize * scale;

    // Opacity
    final opacity = (1.0 - diff.abs() * 0.4).clamp(0.4, 1.0);

    // Dikey pozisyon - yanlardakiler biraz aşağıda
    final yOffset = diff.abs() * 30;

    // Float efekti sadece aktif ada için
    final isActive = diff.abs() < 0.3;
    final floatOffset = isActive ? _floatController.value * 12 : 0.0;

    final left = centerX + xOffset - size / 2;
    // Top pozisyonunu biraz daha aşağı çekerek (center'a yaklaştırarak) taşmayı önle
    final top = (height - size) / 2 + yOffset - floatOffset + (isActive ? size * 0.05 : 0);

    return Positioned(
      key: ValueKey<int>(index),
      left: left,
      top: top,
      width: size,
      height: size,
      child: Opacity(
        opacity: opacity,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // 1. Temas Gölgesi (Contact Shadow) - Adanın altında, bulutların üstünde
            Positioned(
              bottom: -size * 0.1,
              left: size * 0.1,
              right: size * 0.1,
              child: _buildContactShadow(size, diff.abs(), isActive),
            ),

            // 2. Ana Ada Görseli
            _buildIslandImage(island),

            // 3. Entegre Tipografi Overlay (Sadece aktif veya aktif olmaya yakın ada için)
            if (opacity > 0.6)
              Positioned(
                bottom: size * 0.05, // Daha aşağıda - baked-in text'i kapatmaz
                left: 0,
                right: 0,
                child: _buildIslandTypography(island, size, diff.abs()),
              ),
          ],
        ),
      ),
    );
  }

  /// Adanın altındaki gölge
  Widget _buildContactShadow(double islandSize, double diffAbs, bool isActive) {
    final shadowWidth = islandSize * 0.7;
    final shadowHeight = islandSize * 0.12;

    // Uzaklığa göre gölge boyutu ve netliği değişir
    final scale = (1.2 - diffAbs * 0.5).clamp(0.5, 1.2);
    final shadowOpacity = (0.25 - diffAbs * 0.15).clamp(0.0, 0.25);

    return Center(
      child: Container(
        width: shadowWidth * scale,
        height: shadowHeight * scale,
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: shadowOpacity),
              blurRadius: 25,
              spreadRadius: 5,
            ),
          ],
          borderRadius: BorderRadius.all(
            Radius.elliptical(shadowWidth * scale, shadowHeight * scale),
          ),
        ),
      ),
    );
  }

  /// Ada üzerindeki yerelleştirilmiş/sinematik yazı
  Widget _buildIslandTypography(
    IslandData island,
    double islandSize,
    double diffAbs,
  ) {
    // Opacity ve scale animasyonu
    final textOpacity = (1.0 - diffAbs * 4.0).clamp(0.0, 1.0);
    if (textOpacity <= 0) return const SizedBox.shrink();

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // City Title REMOVED - Visual already contains 3D text
          
          // Mood/Subtitle - Lower and subtle
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.3), // Darker contrast for baked image
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.2),
                width: 0.5,
              ),
            ),
            child: Text(
              island.subtitle,
              style: GoogleFonts.poppins(
                fontSize: islandSize * 0.045, // Slightly larger for readability
                fontWeight: FontWeight.w500,
                color: Colors.white,
                letterSpacing: 0.5,
                shadows: [
                   Shadow(
                    color: Colors.black.withValues(alpha: 0.8),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIslandImage(IslandData island) {
    if (widget.centerImageBuilder != null && island.id == 'explore') {
      final custom = widget.centerImageBuilder!(island);
      if (custom != null) return custom;
    }

    if (island.imagePath.startsWith('http')) {
      return CachedNetworkImage(
        imageUrl: island.imagePath,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,
        placeholder: (context, url) => _buildPlaceholder(island),
        errorWidget: (context, url, error) => _buildPlaceholder(island),
      );
    } else {
      return Image.asset(
        island.imagePath,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,
        errorBuilder: (context, error, stackTrace) => _buildPlaceholder(island),
      );
    }
  }

  Widget _buildPlaceholder(IslandData island) {
    IconData iconData;
    switch (island.id) {
      case 'online_match':
        iconData = Icons.public_rounded;
        break;
      case 'friends_play':
        iconData = Icons.people_rounded;
        break;
      default:
        iconData = Icons.explore_rounded;
    }

    return Container(
      decoration: BoxDecoration(
        color: island.accentColor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(40),
        border: Border.all(
          color: island.accentColor.withValues(alpha: 0.35),
          width: 3,
        ),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              iconData,
              size: 90,
              color: island.accentColor.withValues(alpha: 0.65),
            ),
            const SizedBox(height: 12),
            Text(
              island.sideLabel,
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: island.accentColor,
                letterSpacing: 2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Aktif ada için bilgi kartı ve buton - Premium Game UI
class IslandInfoCard extends StatefulWidget {
  final IslandData island;
  final VoidCallback onButtonTap;

  const IslandInfoCard({
    super.key,
    required this.island,
    required this.onButtonTap,
  });

  @override
  State<IslandInfoCard> createState() => _IslandInfoCardState();
}

class _IslandInfoCardState extends State<IslandInfoCard>
    with TickerProviderStateMixin {
  late AnimationController _shimmerController;
  late AnimationController _glowController;

  @override
  void initState() {
    super.initState();
    // Shimmer efekti için
    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2500),
    )..repeat();

    // Glow pulse efekti için
    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _shimmerController.dispose();
    _glowController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final responsive = ResponsiveHelper(context);

    // Responsive font boyutları


    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      transitionBuilder: (child, animation) {
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.1),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        );
      },
      child: KeyedSubtree(
        key: ValueKey(widget.island.id),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: responsive.spacing(
                small: 16,
                medium: 20,
                large: 24,
                tablet: 28,
              ),
            ),
            // Aksiyon butonu - Glow efekti ile
            AnimatedBuilder(
              animation: _glowController,
              builder: (context, child) {
                return _ActionButton(
                  text: widget.island.buttonText,
                  icon: widget.island.buttonIcon,
                  accentColor: widget.island.accentColor,
                  onTap: widget.onButtonTap,
                  glowIntensity: 0.3 + (_glowController.value * 0.2),
                );
              },
            ),
            // CTA altına ekstra boşluk - tab bar ile mesafe
            SizedBox(
              height: responsive.spacing(
                small: 12,
                medium: 14,
                large: 16,
                tablet: 18,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionButton extends StatefulWidget {
  final String text;
  final IconData icon;
  final Color accentColor;
  final VoidCallback onTap;
  final double glowIntensity;

  const _ActionButton({
    required this.text,
    required this.icon,
    required this.accentColor,
    required this.onTap,
    this.glowIntensity = 0.3,
  });

  @override
  State<_ActionButton> createState() => _ActionButtonState();
}

class _ActionButtonState extends State<_ActionButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
    );
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 0.95,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final responsive = ResponsiveHelper(context);

    // Responsive buton boyutları - min/max constraints for flexibility
    final minButtonWidth = responsive.value<double>(
      smallPhone: 200,
      mediumPhone: 220,
      largePhone: 240,
      smallTablet: 260,
      largeTablet: 280,
    );
    final maxButtonWidth = responsive.value<double>(
      smallPhone: 280,
      mediumPhone: 320,
      largePhone: 340,
      smallTablet: 360,
      largeTablet: 400,
    );
    final buttonHeight = responsive.value<double>(
      smallPhone: 56,
      mediumPhone: 60,
      largePhone: 64,
      smallTablet: 68,
      largeTablet: 72,
    );
    final fontSize = responsive.fontSize(
      small: 15,
      medium: 17,
      large: 18,
      tablet: 20,
    );
    final iconSize = responsive.iconSize(
      small: 20,
      medium: 22,
      large: 24,
      tablet: 26,
    );
    final borderRadius = responsive.value<double>(
      smallPhone: 28,
      mediumPhone: 30,
      largePhone: 32,
      smallTablet: 34,
      largeTablet: 36,
    );

    // Vibrant color adjustments for neomorphic effect
    final baseColor = widget.accentColor;
    final lightColor = HSLColor.fromColor(baseColor)
        .withLightness(
          (HSLColor.fromColor(baseColor).lightness + 0.15).clamp(0.0, 0.95),
        )
        .toColor();
    final darkColor = HSLColor.fromColor(baseColor)
        .withLightness(
          (HSLColor.fromColor(baseColor).lightness - 0.15).clamp(0.05, 1.0),
        )
        .toColor();

    return GestureDetector(
      onTapDown: (_) => _controller.forward(),
      onTapUp: (_) {
        _controller.reverse();
        widget.onTap();
      },
      onTapCancel: () => _controller.reverse(),
      child: AnimatedBuilder(
        animation: _scaleAnimation,
        builder: (context, child) =>
            Transform.scale(scale: _scaleAnimation.value, child: child),
        child: Container(
          constraints: BoxConstraints(
            minWidth: minButtonWidth,
            maxWidth: maxButtonWidth,
          ),
          height: buttonHeight,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(borderRadius),
            // Neomorphic soft gradient background
            gradient: LinearGradient(
              colors: [lightColor, baseColor, darkColor],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              // Top-left light shadow (emboss effect)
              BoxShadow(
                color: lightColor.withValues(alpha: 0.6),
                blurRadius: 12,
                offset: const Offset(-4, -4),
              ),
              // Bottom-right dark shadow (depth)
              BoxShadow(
                color: darkColor.withValues(alpha: 0.5),
                blurRadius: 12,
                offset: const Offset(4, 4),
              ),
              // Subtle outer glow for prominence
              BoxShadow(
                color: baseColor.withValues(alpha: widget.glowIntensity * 0.5),
                blurRadius: 20,
                spreadRadius: 2,
                offset: const Offset(0, 0),
              ),
            ],
          ),
          child: Stack(
            children: [
              // Inner highlight edge (top-left)
              Positioned(
                top: 2,
                left: 2,
                right: maxButtonWidth * 0.3,
                bottom: buttonHeight * 0.5,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(borderRadius - 2),
                      topRight: Radius.circular(borderRadius * 0.3),
                    ),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Colors.white.withValues(alpha: 0.4),
                        Colors.white.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ),
              // Content with bold icon
              Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Bold animated icon on the left
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.2),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.1),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Icon(
                        widget.icon,
                        color: Colors.white,
                        size: iconSize,
                      ),
                    ),
                    const SizedBox(width: 14),
                    // Text with strong shadow - flexible to prevent overflow
                    Flexible(
                      child: Text(
                        widget.text,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          fontSize: fontSize,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.2,
                          color: Colors.white,
                          shadows: [
                            Shadow(
                              color: Colors.black.withValues(alpha: 0.5),
                              offset: const Offset(0, 3),
                              blurRadius: 6,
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
      ),
    );
  }
}
