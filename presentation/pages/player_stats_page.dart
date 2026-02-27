import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:ui';
import '../../../../core/services/player_stats_service.dart';
import '../../data/models/player_stats.dart';
import '../../../../core/extensions/context_extensions.dart';

/// Oyuncu İstatistikleri Sayfası
///
/// ELO rating, maç geçmişi, seviye ve liderlik tablosu gösterir.
class PlayerStatsPage extends StatefulWidget {
  const PlayerStatsPage({super.key});

  @override
  State<PlayerStatsPage> createState() => _PlayerStatsPageState();
}

class _PlayerStatsPageState extends State<PlayerStatsPage>
    with SingleTickerProviderStateMixin {
  final PlayerStatsService _statsService = PlayerStatsService();

  late TabController _tabController;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);

    await Future.wait([
      _statsService.loadMyStats(),
      _statsService.loadMatchHistory(),
      _statsService.loadLeaderboard(),
    ]);

    if (mounted) {
      setState(() => _isLoading = false);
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
                _buildTopBar(),

                // Tab Bar
                _buildTabBar(),

                // Tab İçerikleri
                Expanded(
                  child: _isLoading
                      ? const Center(
                          child: CircularProgressIndicator(
                            color: Color(0xFFD4A574),
                          ),
                        )
                      : TabBarView(
                          controller: _tabController,
                          children: [
                            _buildStatsTab(),
                            _buildHistoryTab(),
                            _buildLeaderboardTab(),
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

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          _buildGlassButton(
            onTap: () => Navigator.pop(context),
            child: const Icon(
              Icons.arrow_back_rounded,
              color: Color(0xFF5D4037),
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          Text(
            context.l10n.stats_title,
            style: GoogleFonts.poppins(
              fontSize: 22,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF5D4037),
            ),
          ),
          const Spacer(),
          _buildGlassButton(
            onTap: _loadData,
            child: const Icon(
              Icons.refresh_rounded,
              color: Color(0xFF5D4037),
              size: 24,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabBar() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(16),
      ),
      child: TabBar(
        controller: _tabController,
        indicator: BoxDecoration(
          color: const Color(0xFFD4A574),
          borderRadius: BorderRadius.circular(12),
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        indicatorPadding: const EdgeInsets.all(4),
        labelColor: Colors.white,
        unselectedLabelColor: const Color(0xFF8D6E63),
        labelStyle: GoogleFonts.poppins(
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelStyle: GoogleFonts.poppins(
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
        tabs: [
          Tab(text: context.l10n.stats_tabGeneral),
          Tab(text: context.l10n.stats_tabHistory),
          Tab(text: context.l10n.stats_tabRanking),
        ],
      ),
    );
  }

  // ==================== STATS TAB ====================

  Widget _buildStatsTab() {
    final stats = _statsService.myStats;

    if (stats == null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.bar_chart_rounded,
              size: 64,
              color: Color(0xFFD4A574),
            ),
            const SizedBox(height: 16),
            Text(
              context.l10n.stats_noStats,
              style: GoogleFonts.poppins(
                fontSize: 16,
                color: const Color(0xFF8D6E63),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              context.l10n.stats_noStatsDesc,
              style: GoogleFonts.poppins(
                fontSize: 14,
                color: const Color(0xFFBDBDBD),
              ),
            ),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // ELO ve Rütbe Kartı
          _buildEloCard(stats),

          const SizedBox(height: 16),

          // Seviye Kartı
          _buildLevelCard(stats),

          const SizedBox(height: 16),

          // İstatistik Grid
          _buildStatsGrid(stats),

          const SizedBox(height: 16),

          // Seri Kartı
          _buildStreakCard(stats),
        ],
      ),
    );
  }

  Widget _buildEloCard(PlayerStats stats) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Color(stats.rankColor).withValues(alpha: 0.2),
            Color(stats.rankColor).withValues(alpha: 0.1),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Color(stats.rankColor).withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        children: [
          // Rütbe İkonu
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: Color(stats.rankColor).withValues(alpha: 0.2),
              shape: BoxShape.circle,
              border: Border.all(color: Color(stats.rankColor), width: 3),
            ),
            child: Center(
              child: Text(
                _getRankEmoji(stats.rank),
                style: const TextStyle(fontSize: 36),
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Rütbe Adı
          Text(
            context.localizeRank(stats.rank),
            style: GoogleFonts.poppins(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: Color(stats.rankColor),
            ),
          ),

          const SizedBox(height: 4),

          // ELO Rating
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.star_rounded,
                color: Color(0xFFFFB74D),
                size: 24,
              ),
              const SizedBox(width: 8),
              Text(
                '${stats.eloRating} ELO',
                style: GoogleFonts.poppins(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF5D4037),
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          // En Yüksek ELO
          Text(
            context.l10n.stats_highestElo(stats.highestElo),
            style: GoogleFonts.poppins(
              fontSize: 14,
              color: const Color(0xFF8D6E63),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLevelCard(PlayerStats stats) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFD4A574).withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              // Seviye Badge
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFD4A574), Color(0xFFE8A87C)],
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Center(
                  child: Text(
                    '${stats.level}',
                    style: GoogleFonts.poppins(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),

              const SizedBox(width: 16),

              // Seviye Bilgisi
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${context.l10n.label_level} ${stats.level}',
                      style: GoogleFonts.poppins(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF5D4037),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${stats.xp} XP',
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        color: const Color(0xFF8D6E63),
                      ),
                    ),
                  ],
                ),
              ),

              // Sonraki Seviye
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    context.l10n.label_nextLevel,
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: const Color(0xFF8D6E63),
                    ),
                  ),
                  Text(
                    '${stats.xpToNextLevel} XP',
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFFD4A574),
                    ),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 12),

          // İlerleme Çubuğu
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: stats.levelProgress,
              backgroundColor: const Color(0xFFD4A574).withValues(alpha: 0.2),
              valueColor: const AlwaysStoppedAnimation<Color>(
                Color(0xFFD4A574),
              ),
              minHeight: 8,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsGrid(PlayerStats stats) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFD4A574).withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n.stats_gameStats,
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF5D4037),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildStatItem(
                  context.l10n.label_totalMatches,
                  '${stats.totalGames}',
                  Icons.sports_esports_rounded,
                  const Color(0xFF64B5F6),
                ),
              ),
              Expanded(
                child: _buildStatItem(
                  context.l10n.label_wins,
                  '${stats.wins}',
                  Icons.emoji_events_rounded,
                  const Color(0xFF81C784),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildStatItem(
                  context.l10n.label_losses,
                  '${stats.losses}',
                  Icons.sentiment_dissatisfied_rounded,
                  const Color(0xFFE57373),
                ),
              ),
              Expanded(
                child: _buildStatItem(
                  context.l10n.label_draws,
                  '${stats.draws}',
                  Icons.handshake_rounded,
                  const Color(0xFFFFB74D),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildStatItem(
                  context.l10n.label_winRate,
                  '${stats.winRate.toStringAsFixed(1)}%',
                  Icons.percent_rounded,
                  const Color(0xFFBA68C8),
                ),
              ),
              Expanded(
                child: _buildStatItem(
                  context.l10n.stats_solvedWords,
                  '${stats.totalWordsSolved}',
                  Icons.spellcheck_rounded,
                  const Color(0xFF4DB6AC),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 8),
          Text(
            value,
            style: GoogleFonts.poppins(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF5D4037),
            ),
          ),
          Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: 11,
              color: const Color(0xFF8D6E63),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildStreakCard(PlayerStats stats) {
    final isWinStreak = stats.currentStreak > 0;
    final streakColor = isWinStreak
        ? const Color(0xFF81C784)
        : const Color(0xFFE57373);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFD4A574).withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        children: [
          // Mevcut Seri
          Expanded(
            child: Column(
              children: [
                Icon(
                  isWinStreak
                      ? Icons.local_fire_department_rounded
                      : Icons.trending_down_rounded,
                  color: streakColor,
                  size: 32,
                ),
                const SizedBox(height: 8),
                Text(
                  '${stats.currentStreak.abs()}',
                  style: GoogleFonts.poppins(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: streakColor,
                  ),
                ),
                Text(
                  isWinStreak ? context.l10n.label_winStreak : context.l10n.label_lossStreak,
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    color: const Color(0xFF8D6E63),
                  ),
                ),
              ],
            ),
          ),

          Container(
            width: 1,
            height: 60,
            color: const Color(0xFFD4A574).withValues(alpha: 0.3),
          ),

          // En İyi Seri
          Expanded(
            child: Column(
              children: [
                const Icon(
                  Icons.military_tech_rounded,
                  color: Color(0xFFFFB74D),
                  size: 32,
                ),
                const SizedBox(height: 8),
                Text(
                  '${stats.bestWinStreak}',
                  style: GoogleFonts.poppins(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFFFFB74D),
                  ),
                ),
                Text(
                  context.l10n.label_bestWinStreak,
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    color: const Color(0xFF8D6E63),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==================== HISTORY TAB ====================

  Widget _buildHistoryTab() {
    final history = _statsService.matchHistory;

    if (history.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.history_rounded,
              size: 64,
              color: Color(0xFFD4A574),
            ),
            const SizedBox(height: 16),
            Text(
              context.l10n.stats_noHistory,
              style: GoogleFonts.poppins(
                fontSize: 16,
                color: const Color(0xFF8D6E63),
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: history.length,
      itemBuilder: (context, index) {
        return _buildMatchHistoryItem(history[index]);
      },
    );
  }

  Widget _buildMatchHistoryItem(MatchHistory match) {
    final odaKodu = _statsService.userId ?? '';
    final didWin = match.didWin(odaKodu);
    final isDraw = match.isDraw;
    final eloChange = match.eloChangeFor(odaKodu);
    final myScore = match.scoreFor(odaKodu);
    final opponentNameRaw = match.opponentNameFor(odaKodu);
    final opponentName =
        opponentNameRaw.isEmpty
            ? context.l10n.multiplayer_opponent
            : opponentNameRaw;

    final opponentScore = odaKodu == match.player1Id
        ? match.player2Score
        : match.player1Score;

    Color resultColor;
    String resultText;
    IconData resultIcon;

    if (isDraw) {
      resultColor = const Color(0xFFFFB74D);
      resultText = context.l10n.multiplayer_result_draw;
      resultIcon = Icons.handshake_rounded;
    } else if (didWin) {
      resultColor = const Color(0xFF81C784);
      resultText = context.l10n.multiplayer_result_won;
      resultIcon = Icons.emoji_events_rounded;
    } else {
      resultColor = const Color(0xFFE57373);
      resultText = context.l10n.multiplayer_result_lost;
      resultIcon = Icons.sentiment_dissatisfied_rounded;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: resultColor.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          // Sonuç İkonu
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: resultColor.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(resultIcon, color: resultColor, size: 24),
          ),

          const SizedBox(width: 12),

          // Maç Bilgisi
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'vs $opponentName',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF5D4037),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$resultText • $myScore - $opponentScore',
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    color: resultColor,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  _formatDate(match.playedAt),
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    color: const Color(0xFFBDBDBD),
                  ),
                ),
              ],
            ),
          ),

          // ELO Değişimi
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: eloChange >= 0
                  ? const Color(0xFF81C784).withValues(alpha: 0.15)
                  : const Color(0xFFE57373).withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '${eloChange >= 0 ? '+' : ''}$eloChange',
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: eloChange >= 0
                    ? const Color(0xFF81C784)
                    : const Color(0xFFE57373),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==================== LEADERBOARD TAB ====================

  Widget _buildLeaderboardTab() {
    final leaderboard = _statsService.leaderboard;

    if (leaderboard.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.leaderboard_rounded,
              size: 64,
              color: Color(0xFFD4A574),
            ),
            const SizedBox(height: 16),
            Text(
              context.l10n.stats_noLeaderboard,
              style: GoogleFonts.poppins(
                fontSize: 16,
                color: const Color(0xFF8D6E63),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              context.l10n.stats_minGamesHint(5),
              style: GoogleFonts.poppins(
                fontSize: 14,
                color: const Color(0xFFBDBDBD),
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: leaderboard.length,
      itemBuilder: (context, index) {
        return _buildLeaderboardItem(leaderboard[index]);
      },
    );
  }

  Widget _buildLeaderboardItem(LeaderboardEntry entry) {
    final isMe = entry.odaKodu == _statsService.userId;

    Color rankColor;
    if (entry.rank == 1) {
      rankColor = const Color(0xFFFFD700);
    } else if (entry.rank == 2) {
      rankColor = const Color(0xFFC0C0C0);
    } else if (entry.rank == 3) {
      rankColor = const Color(0xFFCD7F32);
    } else {
      rankColor = const Color(0xFF8D6E63);
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isMe
            ? const Color(0xFFD4A574).withValues(alpha: 0.15)
            : Colors.white.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isMe
              ? const Color(0xFFD4A574)
              : const Color(0xFFD4A574).withValues(alpha: 0.2),
          width: isMe ? 2 : 1,
        ),
      ),
      child: Row(
        children: [
          // Sıralama
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: rankColor.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: entry.rank <= 3
                  ? Text(
                      _getRankMedal(entry.rank),
                      style: const TextStyle(fontSize: 18),
                    )
                  : Text(
                      '${entry.rank}',
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: rankColor,
                      ),
                    ),
            ),
          ),

          const SizedBox(width: 12),

          // Oyuncu Bilgisi
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      entry.displayName.isEmpty
                          ? context.l10n.leaderboard_anonymous
                          : entry.displayName,
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF5D4037),
                      ),
                    ),
                    if (isMe) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFD4A574),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          context.l10n.leaderboard_me,
                          style: GoogleFonts.poppins(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                Text(
                  'Lv.${entry.level} • ${entry.wins}W ${entry.losses}L',
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    color: const Color(0xFF8D6E63),
                  ),
                ),
              ],
            ),
          ),

          // ELO
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${entry.eloRating}',
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF5D4037),
                ),
              ),
              Text(
                'ELO',
                style: GoogleFonts.poppins(
                  fontSize: 10,
                  color: const Color(0xFF8D6E63),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ==================== HELPER METHODS ====================

  Widget _buildGlassButton({
    required VoidCallback onTap,
    required Widget child,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.4),
                width: 1,
              ),
            ),
            child: Center(child: child),
          ),
        ),
      ),
    );
  }

  String _getRankEmoji(String rank) {
    switch (rank) {
      case 'Grandmaster':
        return '👑';
      case 'Master':
        return '💎';
      case 'Diamond':
        return '💠';
      case 'Platinum':
        return '🏆';
      case 'Gold':
        return '🥇';
      case 'Silver':
        return '🥈';
      case 'Bronze':
        return '🥉';
      default:
        return '🔰';
    }
  }

  String _getRankMedal(int rank) {
    switch (rank) {
      case 1:
        return '🥇';
      case 2:
        return '🥈';
      case 3:
        return '🥉';
      default:
        return '$rank';
    }
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inMinutes < 1) {
      return context.l10n.time_seconds(difference.inSeconds);
    } else if (difference.inHours < 1) {
      return context.l10n.time_minutesAgo(difference.inMinutes);
    } else if (difference.inDays < 1) {
      return context.l10n.time_hoursAgo(difference.inHours);
    } else if (difference.inDays < 7) {
      return context.l10n.time_daysAgo(difference.inDays);
    } else {
      return '${date.day}.${date.month}.${date.year}';
    }
  }
}
