import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:ui';
import '../extensions/context_extensions.dart';

/// Alt menü sekme türleri
enum NavItem { home, store, play, leaderboard, profile }

/// Ortak Alt Menü Widget'ı
///
/// Tüm sayfalarda kullanılacak glassmorphism tasarımlı alt menü.
/// "Oyna" butonu ortada vurgulu (gradient) olarak gösterilir.
class AppBottomNavigation extends StatelessWidget {
  final NavItem currentItem;
  final Function(NavItem) onItemTapped;

  const AppBottomNavigation({
    super.key,
    required this.currentItem,
    required this.onItemTapped,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 24,
      right: 24,
      bottom: 30,
      height: 70,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(35),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.75),
              borderRadius: BorderRadius.circular(35),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.4),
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
            child: Row(
              children: [
                // Anasayfa - Modern cottage/ev ikonu
                Expanded(
                  child: _NavItem(
                    icon: Icons.cottage_outlined,
                    activeIcon: Icons.cottage_rounded,
                    label: context.l10n.nav_home,
                    isActive: currentItem == NavItem.home,
                    onTap: () => onItemTapped(NavItem.home),
                  ),
                ),
                // Mağaza - Alışveriş çantası
                Expanded(
                  child: _NavItem(
                    icon: Icons.shopping_bag_outlined,
                    activeIcon: Icons.shopping_bag_rounded,
                    label: context.l10n.nav_store,
                    isActive: currentItem == NavItem.store,
                    onTap: () => onItemTapped(NavItem.store),
                  ),
                ),
                // Oyna (Ortada) - Dünya/Globe ikonu
                Expanded(
                  child: _CenterNavItem(
                    isActive: currentItem == NavItem.play,
                    onTap: () => onItemTapped(NavItem.play),
                  ),
                ),
                // Sıralama - Yıldız/ödül
                Expanded(
                  child: _NavItem(
                    icon: Icons.workspace_premium_outlined,
                    activeIcon: Icons.workspace_premium_rounded,
                    label: context.l10n.nav_leaderboard,
                    isActive: currentItem == NavItem.leaderboard,
                    onTap: () => onItemTapped(NavItem.leaderboard),
                  ),
                ),
                // Profil - Modern profil ikonu
                Expanded(
                  child: _NavItem(
                    icon: Icons.account_circle_outlined,
                    activeIcon: Icons.account_circle_rounded,
                    label: context.l10n.nav_profile,
                    isActive: currentItem == NavItem.profile,
                    onTap: () => onItemTapped(NavItem.profile),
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

/// Normal navigasyon öğesi - Şık tasarım
class _NavItem extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Center(
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeInOut,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // İkon - aktifken gradient
              ShaderMask(
                shaderCallback: (bounds) => isActive
                    ? const LinearGradient(
                        colors: [Color(0xFFE8A87C), Color(0xFFD4956A)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ).createShader(bounds)
                    : const LinearGradient(
                        colors: [Color(0xFF9E9E9E), Color(0xFF9E9E9E)],
                      ).createShader(bounds),
                blendMode: BlendMode.srcIn,
                child: Icon(isActive ? activeIcon : icon, size: 24),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: GoogleFonts.poppins(
                  fontSize: 10,
                  fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
                  color: isActive
                      ? const Color(0xFFD4956A)
                      : const Color(0xFF9E9E9E),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Ortadaki vurgulu "Oyna" butonu - Dünya/Globe temalı
class _CenterNavItem extends StatelessWidget {
  final bool isActive;
  final VoidCallback onTap;

  const _CenterNavItem({required this.isActive, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFFE8A87C),
                    Color(0xFFD4956A),
                    Color(0xFFC48450),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                shape: BoxShape.circle,
                boxShadow: [
                  // Dış glow
                  BoxShadow(
                    color: const Color(0xFFD4956A).withValues(alpha: 0.4),
                    blurRadius: 12,
                    spreadRadius: 2,
                    offset: const Offset(0, 4),
                  ),
                  // İç ışık efekti
                  BoxShadow(
                    color: const Color(0xFFE8A87C).withValues(alpha: 0.3),
                    blurRadius: 20,
                    spreadRadius: 4,
                  ),
                ],
                border: Border.all(
                  color: Colors.white.withValues(alpha: isActive ? 0.8 : 0.4),
                  width: isActive ? 2.5 : 2,
                ),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Ana ikon - Dünya
                  const Icon(
                    Icons.public_rounded,
                    color: Colors.white,
                    size: 28,
                  ),
                  // Işıltı efekti (sol üst)
                  Positioned(
                    top: 6,
                    left: 6,
                    child: Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.white.withValues(alpha: 0.6),
                            Colors.white.withValues(alpha: 0.0),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Alt menü için boşluk sağlayan widget
/// Sayfa içeriğinin alt menünün altında kalmaması için kullanılır
class BottomNavSpacer extends StatelessWidget {
  const BottomNavSpacer({super.key});

  @override
  Widget build(BuildContext context) {
    return const SizedBox(height: 100);
  }
}
