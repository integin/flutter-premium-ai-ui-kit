import 'package:flutter/material.dart';
import '../../../../core/widgets/bottom_navigation.dart';
import '../../../home/presentation/pages/game_modes_page.dart';
import '../../../store/presentation/pages/store_page.dart';
import '../../../play/presentation/pages/play_page.dart';
import '../../../leaderboard/presentation/pages/leaderboard_page.dart';
import '../../../profile/presentation/pages/profile_page.dart';

/// Ana Navigasyon Sayfası
///
/// IndexedStack ile tüm ana sayfaları yönetir.
/// Alt menü tüm sayfalarda görünür.
class MainNavigationPage extends StatefulWidget {
  const MainNavigationPage({super.key});

  @override
  State<MainNavigationPage> createState() => _MainNavigationPageState();
}

class _MainNavigationPageState extends State<MainNavigationPage> {
  // Varsayılan olarak Oyna (Play) sekmesi açık
  NavItem _currentItem = NavItem.play;

  // Sayfalar - IndexedStack için
  final List<Widget> _pages = const [
    GameModesPage(), // 0 - Anasayfa (Oyun Modları)
    _StorePageWrapper(), // 1 - Mağaza
    PlayPage(), // 2 - Oyna
    _LeaderboardPageWrapper(), // 3 - Sıralama
    _ProfilePageWrapper(), // 4 - Profil
  ];

  void _onItemTapped(NavItem item) {
    setState(() {
      _currentItem = item;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Sayfa içeriği
          IndexedStack(index: _currentItem.index, children: _pages),

          // Alt menü (tüm sayfalarda görünür)
          AppBottomNavigation(
            currentItem: _currentItem,
            onItemTapped: _onItemTapped,
          ),
        ],
      ),
    );
  }
}

/// Store sayfası wrapper - alt menü olmadan
class _StorePageWrapper extends StatelessWidget {
  const _StorePageWrapper();

  @override
  Widget build(BuildContext context) {
    return const _PageWithoutBottomNav(child: StorePage());
  }
}

/// Leaderboard sayfası wrapper - alt menü olmadan
class _LeaderboardPageWrapper extends StatelessWidget {
  const _LeaderboardPageWrapper();

  @override
  Widget build(BuildContext context) {
    return const _PageWithoutBottomNav(child: LeaderboardPage());
  }
}

/// Profile sayfası wrapper - alt menü olmadan
class _ProfilePageWrapper extends StatelessWidget {
  const _ProfilePageWrapper();

  @override
  Widget build(BuildContext context) {
    return const _PageWithoutBottomNav(child: ProfilePage());
  }
}

/// Alt menü olmadan sayfa gösterici
/// Mevcut sayfaların kendi alt menülerini gizlemek için kullanılır
class _PageWithoutBottomNav extends StatelessWidget {
  final Widget child;

  const _PageWithoutBottomNav({required this.child});

  @override
  Widget build(BuildContext context) {
    // Mevcut sayfaları olduğu gibi göster
    // Alt menü MainNavigationPage tarafından ekleniyor
    return child;
  }
}
