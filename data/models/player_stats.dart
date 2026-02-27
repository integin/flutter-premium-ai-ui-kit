// Player Stats Model
// Oyuncu istatistikleri ve ELO rating sistemi

/// Oyuncu İstatistikleri Modeli
class PlayerStats {
  final String odaKodu;
  final String displayName;

  // ELO Rating
  final int eloRating;
  final int highestElo;

  // Oyun İstatistikleri
  final int totalGames;
  final int wins;
  final int losses;
  final int draws;

  // Seri Takibi
  final int currentStreak;
  final int bestWinStreak;

  // Kelime İstatistikleri
  final int totalWordsSolved;
  final int totalJokersUsed;
  final int? fastestWordTime;

  // Seviye Sistemi
  final int xp;
  final int level;

  // Zaman Damgaları
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? lastGameAt;

  const PlayerStats({
    required this.odaKodu,
    required this.displayName,
    this.eloRating = 1000,
    this.highestElo = 1000,
    this.totalGames = 0,
    this.wins = 0,
    this.losses = 0,
    this.draws = 0,
    this.currentStreak = 0,
    this.bestWinStreak = 0,
    this.totalWordsSolved = 0,
    this.totalJokersUsed = 0,
    this.fastestWordTime,
    this.xp = 0,
    this.level = 1,
    required this.createdAt,
    required this.updatedAt,
    this.lastGameAt,
  });

  /// Kazanma oranı (%)
  double get winRate {
    if (totalGames == 0) return 0;
    return (wins / totalGames) * 100;
  }

  /// Sonraki seviyeye kalan XP
  int get xpToNextLevel {
    final nextLevelXp = level * 1000;
    return nextLevelXp - xp;
  }

  /// Mevcut seviyedeki ilerleme (0-1)
  double get levelProgress {
    final currentLevelXp = (level - 1) * 1000;
    final nextLevelXp = level * 1000;
    final progressXp = xp - currentLevelXp;
    return progressXp / (nextLevelXp - currentLevelXp);
  }

  /// ELO rütbesi
  String get rank {
    if (eloRating >= 2000) return 'Grandmaster';
    if (eloRating >= 1800) return 'Master';
    if (eloRating >= 1600) return 'Diamond';
    if (eloRating >= 1400) return 'Platinum';
    if (eloRating >= 1200) return 'Gold';
    if (eloRating >= 1000) return 'Silver';
    if (eloRating >= 800) return 'Bronze';
    return 'Iron';
  }

  /// Rütbe rengi
  int get rankColor {
    if (eloRating >= 2000) return 0xFFFFD700; // Gold
    if (eloRating >= 1800) return 0xFFE040FB; // Purple
    if (eloRating >= 1600) return 0xFF00BCD4; // Cyan
    if (eloRating >= 1400) return 0xFF4CAF50; // Green
    if (eloRating >= 1200) return 0xFFFFEB3B; // Yellow
    if (eloRating >= 1000) return 0xFFBDBDBD; // Silver
    if (eloRating >= 800) return 0xFFCD7F32; // Bronze
    return 0xFF757575; // Grey
  }

  /// Seri durumu metni
  String get streakText {
    if (currentStreak > 0) return '$currentStreak Kazanma Serisi 🔥';
    if (currentStreak < 0) return '${currentStreak.abs()} Kaybetme Serisi';
    return 'Seri Yok';
  }

  factory PlayerStats.fromJson(Map<String, dynamic> json) {
    return PlayerStats(
      odaKodu: json['user_id'] as String? ?? '',
      displayName: json['display_name'] as String? ?? '',
      eloRating: json['elo_rating'] as int? ?? 1000,
      highestElo: json['highest_elo'] as int? ?? 1000,
      totalGames: json['total_games'] as int? ?? 0,
      wins: json['wins'] as int? ?? 0,
      losses: json['losses'] as int? ?? 0,
      draws: json['draws'] as int? ?? 0,
      currentStreak: json['current_streak'] as int? ?? 0,
      bestWinStreak: json['best_win_streak'] as int? ?? 0,
      totalWordsSolved: json['total_words_solved'] as int? ?? 0,
      totalJokersUsed: json['total_jokers_used'] as int? ?? 0,
      fastestWordTime: json['fastest_word_time'] as int?,
      xp: json['xp'] as int? ?? 0,
      level: json['level'] as int? ?? 1,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : DateTime.now(),
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'] as String)
          : DateTime.now(),
      lastGameAt: json['last_game_at'] != null
          ? DateTime.parse(json['last_game_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'user_id': odaKodu,
      'display_name': displayName,
      'elo_rating': eloRating,
      'highest_elo': highestElo,
      'total_games': totalGames,
      'wins': wins,
      'losses': losses,
      'draws': draws,
      'current_streak': currentStreak,
      'best_win_streak': bestWinStreak,
      'total_words_solved': totalWordsSolved,
      'total_jokers_used': totalJokersUsed,
      'fastest_word_time': fastestWordTime,
      'xp': xp,
      'level': level,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'last_game_at': lastGameAt?.toIso8601String(),
    };
  }

  PlayerStats copyWith({
    String? odaKodu,
    String? displayName,
    int? eloRating,
    int? highestElo,
    int? totalGames,
    int? wins,
    int? losses,
    int? draws,
    int? currentStreak,
    int? bestWinStreak,
    int? totalWordsSolved,
    int? totalJokersUsed,
    int? fastestWordTime,
    int? xp,
    int? level,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? lastGameAt,
  }) {
    return PlayerStats(
      odaKodu: odaKodu ?? this.odaKodu,
      displayName: displayName ?? this.displayName,
      eloRating: eloRating ?? this.eloRating,
      highestElo: highestElo ?? this.highestElo,
      totalGames: totalGames ?? this.totalGames,
      wins: wins ?? this.wins,
      losses: losses ?? this.losses,
      draws: draws ?? this.draws,
      currentStreak: currentStreak ?? this.currentStreak,
      bestWinStreak: bestWinStreak ?? this.bestWinStreak,
      totalWordsSolved: totalWordsSolved ?? this.totalWordsSolved,
      totalJokersUsed: totalJokersUsed ?? this.totalJokersUsed,
      fastestWordTime: fastestWordTime ?? this.fastestWordTime,
      xp: xp ?? this.xp,
      level: level ?? this.level,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      lastGameAt: lastGameAt ?? this.lastGameAt,
    );
  }

  /// Boş/varsayılan istatistikler
  factory PlayerStats.empty(String odaKodu, String displayName) {
    return PlayerStats(
      odaKodu: odaKodu,
      displayName: displayName,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
  }

  @override
  String toString() {
    return 'PlayerStats(displayName: $displayName, elo: $eloRating, '
        'games: $totalGames, wins: $wins, level: $level)';
  }
}

/// Maç Geçmişi Modeli
class MatchHistory {
  final String id;
  final String? roomId;
  final String player1Id;
  final String player2Id;
  final String player1Name;
  final String player2Name;
  final int player1Score;
  final int player2Score;
  final String? winnerId;
  final bool isDraw;
  final int player1EloBefore;
  final int player1EloAfter;
  final int player2EloBefore;
  final int player2EloAfter;
  final int questionCount;
  final int gameDurationSeconds;
  final String gameType;
  final DateTime playedAt;

  const MatchHistory({
    required this.id,
    this.roomId,
    required this.player1Id,
    required this.player2Id,
    required this.player1Name,
    required this.player2Name,
    required this.player1Score,
    required this.player2Score,
    this.winnerId,
    required this.isDraw,
    required this.player1EloBefore,
    required this.player1EloAfter,
    required this.player2EloBefore,
    required this.player2EloAfter,
    required this.questionCount,
    required this.gameDurationSeconds,
    required this.gameType,
    required this.playedAt,
  });

  /// ELO değişimi (belirli oyuncu için)
  int eloChangeFor(String odaKodu) {
    if (odaKodu == player1Id) {
      return player1EloAfter - player1EloBefore;
    } else if (odaKodu == player2Id) {
      return player2EloAfter - player2EloBefore;
    }
    return 0;
  }

  /// Belirli oyuncu kazandı mı?
  bool didWin(String odaKodu) {
    return winnerId == odaKodu;
  }

  /// Belirli oyuncunun skoru
  int scoreFor(String odaKodu) {
    if (odaKodu == player1Id) return player1Score;
    if (odaKodu == player2Id) return player2Score;
    return 0;
  }

  /// Rakibin adı
  String opponentNameFor(String odaKodu) {
    if (odaKodu == player1Id) return player2Name;
    return player1Name;
  }

  factory MatchHistory.fromJson(Map<String, dynamic> json) {
    return MatchHistory(
      id: json['id'] as String? ?? '',
      roomId: json['room_id'] as String?,
      player1Id: json['player1_id'] as String? ?? '',
      player2Id: json['player2_id'] as String? ?? '',
      player1Name: json['player1_name'] as String? ?? '',
      player2Name: json['player2_name'] as String? ?? '',
      player1Score: json['player1_score'] as int? ?? 0,
      player2Score: json['player2_score'] as int? ?? 0,
      winnerId: json['winner_id'] as String?,
      isDraw: json['is_draw'] as bool? ?? false,
      player1EloBefore: json['player1_elo_before'] as int? ?? 1000,
      player1EloAfter: json['player1_elo_after'] as int? ?? 1000,
      player2EloBefore: json['player2_elo_before'] as int? ?? 1000,
      player2EloAfter: json['player2_elo_after'] as int? ?? 1000,
      questionCount: json['question_count'] as int? ?? 5,
      gameDurationSeconds: json['game_duration_seconds'] as int? ?? 0,
      gameType: json['game_type'] as String? ?? 'friendly',
      playedAt: json['played_at'] != null
          ? DateTime.parse(json['played_at'] as String)
          : DateTime.now(),
    );
  }

  @override
  String toString() {
    return 'MatchHistory($player1Name vs $player2Name: $player1Score-$player2Score)';
  }
}

/// Liderlik Tablosu Girişi
class LeaderboardEntry {
  final String odaKodu;
  final String displayName;
  final int eloRating;
  final int totalGames;
  final int wins;
  final int losses;
  final int draws;
  final int bestWinStreak;
  final int level;
  final double winRate;
  final int rank;

  const LeaderboardEntry({
    required this.odaKodu,
    required this.displayName,
    required this.eloRating,
    required this.totalGames,
    required this.wins,
    required this.losses,
    required this.draws,
    required this.bestWinStreak,
    required this.level,
    required this.winRate,
    required this.rank,
  });

  factory LeaderboardEntry.fromJson(Map<String, dynamic> json) {
    return LeaderboardEntry(
      odaKodu: json['user_id'] as String? ?? '',
      displayName: json['display_name'] as String? ?? '',
      eloRating: json['elo_rating'] as int? ?? 1000,
      totalGames: json['total_games'] as int? ?? 0,
      wins: json['wins'] as int? ?? 0,
      losses: json['losses'] as int? ?? 0,
      draws: json['draws'] as int? ?? 0,
      bestWinStreak: json['best_win_streak'] as int? ?? 0,
      level: json['level'] as int? ?? 1,
      winRate: (json['win_rate'] as num?)?.toDouble() ?? 0,
      rank: json['rank'] as int? ?? 0,
    );
  }

  @override
  String toString() {
    return 'LeaderboardEntry(#$rank $displayName: $eloRating ELO)';
  }
}
