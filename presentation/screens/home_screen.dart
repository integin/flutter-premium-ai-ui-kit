import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/widgets/app_shell.dart';
import '../../../../core/widgets/mesh_gradient_background.dart';
import '../../../../core/widgets/floating_particles.dart';
import '../../../../core/utils/haptic_helper.dart';
import '../../../../config/theme/theme_provider.dart' as theme_provider;
import '../../../profile/presentation/providers/profile_providers.dart';
import '../../../credit/providers/credit_provider.dart';
import '../../../fortune/presentation/providers/fortune_providers.dart';
import '../../../../core/services/ad_service.dart';
import '../providers/settings_provider.dart';
import '../providers/motto_provider.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(currentUserProfileProvider);
    final creditAsync = ref.watch(creditBalanceProvider);
    final isDarkMode = ref.watch(theme_provider.themeModeProvider).value ?? true; // Default dark for mystic theme

    return AppShell(
      currentIndex: 0,
      child: Stack(
        children: [
          // 1. Background Layer
          Positioned.fill(
            child: MeshGradientBackground(isDarkMode: true), // Always mystic background
          ),
          Positioned.fill(
            child: FloatingParticles(isDarkMode: true, particleCount: 20),
          ),

          // 2. Content Layer
          SafeArea(
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                // Header Section
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        profileAsync.when(
                          data: (profile) => Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Hoş Geldin, ${profile?.name ?? 'Yolcu'}! ✨',
                                        style: AppTextStyles.displaySmall.copyWith(
                                          color: Colors.white,
                                          shadows: [
                                            Shadow(
                                              color: AppColors.primary.withOpacity(0.5),
                                              blurRadius: 10,
                                            ),
                                          ],
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ).animate().fadeIn().slideX(),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Mistik dünyaya hazır mısın?',
                                        style: AppTextStyles.bodyMedium.copyWith(
                                          color: AppColors.textSecondary,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ).animate().fadeIn(delay: 200.ms),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 16),
                                // Profile Avatar / Settings
                              GestureDetector(
                                onTap: () => context.go('/profile'),
                                child: Container(
                                  padding: const EdgeInsets.all(2),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: AppColors.primaryGradient,
                                    boxShadow: [
                                      BoxShadow(
                                        color: AppColors.primary.withOpacity(0.4),
                                        blurRadius: 12,
                                      ),
                                    ],
                                  ),
                                  child: CircleAvatar(
                                    radius: 24,
                                    backgroundColor: AppColors.surface,
                                    child: Text(
                                      (profile?.name ?? 'U').substring(0, 1).toUpperCase(),
                                      style: AppTextStyles.titleLarge.copyWith(
                                        color: AppColors.accentGold,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          loading: () => const SizedBox(height: 60),
                          error: (_, __) => const SizedBox.shrink(),
                        ),
                      ],
                    ),
                  ),
                ),

                // Stats Row (Fallar, Puan, Seri)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Consumer(
                      builder: (context, ref, child) {
                        final fortunesAsync = ref.watch(userFortunesProvider);
                        
                        // Calculate stats
                        final totalFortunes = fortunesAsync.value?.length ?? 0;
                        
                        double averageRating = 0;
                        if (fortunesAsync.value != null && fortunesAsync.value!.isNotEmpty) {
                          final ratedFortunes = fortunesAsync.value!.where((f) => f.rating != null).toList();
                          if (ratedFortunes.isNotEmpty) {
                            final totalScore = ratedFortunes.fold<double>(0, (sum, f) {
                              return sum + (f.rating == 'begendi' ? 5.0 : 1.0);
                            });
                            averageRating = totalScore / ratedFortunes.length;
                          }
                        }
                        
                        final streak = profileAsync.value?.loginStreak ?? 1;

                        return Row(
                          children: [
                            Expanded(
                              child: _buildStatCard(
                                icon: Icons.coffee_rounded,
                                label: 'Fallar',
                                value: '$totalFortunes',
                                color: AppColors.primaryLight,
                                delay: 100,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _buildStatCard(
                                icon: Icons.diamond_rounded,
                                label: 'Kredi',
                                value: '${ref.watch(creditBalanceProvider).asData?.value ?? 0}',
                                color: AppColors.accentGold,
                                delay: 200,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _buildStatCard(
                                icon: Icons.bolt_rounded,
                                label: 'Seri',
                                value: '$streak gün',
                                color: AppColors.accentPink,
                                delay: 300,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),

                const SliverToBoxAdapter(child: SizedBox(height: 24)),

                // Kredi Kazan Banner (Video Ad)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: _buildAdBanner(context, ref),
                  ),
                ),

                const SliverToBoxAdapter(child: SizedBox(height: 24)),

                // Günlük Falın (Daily Fortune)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: _buildDailyFortuneCard(ref),
                  ),
                ),

                const SliverToBoxAdapter(child: SizedBox(height: 32)),

                // Fal Çeşitleri Header
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Row(
                      children: [
                        const Icon(Icons.auto_awesome, color: AppColors.accentGold, size: 20),
                        const SizedBox(width: 8),
                        Text(
                          'Fal Çeşitleri',
                          style: AppTextStyles.headlineMedium.copyWith(
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SliverToBoxAdapter(child: SizedBox(height: 16)),

                // Fortune Types Grid
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  sliver: SliverGrid(
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 16,
                      crossAxisSpacing: 16,
                      childAspectRatio: 0.85,
                    ),
                    delegate: SliverChildListDelegate([
                      _buildFortuneTypeCard(
                        context,
                        title: 'Kahve Falı',
                        subtitle: 'Fincanındaki sırlar',
                        icon: Icons.coffee,
                        color: AppColors.coffee,
                        gradient: AppColors.coffeeGradient, // Fallback if needed
                        route: '/fortune-tellers?category=kahve',
                        delay: 400,
                      ),
                      _buildFortuneTypeCard(
                        context,
                        title: 'Tarot Falı',
                        subtitle: 'Kartların mesajı',
                        icon: Icons.style,
                        color: AppColors.tarot,
                        gradient: AppColors.tarotGradient,
                        route: '/fortune-tellers?category=tarot',
                        delay: 500,
                      ),
                      _buildFortuneTypeCard(
                        context,
                        title: 'El Falı',
                        subtitle: 'Kader çizgilerin',
                        icon: Icons.front_hand,
                        color: AppColors.palm,
                        gradient: AppColors.palmGradient,
                        route: '/fortune-tellers?category=el',
                        delay: 600,
                      ),
                      _buildFortuneTypeCard(
                        context,
                        title: 'Rüya Tabiri',
                        subtitle: 'Yakında...',
                        icon: Icons.bedtime,
                        color: Colors.grey,
                        gradient: AppColors.comingSoonGradient,
                        route: null,
                        delay: 700,
                        isLocked: true,
                      ),
                    ]),
                  ),
                ),

                const SliverToBoxAdapter(child: SizedBox(height: 100)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
    required int delay,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface.withOpacity(0.5),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: color.withOpacity(0.3),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 8),
          Text(
            label,
            style: AppTextStyles.labelSmall.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: AppTextStyles.titleLarge.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    ).animate().fadeIn(delay: delay.ms).slideY(begin: 0.2, end: 0);
  }

  void _showRewardedAd(BuildContext context, WidgetRef ref) {
    final rewardAmountAsync = ref.read(adRewardAmountProvider);
    final rewardAmount = rewardAmountAsync.value ?? 15; // Default fallback

    AdService().showRewardedAd(
      onUserEarnedReward: (reward) {
        // Kullanıcıya kredi ver
        ref.read(creditBalanceProvider.notifier).addCredits(rewardAmount);
        
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Tebrikler! $rewardAmount kredi kazandınız. 🎉'),
              backgroundColor: AppColors.success,
            ),
          );
        }
      },
      onAdFailed: (error) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(error),
              backgroundColor: AppColors.error,
            ),
          );
        }
      },
    );
  }

  Widget _buildAdBanner(BuildContext context, WidgetRef ref) {
    return GestureDetector(
      onTap: () {
        HapticHelper.mediumImpact();
        _showRewardedAd(context, ref);
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFD946EF), Color(0xFF8B5CF6)], // Pink to Purple
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFD946EF).withOpacity(0.4),
              blurRadius: 16,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.videocam_rounded, color: Colors.white, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Kredi Kazan!',
                    style: AppTextStyles.titleLarge.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Video izle, +${ref.watch(adRewardAmountProvider).value ?? 15} kredi',
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: Colors.white.withOpacity(0.9),
                    ),
                  ),
                ],
              ),
            ),
            Row(
              children: [
                Text(
                  '+${ref.watch(adRewardAmountProvider).value ?? 15}',
                  style: AppTextStyles.headlineMedium.copyWith(color: Colors.white),
                ),
                const Icon(Icons.chevron_right_rounded, color: Colors.white),
              ],
            ),
          ],
        ),
      ).animate().fadeIn(delay: 300.ms).shimmer(duration: 2000.ms, delay: 1000.ms),
    );
  }

  Widget _buildDailyFortuneCard(WidgetRef ref) {
    final mottoAsync = ref.watch(dailyMottoProvider);

    return mottoAsync.when(
      data: (motto) {
        if (motto == null) return const SizedBox.shrink();

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.format_quote_rounded, color: AppColors.primary, size: 24),
                      const SizedBox(width: 8),
                      Text(
                        'Günün Mottosu',
                        style: AppTextStyles.titleLarge.copyWith(
                          color: AppColors.background, // Dark text on white card
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${DateTime.now().day}.${DateTime.now().month}.${DateTime.now().year}',
                      style: AppTextStyles.labelSmall.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.background.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '"${motto.content}"',
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.background.withOpacity(0.8),
                        fontStyle: FontStyle.italic,
                        height: 1.5,
                        fontSize: 16,
                      ),
                    ),
                    if (motto.author != null && motto.author!.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerRight,
                        child: Text(
                          '- ${motto.author}',
                          style: AppTextStyles.labelSmall.copyWith(
                            color: AppColors.background.withOpacity(0.6),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ).animate().fadeIn(delay: 400.ms).slideY(begin: 0.1, end: 0);
      },
      loading: () => const SizedBox.shrink(), // Or a shimmer loading effect
      error: (_, __) => const SizedBox.shrink(),
    );
  }

  Widget _buildFortuneTypeCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required Gradient gradient,
    required String? route,
    required int delay,
    bool isLocked = false,
  }) {
    return GestureDetector(
      onTap: () {
        if (!isLocked && route != null) {
          HapticHelper.mediumImpact();
          context.go(route);
        }
      },
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              color.withOpacity(0.8),
              color.withOpacity(0.6),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: Colors.white.withOpacity(0.1),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.3),
              blurRadius: 16,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Stack(
          children: [
            // Background Icon (Faded)
            Positioned(
              right: -20,
              bottom: -20,
              child: Icon(
                icon,
                size: 100,
                color: Colors.white.withOpacity(0.1),
              ),
            ),
            
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icon, color: Colors.white, size: 24),
                  ),
                  const Spacer(),
                  Text(
                    title,
                    style: AppTextStyles.titleLarge.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: Colors.white.withOpacity(0.8),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (isLocked)
                    const Icon(Icons.lock_rounded, color: Colors.white54, size: 20)
                  else
                    Row(
                      children: [
                        Text(
                          'Fal Baktır',
                          style: AppTextStyles.labelSmall.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 14),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    ).animate().fadeIn(delay: delay.ms).scale(begin: const Offset(0.9, 0.9));
  }
}
