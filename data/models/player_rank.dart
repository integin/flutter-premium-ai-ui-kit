// Pusula Rank Sistemi Modelleri
//
// Rank Sistemi:
// - Her rank 100 Pusula
// - Her maç kazanma 20 Pusula
// - Berabere 10 Pusula
// - Başlangıç: 1 Pusula
//
// Ranklar (her biri 3 seviye):
// - Bronze 1-3 (0-299 Pusula)
// - Silver 1-3 (300-599 Pusula)
// - Gold 1-3 (600-899 Pusula)
// - Platinum 1-3 (900-1199 Pusula)
// - Diamond 1-3 (1200-1499 Pusula)
// - Master 1-3 (1500+ Pusula)

/// Oyuncu rank bilgisi
class PlayerRank {
  final String id;
  final String odaKodu;
  final int pusula;
  final int totalWins;
  final int totalLosses;
  final int totalMatches;
  final String currentRank;
  final int highestPusula;
  final String highestRank;
  final DateTime? lastRankUpAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  const PlayerRank({
    required this.id,
    required this.odaKodu,
    required this.pusula,
    required this.totalWins,
    required this.totalLosses,
    required this.totalMatches,
    required this.currentRank,
    required this.highestPusula,
    required this.highestRank,
    this.lastRankUpAt,
    required this.createdAt,
    required this.updatedAt,
  });

  factory PlayerRank.fromJson(Map<String, dynamic> json) {
    return PlayerRank(
      id: json['id'] as String,
      odaKodu: json['user_id'] as String,
      pusula: json['pusula'] as int? ?? 1,
      totalWins: json['total_wins'] as int? ?? 0,
      totalLosses: json['total_losses'] as int? ?? 0,
      totalMatches: json['total_matches'] as int? ?? 0,
      currentRank: json['current_rank'] as String? ?? 'Bronze 1',
      highestPusula: json['highest_pusula'] as int? ?? 1,
      highestRank: json['highest_rank'] as String? ?? 'Bronze 1',
      lastRankUpAt: json['last_rank_up_at'] != null
          ? DateTime.parse(json['last_rank_up_at'] as String)
          : null,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': odaKodu,
      'pusula': pusula,
      'total_wins': totalWins,
      'total_losses': totalLosses,
      'total_matches': totalMatches,
      'current_rank': currentRank,
      'highest_pusula': highestPusula,
      'highest_rank': highestRank,
      'last_rank_up_at': lastRankUpAt?.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  /// Kazanma oranı
  double get winRate {
    if (totalMatches == 0) return 0;
    return (totalWins / totalMatches) * 100;
  }

  /// Mevcut rank seviyesindeki ilerleme (0-100)
  int get rankProgress {
    // Her rank 100 pusula
    return pusula % 100;
  }

  /// Sonraki rank'a kalan pusula
  int get pusulaTillNextRank {
    return 100 - rankProgress;
  }

  /// Sonraki rank'a kalan maç sayısı (kazanma varsayımıyla)
  int get matchesTillNextRank {
    return (pusulaTillNextRank / 20).ceil();
  }

  /// Rank rengi
  int get rankColor {
    final tier = currentRank.split(' ').first;
    switch (tier) {
      case 'Bronze':
        return 0xFFCD7F32;
      case 'Silver':
        return 0xFFC0C0C0;
      case 'Gold':
        return 0xFFFFD700;
      case 'Platinum':
        return 0xFF00CED1;
      case 'Diamond':
        return 0xFF00BFFF;
      case 'Master':
        return 0xFF9400D3;
      default:
        return 0xFFCD7F32;
    }
  }

  /// Rank ikonu (emoji)
  String get rankEmoji {
    final tier = currentRank.split(' ').first;
    switch (tier) {
      case 'Bronze':
        return '🥉';
      case 'Silver':
        return '🥈';
      case 'Gold':
        return '🥇';
      case 'Platinum':
        return '💎';
      case 'Diamond':
        return '💠';
      case 'Master':
        return '👑';
      default:
        return '🥉';
    }
  }

  /// Varsayılan rank oluştur
  factory PlayerRank.defaultRank(String odaKodu) {
    final now = DateTime.now();
    return PlayerRank(
      id: '',
      odaKodu: odaKodu,
      pusula: 1,
      totalWins: 0,
      totalLosses: 0,
      totalMatches: 0,
      currentRank: 'Bronze 1',
      highestPusula: 1,
      highestRank: 'Bronze 1',
      createdAt: now,
      updatedAt: now,
    );
  }

  @override
  String toString() {
    return 'PlayerRank(rank: $currentRank, pusula: $pusula, wins: $totalWins, losses: $totalLosses)';
  }
}

/// Rank ödülü
class RankReward {
  final String id;
  final String odaKodu;
  final String fromRank;
  final String toRank;
  final String rewardType;
  final int rewardAmount;
  final bool claimed;
  final DateTime? claimedAt;
  final DateTime createdAt;

  const RankReward({
    required this.id,
    required this.odaKodu,
    required this.fromRank,
    required this.toRank,
    required this.rewardType,
    required this.rewardAmount,
    required this.claimed,
    this.claimedAt,
    required this.createdAt,
  });

  factory RankReward.fromJson(Map<String, dynamic> json) {
    return RankReward(
      id: json['id'] as String,
      odaKodu: json['user_id'] as String,
      fromRank: json['from_rank'] as String,
      toRank: json['to_rank'] as String,
      rewardType: json['reward_type'] as String,
      rewardAmount: json['reward_amount'] as int,
      claimed: json['claimed'] as bool? ?? false,
      claimedAt: json['claimed_at'] != null
          ? DateTime.parse(json['claimed_at'] as String)
          : null,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  /// Ödül açıklaması (Loglar için)
  String get rewardDescription {
    switch (rewardType) {
      case 'reveal_letter':
        return '$rewardAmount Harf Açma Jokeri';
      case 'skip':
        return '$rewardAmount Soru Değiştir Jokeri';
      case 'random_hint':
        return '$rewardAmount İpucu Jokeri';
      default:
        return '$rewardAmount $rewardType';
    }
  }

  /// Yerelleştirilmiş ödül açıklaması (UI için)
  String getLocalizedReward(dynamic l10n) {
    switch (rewardType) {
      case 'reveal_letter':
        return (l10n as dynamic).joker_reward_revealLetter(rewardAmount);
      case 'skip':
        return (l10n as dynamic).joker_reward_skip(rewardAmount);
      case 'random_hint':
        return (l10n as dynamic).joker_reward_hint(rewardAmount);
      default:
        return '$rewardAmount $rewardType';
    }
  }
}

/// Online maç geçmişi
class OnlineMatchHistory {
  final String id;
  final String roomId;
  final String player1Id;
  final String? player2Id;
  final String? player1DisplayName;
  final String? player2DisplayName;
  final int player1Score;
  final int player2Score;
  final String? winnerId;
  final int player1PusulaChange;
  final int player2PusulaChange;
  final int questionCount;
  final String gameType;
  final DateTime playedAt;

  const OnlineMatchHistory({
    required this.id,
    required this.roomId,
    required this.player1Id,
    this.player2Id,
    this.player1DisplayName,
    this.player2DisplayName,
    required this.player1Score,
    required this.player2Score,
    this.winnerId,
    required this.player1PusulaChange,
    required this.player2PusulaChange,
    required this.questionCount,
    required this.gameType,
    required this.playedAt,
  });

  factory OnlineMatchHistory.fromJson(Map<String, dynamic> json) {
    return OnlineMatchHistory(
      id: json['id'] as String,
      roomId: json['room_id'] as String,
      player1Id: json['player1_id'] as String,
      player2Id: json['player2_id'] as String?,
      player1DisplayName: json['player1_display_name'] as String?,
      player2DisplayName: json['player2_display_name'] as String?,
      player1Score: json['player1_score'] as int? ?? 0,
      player2Score: json['player2_score'] as int? ?? 0,
      winnerId: json['winner_id'] as String?,
      player1PusulaChange: json['player1_pusula_change'] as int? ?? 0,
      player2PusulaChange: json['player2_pusula_change'] as int? ?? 0,
      questionCount: json['question_count'] as int? ?? 5,
      gameType: json['game_type'] as String? ?? 'ranked',
      playedAt: DateTime.parse(json['played_at'] as String),
    );
  }

  /// Berabere mi?
  bool get isDraw => winnerId == null && player1Score == player2Score;

  /// Belirli oyuncu kazandı mı?
  bool didWin(String odaKodu) => winnerId == odaKodu;

  /// Belirli oyuncunun skoru
  int scoreFor(String odaKodu) {
    if (odaKodu == player1Id) return player1Score;
    if (odaKodu == player2Id) return player2Score;
    return 0;
  }

  /// Belirli oyuncunun pusula değişimi
  int pusulaChangeFor(String odaKodu) {
    if (odaKodu == player1Id) return player1PusulaChange;
    if (odaKodu == player2Id) return player2PusulaChange;
    return 0;
  }

  /// Rakip adı
  String opponentNameFor(String odaKodu) {
    if (odaKodu == player1Id) return player2DisplayName ?? '';
    if (odaKodu == player2Id) return player1DisplayName ?? '';
    return '';
  }
}

/// Liderlik tablosu girişi
class PusulaLeaderboardEntry {
  final int rankPosition;
  final String odaKodu;
  final String displayName;
  final int pusula;
  final String currentRank;
  final int totalWins;
  final int totalMatches;

  const PusulaLeaderboardEntry({
    required this.rankPosition,
    required this.odaKodu,
    required this.displayName,
    required this.pusula,
    required this.currentRank,
    required this.totalWins,
    required this.totalMatches,
  });

  factory PusulaLeaderboardEntry.fromJson(Map<String, dynamic> json) {
    return PusulaLeaderboardEntry(
      rankPosition: json['rank_position'] as int,
      odaKodu: json['user_id'] as String,
      displayName: json['display_name'] as String? ?? '',
      pusula: json['pusula'] as int? ?? 1,
      currentRank: json['current_rank'] as String? ?? 'Bronze 1',
      totalWins: json['total_wins'] as int? ?? 0,
      totalMatches: json['total_matches'] as int? ?? 0,
    );
  }

  /// Kazanma oranı
  double get winRate {
    if (totalMatches == 0) return 0;
    return (totalWins / totalMatches) * 100;
  }
}

/// Maç sonucu
class OnlineMatchResult {
  final String? winnerId;
  final int player1PusulaChange;
  final int player2PusulaChange;
  final String player1NewRank;
  final String player2NewRank;
  final bool player1RankUp;
  final bool player2RankUp;

  const OnlineMatchResult({
    this.winnerId,
    required this.player1PusulaChange,
    required this.player2PusulaChange,
    required this.player1NewRank,
    required this.player2NewRank,
    required this.player1RankUp,
    required this.player2RankUp,
  });

  factory OnlineMatchResult.fromJson(Map<String, dynamic> json) {
    return OnlineMatchResult(
      winnerId: json['winner_id'] as String?,
      player1PusulaChange: json['player1_pusula_change'] as int? ?? 0,
      player2PusulaChange: json['player2_pusula_change'] as int? ?? 0,
      player1NewRank: json['player1_new_rank'] as String? ?? 'Bronze 1',
      player2NewRank: json['player2_new_rank'] as String? ?? 'Bronze 1',
      player1RankUp: json['player1_rank_up'] as bool? ?? false,
      player2RankUp: json['player2_rank_up'] as bool? ?? false,
    );
  }

  /// Berabere mi?
  bool get isDraw => winnerId == null;
}
