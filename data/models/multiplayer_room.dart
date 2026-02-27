// Multiplayer Oda Modeli
// Supabase'deki multiplayer_rooms tablosunu temsil eder

/// Oda durumu
enum RoomStatus {
  waiting, // Rakip bekleniyor
  playing, // Oyun devam ediyor
  finished, // Oyun bitti
  abandoned, // Oyuncu kaçtı
}

/// Kelime verisi
class WordData {
  final String word;
  final String hint;

  const WordData({required this.word, required this.hint});

  factory WordData.fromJson(Map<String, dynamic> json) {
    return WordData(
      word: json['word'] as String? ?? '',
      hint: json['hint'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {'word': word, 'hint': hint};
  }

  @override
  String toString() => 'WordData(word: $word, hint: $hint)';
}

/// Multiplayer Oda Modeli
class MultiplayerRoom {
  final String id;
  final String roomCode;
  final String hostId;
  final String? guestId;
  final String hostDisplayName;
  final String? guestDisplayName;
  final int hostAvatarId; // Host avatar ID'si (1-7)
  final int? guestAvatarId; // Guest avatar ID'si (1-7)
  final int questionCount;
  final RoomStatus status;
  final int currentQuestionIndex;
  final int hostScore;
  final int guestScore;
  final List<WordData> words;
  final String? gameType; // 'ranked', 'casual', 'friend'
  final DateTime createdAt;
  final DateTime updatedAt;

  // Timer sistemi için yeni alanlar
  final DateTime? questionStartTime; // Soru başlangıç zamanı
  final int timePerQuestion; // Soru başına süre (saniye)
  final bool hostAnswered; // Host cevap verdi mi?
  final bool guestAnswered; // Guest cevap verdi mi?

  // Abandon sistemi için
  final String? abandonedBy; // Kaçan oyuncunun ID'si

  // Simulated match için
  final bool isSimulated;
  final String? botProfileId;

  const MultiplayerRoom({
    required this.id,
    required this.roomCode,
    required this.hostId,
    this.guestId,
    required this.hostDisplayName,
    this.guestDisplayName,
    this.hostAvatarId = 1,
    this.guestAvatarId,
    required this.questionCount,
    required this.status,
    required this.currentQuestionIndex,
    required this.hostScore,
    required this.guestScore,
    required this.words,
    this.gameType,
    required this.createdAt,
    required this.updatedAt,
    this.questionStartTime,
    this.timePerQuestion = 60,
    this.hostAnswered = false,
    this.guestAnswered = false,
    this.abandonedBy,
    this.isSimulated = false,
    this.botProfileId,
  });

  /// Host avatar asset yolu
  String get hostAvatarPath => 'assets/avatars/$hostAvatarId.png';

  /// Guest avatar asset yolu
  String? get guestAvatarPath =>
      guestAvatarId != null ? 'assets/avatars/$guestAvatarId.png' : null;

  /// Mevcut kelime
  WordData? get currentWord {
    if (currentQuestionIndex >= 0 && currentQuestionIndex < words.length) {
      return words[currentQuestionIndex];
    }
    return null;
  }

  /// Oyun bitti mi?
  bool get isGameFinished =>
      status == RoomStatus.finished || status == RoomStatus.abandoned;

  /// Oyun terk edildi mi?
  bool get isAbandoned => status == RoomStatus.abandoned;

  /// Rakip katıldı mı?
  bool get hasGuest => guestId != null;

  /// Oyun başladı mı?
  bool get isPlaying => status == RoomStatus.playing;

  /// Kalan süre (saniye)
  int get remainingSeconds {
    if (questionStartTime == null) return timePerQuestion;
    final elapsed = DateTime.now()
        .toUtc()
        .difference(questionStartTime!)
        .inSeconds;
    final remaining = timePerQuestion - elapsed;
    return remaining > 0 ? remaining : 0;
  }

  /// Süre doldu mu?
  bool get isTimeUp => remainingSeconds <= 0;

  /// İki oyuncu da cevap verdi mi?
  bool get bothAnswered => hostAnswered && guestAnswered;

  /// Kazanan kim?
  String? get winnerId {
    if (!isGameFinished) return null;
    if (hostScore > guestScore) return hostId;
    if (guestScore > hostScore) return guestId;
    return null; // Berabere
  }

  /// Berabere mi?
  bool get isDraw => isGameFinished && hostScore == guestScore;

  factory MultiplayerRoom.fromJson(Map<String, dynamic> json) {
    // words JSONB'den parse et
    List<WordData> wordList = [];
    if (json['words'] != null) {
      if (json['words'] is List) {
        wordList = (json['words'] as List)
            .map((w) => WordData.fromJson(w as Map<String, dynamic>))
            .toList();
      }
    }

    return MultiplayerRoom(
      id: json['id'] as String? ?? '',
      roomCode: json['room_code'] as String? ?? '',
      hostId: json['host_id'] as String? ?? '',
      guestId: json['guest_id'] as String?,
      hostDisplayName: json['host_display_name'] as String? ?? '',
      guestDisplayName: json['guest_display_name'] as String?,
      hostAvatarId: json['host_avatar_id'] as int? ?? 1,
      guestAvatarId: json['guest_avatar_id'] as int?,
      questionCount: json['question_count'] as int? ?? 5,
      status: _parseStatus(json['status'] as String?),
      currentQuestionIndex: json['current_question_index'] as int? ?? 0,
      hostScore: json['host_score'] as int? ?? 0,
      guestScore: json['guest_score'] as int? ?? 0,
      words: wordList,
      gameType: json['game_type'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : DateTime.now(),
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'] as String)
          : DateTime.now(),
      // Timer alanları
      questionStartTime: json['question_start_time'] != null
          ? DateTime.parse(json['question_start_time'] as String)
          : null,
      timePerQuestion: json['time_per_question'] as int? ?? 60,
      hostAnswered: json['host_answered'] as bool? ?? false,
      guestAnswered: json['guest_answered'] as bool? ?? false,
      abandonedBy: json['abandoned_by'] as String?,
      isSimulated: json['is_simulated'] as bool? ?? false,
      botProfileId: json['bot_profile_id'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'room_code': roomCode,
      'host_id': hostId,
      'guest_id': guestId,
      'host_display_name': hostDisplayName,
      'guest_display_name': guestDisplayName,
      'host_avatar_id': hostAvatarId,
      'guest_avatar_id': guestAvatarId,
      'question_count': questionCount,
      'status': _statusToString(status),
      'current_question_index': currentQuestionIndex,
      'host_score': hostScore,
      'guest_score': guestScore,
      'words': words.map((w) => w.toJson()).toList(),
      'game_type': gameType,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      // Timer alanları
      'question_start_time': questionStartTime?.toIso8601String(),
      'time_per_question': timePerQuestion,
      'host_answered': hostAnswered,
      'guest_answered': guestAnswered,
      'abandoned_by': abandonedBy,
      'is_simulated': isSimulated,
      'bot_profile_id': botProfileId,
    };
  }

  MultiplayerRoom copyWith({
    String? id,
    String? roomCode,
    String? hostId,
    String? guestId,
    String? hostDisplayName,
    String? guestDisplayName,
    int? hostAvatarId,
    int? guestAvatarId,
    int? questionCount,
    RoomStatus? status,
    int? currentQuestionIndex,
    int? hostScore,
    int? guestScore,
    List<WordData>? words,
    String? gameType,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? questionStartTime,
    int? timePerQuestion,
    bool? hostAnswered,
    bool? guestAnswered,
    String? abandonedBy,
    bool? isSimulated,
    String? botProfileId,
  }) {
    return MultiplayerRoom(
      id: id ?? this.id,
      roomCode: roomCode ?? this.roomCode,
      hostId: hostId ?? this.hostId,
      guestId: guestId ?? this.guestId,
      hostDisplayName: hostDisplayName ?? this.hostDisplayName,
      guestDisplayName: guestDisplayName ?? this.guestDisplayName,
      hostAvatarId: hostAvatarId ?? this.hostAvatarId,
      guestAvatarId: guestAvatarId ?? this.guestAvatarId,
      questionCount: questionCount ?? this.questionCount,
      status: status ?? this.status,
      currentQuestionIndex: currentQuestionIndex ?? this.currentQuestionIndex,
      hostScore: hostScore ?? this.hostScore,
      guestScore: guestScore ?? this.guestScore,
      words: words ?? this.words,
      gameType: gameType ?? this.gameType,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      questionStartTime: questionStartTime ?? this.questionStartTime,
      timePerQuestion: timePerQuestion ?? this.timePerQuestion,
      hostAnswered: hostAnswered ?? this.hostAnswered,
      guestAnswered: guestAnswered ?? this.guestAnswered,
      abandonedBy: abandonedBy ?? this.abandonedBy,
      isSimulated: isSimulated ?? this.isSimulated,
      botProfileId: botProfileId ?? this.botProfileId,
    );
  }

  static RoomStatus _parseStatus(String? status) {
    switch (status) {
      case 'waiting':
        return RoomStatus.waiting;
      case 'playing':
        return RoomStatus.playing;
      case 'finished':
        return RoomStatus.finished;
      case 'abandoned':
        return RoomStatus.abandoned;
      default:
        return RoomStatus.waiting;
    }
  }

  static String _statusToString(RoomStatus status) {
    switch (status) {
      case RoomStatus.waiting:
        return 'waiting';
      case RoomStatus.playing:
        return 'playing';
      case RoomStatus.finished:
        return 'finished';
      case RoomStatus.abandoned:
        return 'abandoned';
    }
  }

  @override
  String toString() {
    return 'MultiplayerRoom(id: $id, roomCode: $roomCode, status: $status, '
        'host: $hostDisplayName, guest: $guestDisplayName, '
        'score: $hostScore-$guestScore, question: $currentQuestionIndex/${words.length})';
  }
}

/// Oyuncu oyun durumu
class PlayerGameState {
  final String id;
  final String roomId;
  final String playerId;
  final List<String> selectedLetters;
  final List<int> revealedIndices;
  final bool wordCompleted;
  final DateTime updatedAt;

  const PlayerGameState({
    required this.id,
    required this.roomId,
    required this.playerId,
    required this.selectedLetters,
    required this.revealedIndices,
    required this.wordCompleted,
    required this.updatedAt,
  });

  factory PlayerGameState.fromJson(Map<String, dynamic> json) {
    return PlayerGameState(
      id: json['id'] as String? ?? '',
      roomId: json['room_id'] as String? ?? '',
      playerId: json['player_id'] as String? ?? '',
      selectedLetters:
          (json['selected_letters'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
      revealedIndices:
          (json['revealed_indices'] as List<dynamic>?)
              ?.map((e) => e as int)
              .toList() ??
          [],
      wordCompleted: json['word_completed'] as bool? ?? false,
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'] as String)
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'room_id': roomId,
      'player_id': playerId,
      'selected_letters': selectedLetters,
      'revealed_indices': revealedIndices,
      'word_completed': wordCompleted,
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  PlayerGameState copyWith({
    String? id,
    String? roomId,
    String? playerId,
    List<String>? selectedLetters,
    List<int>? revealedIndices,
    bool? wordCompleted,
    DateTime? updatedAt,
  }) {
    return PlayerGameState(
      id: id ?? this.id,
      roomId: roomId ?? this.roomId,
      playerId: playerId ?? this.playerId,
      selectedLetters: selectedLetters ?? this.selectedLetters,
      revealedIndices: revealedIndices ?? this.revealedIndices,
      wordCompleted: wordCompleted ?? this.wordCompleted,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Kaç harf girilmiş?
  int get filledBoxCount => selectedLetters.length + revealedIndices.length;

  @override
  String toString() {
    return 'PlayerGameState(playerId: $playerId, letters: ${selectedLetters.length}, '
        'revealed: ${revealedIndices.length}, completed: $wordCompleted)';
  }
}
