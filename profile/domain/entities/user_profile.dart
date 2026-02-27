/// Kullanıcı profil entity'si
///
/// Supabase user_profiles tablosu ile eşleşir
///
/// Avatar Sistemi:
/// - avatarId: 1-7 arası varsayılan avatar ID'si
/// - Kullanıcı sadece önceden tanımlı avatarlardan seçebilir
///
/// Yeni Joker Sistemi:
/// - revealLetterCount: Harf Açma (kullanıcı seçer)
/// - skipCount: Soru Değiştir (soruyu atla)
/// - randomHintCount: İpucu (rastgele harf açılır)
class UserProfile {
  final String id;
  final String? displayName;
  final String? avatarUrl;
  final int avatarId;
  final int revealLetterCount;
  final int skipCount;
  final int randomHintCount;
  final bool isPremium;
  final DateTime? premiumUntil;
  final DateTime? lastPremiumJokerClaim;
  final bool adsRemoved;
  final String language; // 'tr' veya 'en'
  final DateTime createdAt;
  final DateTime updatedAt;

  UserProfile({
    required this.id,
    this.displayName,
    this.avatarUrl,
    this.avatarId = 1,
    this.revealLetterCount = 3,
    this.skipCount = 2,
    this.randomHintCount = 3,
    this.isPremium = false,
    this.premiumUntil,
    this.lastPremiumJokerClaim,
    this.adsRemoved = false,
    this.language = 'tr',
    required this.createdAt,
    required this.updatedAt,
  });

  /// Avatar dosya yolu
  String get avatarAssetPath => 'assets/avatars/$avatarId.png';

  /// JSON'dan oluştur
  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'] as String,
      displayName: json['display_name'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      avatarId: json['avatar_id'] as int? ?? 1,
      // Yeni joker alanları - eski alanlardan da okuyabilir (geriye uyumluluk)
      revealLetterCount:
          json['reveal_letter_count'] as int? ??
          json['reveal_count'] as int? ??
          3,
      skipCount: json['skip_count'] as int? ?? 2,
      randomHintCount:
          json['random_hint_count'] as int? ?? json['hint_count'] as int? ?? 3,
      isPremium: json['is_premium'] as bool? ?? false,
      premiumUntil: json['premium_until'] != null
          ? DateTime.parse(json['premium_until'] as String)
          : null,
      lastPremiumJokerClaim: json['last_premium_joker_claim'] != null
          ? DateTime.parse(json['last_premium_joker_claim'] as String)
          : null,
      adsRemoved: json['ads_removed'] as bool? ?? false,
      language: json['language'] as String? ?? 'tr',
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }

  /// JSON'a dönüştür
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'display_name': displayName,
      'avatar_url': avatarUrl,
      'avatar_id': avatarId,
      'reveal_letter_count': revealLetterCount,
      'skip_count': skipCount,
      'random_hint_count': randomHintCount,
      'is_premium': isPremium,
      'premium_until': premiumUntil?.toIso8601String(),
      'last_premium_joker_claim': lastPremiumJokerClaim?.toIso8601String(),
      'ads_removed': adsRemoved,
      'language': language,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  /// Kopyala ve güncelle
  UserProfile copyWith({
    String? id,
    String? displayName,
    String? avatarUrl,
    int? avatarId,
    int? revealLetterCount,
    int? skipCount,
    int? randomHintCount,
    bool? isPremium,
    DateTime? premiumUntil,
    DateTime? lastPremiumJokerClaim,
    bool? adsRemoved,
    String? language,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UserProfile(
      id: id ?? this.id,
      displayName: displayName ?? this.displayName,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      avatarId: avatarId ?? this.avatarId,
      revealLetterCount: revealLetterCount ?? this.revealLetterCount,
      skipCount: skipCount ?? this.skipCount,
      randomHintCount: randomHintCount ?? this.randomHintCount,
      isPremium: isPremium ?? this.isPremium,
      premiumUntil: premiumUntil ?? this.premiumUntil,
      lastPremiumJokerClaim:
          lastPremiumJokerClaim ?? this.lastPremiumJokerClaim,
      adsRemoved: adsRemoved ?? this.adsRemoved,
      language: language ?? this.language,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

/// Kullanıcı şehir ilerlemesi entity'si
class UserCityProgress {
  final String id;
  final String userId;
  final String cityId;
  final bool isCompleted;
  final DateTime? completedAt;
  final DateTime createdAt;

  UserCityProgress({
    required this.id,
    required this.userId,
    required this.cityId,
    this.isCompleted = false,
    this.completedAt,
    required this.createdAt,
  });

  /// JSON'dan oluştur
  factory UserCityProgress.fromJson(Map<String, dynamic> json) {
    return UserCityProgress(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      cityId: json['city_id'] as String,
      isCompleted: json['is_completed'] as bool? ?? false,
      completedAt: json['completed_at'] != null
          ? DateTime.parse(json['completed_at'] as String)
          : null,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  /// JSON'a dönüştür
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'city_id': cityId,
      'is_completed': isCompleted,
      'completed_at': completedAt?.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
    };
  }
}
