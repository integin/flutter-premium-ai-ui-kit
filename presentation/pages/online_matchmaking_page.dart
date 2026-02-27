import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:ui';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/services/matchmaking_service.dart';
import '../../../../core/services/pusula_rank_service.dart';
import '../../../../core/services/multiplayer_service.dart';
import '../../data/models/player_rank.dart';
import 'multiplayer_game_page.dart';
import '../../../../core/extensions/context_extensions.dart';

/// Online Matchmaking Sayfası
///
/// Otomatik rakip eşleştirme arayüzü.
/// Pusula bazlı eşleştirme ve bekleme animasyonu.
/// Sabit 10 soru, sadece Dereceli mod.
class OnlineMatchmakingPage extends StatefulWidget {
  const OnlineMatchmakingPage({super.key});

  @override
  State<OnlineMatchmakingPage> createState() => _OnlineMatchmakingPageState();
}

class _OnlineMatchmakingPageState extends State<OnlineMatchmakingPage>
    with TickerProviderStateMixin {
  final MatchmakingService _matchmakingService = MatchmakingService();
  final PusulaRankService _rankService = PusulaRankService();
  final MultiplayerService _multiplayerService = MultiplayerService();

  // Sabit oyun ayarları
  static const int _questionCount = 10;
  static const String _gameType = 'ranked';

  @override
  void initState() {
    super.initState();
    // Sayfa açıldığında önceki oda bilgilerini temizle
    _multiplayerService.clear();
    _matchmakingService.addListener(_onMatchmakingChanged);
    _rankService.addListener(_onRankChanged);
    _loadData();
  }

  Future<void> _loadData() async {
    await _rankService.loadMyRank();
    await _rankService.loadMatchHistory(limit: 10);
  }

  void _onRankChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _matchmakingService.removeListener(_onMatchmakingChanged);
    _rankService.removeListener(_onRankChanged);
    super.dispose();
  }

  void _onMatchmakingChanged() {
    if (mounted) {
      setState(() {});

      // Eşleşme bulundu - oyun sayfasına git
      if (_matchmakingService.status == MatchmakingStatus.matched) {
        _navigateToGame();
      }
    }
  }

  Future<void> _navigateToGame() async {
    final roomId = _matchmakingService.matchedRoomId;
    if (roomId == null) {
      debugPrint('OnlineMatchmakingPage: roomId is null');
      return;
    }

    debugPrint(
      'OnlineMatchmakingPage: Navigating to game with roomId: $roomId',
    );

    try {
      // Simulated match kontrolü (Server-created)
      if (_matchmakingService.isSimulatedMatch) {
        debugPrint(
          'OnlineMatchmakingPage: Starting simulated game (server-authoritative)',
        );

        await _multiplayerService.startSimulatedGame(
          roomId: roomId,
          skillLevel: _matchmakingService.opponentSkillLevel ?? 0.5,
          typingSpeed: _matchmakingService.opponentTypingSpeed ?? 1.0,
          hesitationRate: _matchmakingService.opponentHesitationRate ?? 0.2,
        );

        if (mounted) {
          _matchmakingService.clear();
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (context) => const MultiplayerGamePage(),
            ),
          );
        }
        return;
      }

      // Odayı MultiplayerService'e yükle (Normal maç)
      final success = await _multiplayerService.loadRoomById(roomId);

      if (!success) {
        debugPrint('OnlineMatchmakingPage: Failed to load room');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(context.l10n.multiplayer_roomLoadError)),
          );
          _matchmakingService.clear();
        }
        return;
      }

      debugPrint('OnlineMatchmakingPage: Room loaded successfully');

      if (mounted) {
        // Matchmaking'i sıfırla
        _matchmakingService.clear();

        // Oyun sayfasına git
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (context) => const MultiplayerGamePage()),
        );
      }
    } catch (e) {
      debugPrint('OnlineMatchmakingPage _navigateToGame error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${context.l10n.common_error}: $e')),
        );
        _matchmakingService.clear();
      }
    }
  }

  Future<void> _startSearching() async {
    await _matchmakingService.joinQueue(
      questionCount: _questionCount,
      gameType: _gameType,
    );
  }

  Future<void> _cancelSearch() async {
    await _matchmakingService.leaveQueue();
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

                // Ana içerik
                Expanded(child: _buildContent()),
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
            onTap: () {
              if (_matchmakingService.status == MatchmakingStatus.searching) {
                _cancelSearch();
              }
              Navigator.pop(context);
            },
            child: const Icon(
              Icons.arrow_back_rounded,
              color: Color(0xFF5D4037),
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          Text(
            context.l10n.mode_onlinePlay_title,
            style: GoogleFonts.poppins(
              fontSize: 22,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF5D4037),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    switch (_matchmakingService.status) {
      case MatchmakingStatus.idle:
        return _buildIdleView();
      case MatchmakingStatus.searching:
        return _buildSearchingView();
      case MatchmakingStatus.found:
      case MatchmakingStatus.matched:
        return _buildMatchedView();
      case MatchmakingStatus.timeout:
        return _buildTimeoutView();
      case MatchmakingStatus.error:
        return _buildErrorView();
    }
  }

  // ==================== IDLE VIEW ====================

  Widget _buildIdleView() {
    final myRank = _rankService.myRank;
    final matchHistory = _rankService.matchHistory;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          // Pusula Kartı (Logo yerine direkt Pusula kartı)
          _buildPusulaCard(myRank),

          const SizedBox(height: 24),

          // Oyun Bilgisi
          _buildGameInfoCard(),

          const SizedBox(height: 32),

          // Başlat Butonu
          _buildStartButton(),

          const SizedBox(height: 24),

          // Bilgi
          _buildInfoCard(),

          const SizedBox(height: 24),

          // Maç Geçmişi
          if (matchHistory.isNotEmpty) _buildMatchHistorySection(matchHistory),
        ],
      ),
    );
  }

  Widget _buildPusulaCard(myRank) {
    final pusula = myRank?.pusula ?? 1;
    final rank = myRank?.currentRank ?? 'Bronze 1';
    final wins = myRank?.totalWins ?? 0;
    final losses = myRank?.totalLosses ?? 0;

    // Rank bilgilerini hesapla
    final rankInfo = _getRankInfo(rank, pusula);
    final currentRank = rankInfo['currentRank'] as String;
    final nextRank = rankInfo['nextRank'] as String;
    final currentRankMin = rankInfo['currentRankMin'] as int;
    final nextRankMin = rankInfo['nextRankMin'] as int;
    final progress = rankInfo['progress'] as double;
    final currentRankColor = rankInfo['currentRankColor'] as Color;
    final nextRankColor = rankInfo['nextRankColor'] as Color;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFD4A574).withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        children: [
          // Üst kısım - Pusula ve İstatistikler
          Row(
            children: [
              // Pusula Badge
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      currentRankColor,
                      currentRankColor.withValues(alpha: 0.7),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: currentRankColor.withValues(alpha: 0.4),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.explore_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                    Text(
                      '$pusula',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 12),

              // Rank ve İstatistikler
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.localizeRank(currentRank),
                      style: GoogleFonts.poppins(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF5D4037),
                      ),
                    ),
                    Text(
                      '${wins}W - ${losses}L • ${_calculateWinRate(wins, losses)}% WR',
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

          const SizedBox(height: 16),

          // Progress Bar
          Column(
            children: [
              // Rank isimleri
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: currentRankColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        currentRank,
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF5D4037),
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Text(
                        nextRank,
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF8D6E63),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: nextRankColor.withValues(alpha: 0.5),
                          shape: BoxShape.circle,
                          border: Border.all(color: nextRankColor, width: 2),
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              const SizedBox(height: 8),

              // Progress Bar
              Stack(
                children: [
                  // Arka plan
                  Container(
                    height: 12,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE0E0E0),
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                  // İlerleme
                  FractionallySizedBox(
                    widthFactor: progress.clamp(0.0, 1.0),
                    child: Container(
                      height: 12,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            currentRankColor,
                            nextRankColor.withValues(alpha: 0.7),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(6),
                        boxShadow: [
                          BoxShadow(
                            color: currentRankColor.withValues(alpha: 0.3),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 6),

              // Pusula değerleri
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '$currentRankMin',
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      color: const Color(0xFF8D6E63),
                    ),
                  ),
                  Text(
                    '${nextRankMin - pusula} ${context.l10n.multiplayer_pusulaRemaining}',
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFFD4A574),
                    ),
                  ),
                  Text(
                    '$nextRankMin',
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      color: const Color(0xFF8D6E63),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Rank bilgilerini hesapla
  Map<String, dynamic> _getRankInfo(String rank, int pusula) {
    // Rank sınırları
    final rankThresholds = [
      {'rank': 'Bronze 1', 'min': 0, 'color': const Color(0xFFCD7F32)},
      {'rank': 'Bronze 2', 'min': 100, 'color': const Color(0xFFCD7F32)},
      {'rank': 'Bronze 3', 'min': 200, 'color': const Color(0xFFCD7F32)},
      {'rank': 'Silver 1', 'min': 300, 'color': const Color(0xFFC0C0C0)},
      {'rank': 'Silver 2', 'min': 400, 'color': const Color(0xFFC0C0C0)},
      {'rank': 'Silver 3', 'min': 500, 'color': const Color(0xFFC0C0C0)},
      {'rank': 'Gold 1', 'min': 600, 'color': const Color(0xFFFFD700)},
      {'rank': 'Gold 2', 'min': 700, 'color': const Color(0xFFFFD700)},
      {'rank': 'Gold 3', 'min': 800, 'color': const Color(0xFFFFD700)},
      {'rank': 'Platinum 1', 'min': 900, 'color': const Color(0xFFE5E4E2)},
      {'rank': 'Platinum 2', 'min': 1000, 'color': const Color(0xFFE5E4E2)},
      {'rank': 'Platinum 3', 'min': 1100, 'color': const Color(0xFFE5E4E2)},
      {'rank': 'Diamond 1', 'min': 1200, 'color': const Color(0xFFB9F2FF)},
      {'rank': 'Diamond 2', 'min': 1300, 'color': const Color(0xFFB9F2FF)},
      {'rank': 'Diamond 3', 'min': 1400, 'color': const Color(0xFFB9F2FF)},
      {'rank': 'Master 1', 'min': 1500, 'color': const Color(0xFF9966CC)},
      {'rank': 'Master 2', 'min': 1600, 'color': const Color(0xFF9966CC)},
      {'rank': 'Master 3', 'min': 1700, 'color': const Color(0xFF9966CC)},
    ];

    // Mevcut rank indeksini bul
    int currentIndex = 0;
    for (int i = 0; i < rankThresholds.length; i++) {
      if (rankThresholds[i]['rank'] == rank) {
        currentIndex = i;
        break;
      }
    }

    // Sonraki rank
    final nextIndex = (currentIndex + 1).clamp(0, rankThresholds.length - 1);

    final currentRankMin = rankThresholds[currentIndex]['min'] as int;
    final nextRankMin = rankThresholds[nextIndex]['min'] as int;
    final currentRankColor = rankThresholds[currentIndex]['color'] as Color;
    final nextRankColor = rankThresholds[nextIndex]['color'] as Color;

    // İlerleme hesapla
    double progress = 0.0;
    if (nextRankMin > currentRankMin) {
      progress = (pusula - currentRankMin) / (nextRankMin - currentRankMin);
    } else {
      progress = 1.0; // Max rank
    }

    return {
      'currentRank': rankThresholds[currentIndex]['rank'] as String,
      'nextRank': rankThresholds[nextIndex]['rank'] as String,
      'currentRankMin': currentRankMin,
      'nextRankMin': nextRankMin,
      'progress': progress,
      'currentRankColor': currentRankColor,
      'nextRankColor': nextRankColor,
    };
  }

  int _calculateWinRate(int wins, int losses) {
    if (wins + losses == 0) return 0;
    return ((wins / (wins + losses)) * 100).round();
  }

  Widget _buildGameInfoCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFD4A574).withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(
                Icons.emoji_events_rounded,
                color: Color(0xFFD4A574),
                size: 24,
              ),
              const SizedBox(width: 12),
              Text(
                context.l10n.multiplayer_rankedMatch,
                style: GoogleFonts.poppins(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF5D4037),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildInfoItem(
                Icons.quiz_rounded,
                context.l10n.multiplayer_tenQuestions,
              ),
              _buildInfoItem(
                Icons.timer_rounded,
                context.l10n.multiplayer_approxDuration,
              ),
              _buildInfoItem(
                Icons.explore_rounded,
                context.l10n.multiplayer_winPusula,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInfoItem(IconData icon, String text) {
    return Column(
      children: [
        Icon(icon, color: const Color(0xFF8D6E63), size: 28),
        const SizedBox(height: 4),
        Text(
          text,
          style: GoogleFonts.poppins(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: const Color(0xFF5D4037),
          ),
        ),
      ],
    );
  }

  Widget _buildStartButton() {
    return GestureDetector(
      onTap: _startSearching,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFD4A574), Color(0xFFE8A87C)],
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFD4A574).withValues(alpha: 0.4),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.search_rounded, color: Colors.white, size: 24),
            const SizedBox(width: 12),
            Text(
              context.l10n.button_findOpponent,
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF64B5F6).withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFF64B5F6).withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.info_outline_rounded,
            color: Color(0xFF64B5F6),
            size: 24,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              context.l10n.multiplayer_matchmakingInfo,
              style: GoogleFonts.poppins(
                fontSize: 13,
                color: const Color(0xFF5D4037),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMatchHistorySection(List<OnlineMatchHistory> matchHistory) {
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Başlık
        Row(
          children: [
            const Icon(
              Icons.history_rounded,
              color: Color(0xFFD4A574),
              size: 24,
            ),
            const SizedBox(width: 8),
            Text(
              context.l10n.multiplayer_matchHistory,
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF5D4037),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Maç listesi
        ...matchHistory
            .take(5)
            .map((match) => _buildMatchHistoryItem(match, userId)),
      ],
    );
  }

  Widget _buildMatchHistoryItem(OnlineMatchHistory match, String userId) {
    final didWin = match.didWin(userId);
    final isDraw = match.isDraw;
    final myScore = match.scoreFor(userId);
    final opponentScore = userId == match.player1Id
        ? match.player2Score
        : match.player1Score;
    final opponentName = match.opponentNameFor(userId);
    final pusulaChange = match.pusulaChangeFor(userId);

    // Sonuç rengi ve ikonu
    Color resultColor;
    IconData resultIcon;
    String resultText;

    if (isDraw) {
      resultColor = const Color(0xFFFFB74D);
      resultIcon = Icons.handshake_rounded;
      resultText = context.l10n.multiplayer_result_draw;
    } else if (didWin) {
      resultColor = const Color(0xFF81C784);
      resultIcon = Icons.emoji_events_rounded;
      resultText = context.l10n.multiplayer_result_won;
    } else {
      resultColor = const Color(0xFFE57373);
      resultIcon = Icons.sentiment_dissatisfied_rounded;
      resultText = context.l10n.multiplayer_result_lost;
    }

    // Tarih formatı
    final now = DateTime.now();
    final diff = now.difference(match.playedAt);
    String timeAgo;
    if (diff.inMinutes < 60) {
      timeAgo = context.l10n.time_minutesAgo(diff.inMinutes);
    } else if (diff.inHours < 24) {
      timeAgo = context.l10n.time_hoursAgo(diff.inHours);
    } else if (diff.inDays < 7) {
      timeAgo = context.l10n.time_daysAgo(diff.inDays);
    } else {
      timeAgo =
          '${match.playedAt.day}/${match.playedAt.month}/${match.playedAt.year}';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: resultColor.withValues(alpha: 0.3),
          width: 1.5,
        ),
      ),
      child: Row(
        children: [
          // Sonuç ikonu
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: resultColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(resultIcon, color: resultColor, size: 24),
          ),

          const SizedBox(width: 12),

          // Maç bilgileri
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    // Kullanıcı adı - Flexible ile taşmayı önle
                    Flexible(
                      child: Text(
                        'vs $opponentName',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF5D4037),
                        ),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      timeAgo,
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        color: const Color(0xFF8D6E63),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    // Skor
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF5E6D3),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '$myScore - $opponentScore',
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF5D4037),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Sonuç
                    Text(
                      resultText,
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: resultColor,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Pusula değişimi
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: pusulaChange > 0
                  ? const Color(0xFF81C784).withValues(alpha: 0.15)
                  : (pusulaChange < 0
                        ? const Color(0xFFE57373).withValues(alpha: 0.15)
                        : const Color(0xFFFFB74D).withValues(alpha: 0.15)),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.explore_rounded,
                  size: 16,
                  color: pusulaChange > 0
                      ? const Color(0xFF81C784)
                      : (pusulaChange < 0
                            ? const Color(0xFFE57373)
                            : const Color(0xFFFFB74D)),
                ),
                const SizedBox(width: 4),
                Text(
                  pusulaChange > 0 ? '+$pusulaChange' : '$pusulaChange',
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: pusulaChange > 0
                        ? const Color(0xFF388E3C)
                        : (pusulaChange < 0
                              ? const Color(0xFFD32F2F)
                              : const Color(0xFFF57C00)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==================== SEARCHING VIEW ====================

  Widget _buildSearchingView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Online.gif animasyonu - Daire biçiminde, büyük
          Container(
            width: 200,
            height: 200,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFD4A574).withValues(alpha: 0.3),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: ClipOval(
              child: Image.asset(
                'assets/images/online.gif',
                width: 200,
                height: 200,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  // Fallback: Dönen pusula ikonu
                  return Container(
                    width: 200,
                    height: 200,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.9),
                      shape: BoxShape.circle,
                    ),
                    child: const Center(
                      child: CircularProgressIndicator(
                        color: Color(0xFFD4A574),
                        strokeWidth: 4,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),

          const SizedBox(height: 32),

          // Arama metni
          Text(
            context.l10n.multiplayer_searchingText,
            style: GoogleFonts.poppins(
              fontSize: 24,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF5D4037),
            ),
          ),

          const SizedBox(height: 8),

          // Bekleme süresi
          Text(
            _formatWaitingTime(_matchmakingService.waitingSeconds),
            style: GoogleFonts.poppins(
              fontSize: 16,
              color: const Color(0xFF8D6E63),
            ),
          ),

          const SizedBox(height: 8),

          // Pusula aralığı bilgisi
          Text(
            '${context.l10n.multiplayer_compassRange}: ±${100 + (_matchmakingService.waitingSeconds ~/ 15) * 50}',
            style: GoogleFonts.poppins(
              fontSize: 14,
              color: const Color(0xFFBDBDBD),
            ),
          ),

          const SizedBox(height: 48),

          // İptal butonu
          GestureDetector(
            onTap: _cancelSearch,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.9),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: const Color(0xFFE57373).withValues(alpha: 0.5),
                ),
              ),
              child: Text(
                context.l10n.multiplayer_cancel,
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFFE57373),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==================== MATCHED VIEW ====================

  Widget _buildMatchedView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Başarı ikonu
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              color: const Color(0xFF81C784).withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check_circle_rounded,
              color: Color(0xFF81C784),
              size: 56,
            ),
          ),

          const SizedBox(height: 24),

          Text(
            context.l10n.multiplayer_opponentFound,
            style: GoogleFonts.poppins(
              fontSize: 24,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF5D4037),
            ),
          ),

          const SizedBox(height: 16),

          // Rakip bilgisi
          Container(
            padding: const EdgeInsets.all(20),
            margin: const EdgeInsets.symmetric(horizontal: 32),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.9),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: const Color(0xFFD4A574).withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD4A574).withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.person_rounded,
                    color: Color(0xFFD4A574),
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _matchmakingService.opponentName ??
                          context.l10n.multiplayer_opponent,
                      style: GoogleFonts.poppins(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF5D4037),
                      ),
                    ),
                    Row(
                      children: [
                        const Icon(
                          Icons.explore_rounded,
                          color: Color(0xFF8D6E63),
                          size: 16,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${_matchmakingService.opponentPusula ?? 1} ${context.l10n.label_pusula}',
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            color: const Color(0xFF8D6E63),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '• ${context.localizeRank(_matchmakingService.opponentRank ?? 'Bronze 1')}',
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            color: const Color(0xFF8D6E63),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Yükleniyor
          const CircularProgressIndicator(color: Color(0xFFD4A574)),

          const SizedBox(height: 16),

          Text(
            context.l10n.multiplayer_gameStarting,
            style: GoogleFonts.poppins(
              fontSize: 14,
              color: const Color(0xFF8D6E63),
            ),
          ),
        ],
      ),
    );
  }

  // ==================== TIMEOUT VIEW ====================

  Widget _buildTimeoutView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              color: const Color(0xFFFFB74D).withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.hourglass_empty_rounded,
              color: Color(0xFFFFB74D),
              size: 48,
            ),
          ),

          const SizedBox(height: 24),

          Text(
            context.l10n.multiplayer_opponentNotFound,
            style: GoogleFonts.poppins(
              fontSize: 24,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF5D4037),
            ),
          ),

          const SizedBox(height: 8),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 48),
            child: Text(
              context.l10n.multiplayer_noOpponentMessage,
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 14,
                color: const Color(0xFF8D6E63),
              ),
            ),
          ),

          const SizedBox(height: 32),

          GestureDetector(
            onTap: () {
              _matchmakingService.clear();
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFD4A574), Color(0xFFE8A87C)],
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                context.l10n.multiplayer_tryAgain,
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==================== ERROR VIEW ====================

  Widget _buildErrorView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              color: const Color(0xFFE57373).withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.error_outline_rounded,
              color: Color(0xFFE57373),
              size: 48,
            ),
          ),

          const SizedBox(height: 24),

          Text(
            context.l10n.multiplayer_errorTitle,
            style: GoogleFonts.poppins(
              fontSize: 24,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF5D4037),
            ),
          ),

          const SizedBox(height: 8),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 48),
            child: Text(
              context.localizeMultiplayerError(_matchmakingService.errorMessage).isNotEmpty
                  ? context.localizeMultiplayerError(_matchmakingService.errorMessage)
                  : context.l10n.multiplayer_unknownError,
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 14,
                color: const Color(0xFF8D6E63),
              ),
            ),
          ),

          const SizedBox(height: 32),

          GestureDetector(
            onTap: () {
              _matchmakingService.clear();
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFD4A574), Color(0xFFE8A87C)],
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                context.l10n.multiplayer_goBack,
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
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

  String _formatWaitingTime(int seconds) {
    final minutes = seconds ~/ 60;
    final secs = seconds % 60;
    if (minutes > 0) {
      return context.l10n.time_min_sec(minutes, secs);
    }
    return context.l10n.time_seconds(seconds);
  }
}
