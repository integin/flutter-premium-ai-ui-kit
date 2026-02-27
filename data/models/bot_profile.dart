
class BotProfile {
  final String id;
  final String displayName;
  final String? displayNameEn;
  final int avatarId;
  final int basePusula;
  final double skillLevel;
  final double typingSpeed;
  final double hesitationRate;
  final bool isActive;

  BotProfile({
    required this.id,
    required this.displayName,
    this.displayNameEn,
    required this.avatarId,
    required this.basePusula,
    required this.skillLevel,
    required this.typingSpeed,
    required this.hesitationRate,
    required this.isActive,
  });

  factory BotProfile.fromJson(Map<String, dynamic> json) {
    return BotProfile(
      id: json['id'] as String,
      displayName: json['display_name'] as String,
      displayNameEn: json['display_name_en'] as String?,
      avatarId: json['avatar_id'] as int? ?? 1,
      basePusula: json['base_pusula'] as int? ?? 100,
      skillLevel: (json['skill_level'] as num?)?.toDouble() ?? 0.5,
      typingSpeed: (json['typing_speed'] as num?)?.toDouble() ?? 1.0,
      hesitationRate: (json['hesitation_rate'] as num?)?.toDouble() ?? 0.2,
      isActive: json['is_active'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'display_name': displayName,
      'display_name_en': displayNameEn,
      'avatar_id': avatarId,
      'base_pusula': basePusula,
      'skill_level': skillLevel,
      'typing_speed': typingSpeed,
      'hesitation_rate': hesitationRate,
      'is_active': isActive,
    };
  }

  /// Aktif dildeki ismi getir
  String getName(String languageCode) {
    if (languageCode == 'en' && displayNameEn != null && displayNameEn!.isNotEmpty) {
      return displayNameEn!;
    }
    return displayName;
  }
}
