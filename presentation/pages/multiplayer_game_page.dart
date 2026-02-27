import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:ui';
import '../../../../core/services/multiplayer_service.dart';
import '../../../../core/services/joker_service.dart';
import '../../data/models/multiplayer_room.dart';
import '../widgets/game_timer_widget.dart';
import 'online_matchmaking_page.dart';
import '../../../../core/extensions/context_extensions.dart';

/// Multiplayer Oyun Sayfası
///
/// İki oyuncunun gerçek zamanlı kelime yarışması yaptığı sayfa.
/// - Üstte rakibin kutuları (harfler gizli)
/// - Ortada soru
/// - Altta benim kutularım + jokerler + klavye
class MultiplayerGamePage extends StatefulWidget {
  const MultiplayerGamePage({super.key});

  @override
  State<MultiplayerGamePage> createState() => _MultiplayerGamePageState();
}

class _MultiplayerGamePageState extends State<MultiplayerGamePage>
    with TickerProviderStateMixin {
  final MultiplayerService _multiplayerService = MultiplayerService();
  final JokerService _jokerService = JokerService();

  // Harf açma modu
  bool _revealLetterMode = false;

  // Sayfadan çıkış yapılıyor mu?
  bool _isLeaving = false;

  // Titreme animasyonu
  AnimationController? _shakeController;
  Animation<double>? _shakeAnimation;

  // GlobalKey'ler (animasyon koordinatları için - gelecekte kullanılacak)
  // ignore: unused_field
  final List<GlobalKey> _poolKeys = [];
  // ignore: unused_field
  final List<GlobalKey> _wordBoxKeys = [];

  @override
  void initState() {
    super.initState();
    _multiplayerService.addListener(_onServiceChanged);
    _jokerService.addListener(_onJokerChanged);
    _initShakeAnimation();
  }

  @override
  void dispose() {
    _multiplayerService.removeListener(_onServiceChanged);
    _jokerService.removeListener(_onJokerChanged);
    _shakeController?.dispose();
    super.dispose();
  }

  void _initShakeAnimation() {
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
    );

    _shakeAnimation = Tween<double>(begin: -3, end: 3).animate(
      CurvedAnimation(parent: _shakeController!, curve: Curves.elasticIn),
    );

    _shakeController!.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _shakeController!.reverse();
      } else if (status == AnimationStatus.dismissed && _revealLetterMode) {
        _shakeController!.forward();
      }
    });
  }

  void _onServiceChanged() {
    // Sayfadan çıkış yapılıyorsa setState çağırma
    if (_isLeaving) return;

    if (mounted) {
      setState(() {});

      final room = _multiplayerService.currentRoom;

      // Rakip kaçtı mı?
      if (room != null &&
          room.isAbandoned &&
          room.abandonedBy != _multiplayerService.userId) {
        _showOpponentAbandonedDialog();
        return;
      }

      // Oyun bitti mi?
      if (room != null && room.isGameFinished) {
        _showGameResultDialog();
      }
    }
  }

  void _onJokerChanged() {
    if (mounted) setState(() {});
  }

  void _onRevealLetterTap() {
    if (_jokerService.revealLetterCount <= 0) return;

    setState(() {
      _revealLetterMode = true;
    });
    _shakeController?.forward();
  }

  void _cancelRevealLetterMode() {
    setState(() {
      _revealLetterMode = false;
    });
    _shakeController?.stop();
    _shakeController?.reset();
  }

  Future<void> _onWordBoxTap(int index) async {
    final myState = _multiplayerService.myGameState;
    if (myState == null) return;

    // Reveal modu açıksa joker kullan
    if (_revealLetterMode) {
      // Zaten açılmış mı?
      if (myState.revealedIndices.contains(index)) {
        _cancelRevealLetterMode();
        return;
      }

      // Joker kullan
      final success = await _jokerService.useRevealLetter();
      if (!success) {
        _cancelRevealLetterMode();
        return;
      }

      // Harfi aç
      await _multiplayerService.revealLetter(index);
      _cancelRevealLetterMode();
      return;
    }

    // Normal mod: Kutuya tıklandığında harfi havuza geri gönder
    // Boşluk hesapla
    final room = _multiplayerService.currentRoom;
    if (room == null) return;
    final currentWord = room.currentWord;
    if (currentWord == null) return;

    // Revealed indeksler hariç, bu pozisyonda bir harf var mı?
    if (myState.revealedIndices.contains(index)) return;

    // Bu index için seçilen harfin sırasını bul
    // Revealed olmayan ve boşluk olmayan pozisyonları say
    int selectedIndex = -1;
    int countBefore = 0;
    for (int i = 0; i < index; i++) {
      if (i < currentWord.word.length && currentWord.word[i] != ' ' && !myState.revealedIndices.contains(i)) {
        countBefore++;
      }
    }
    
    // Bu pozisyon boşluk mu?
    if (index < currentWord.word.length && currentWord.word[index] == ' ') return;
    
    // Revealed değilse selected içinde olmalı
    selectedIndex = countBefore;
    
    if (selectedIndex >= 0 && selectedIndex < myState.selectedLetters.length) {
      _multiplayerService.returnLetterToPool(selectedIndex);
    }
  }

  Future<void> _onRandomHintTap() async {
    if (_jokerService.randomHintCount <= 0) return;

    final success = await _jokerService.useRandomHint();
    if (!success) return;

    await _multiplayerService.revealRandomLetter();
  }

  /// Soruyu Çöz jokerine tıklandığında
  Future<void> _onSolveTap() async {
    if (_jokerService.skipCount <= 0) return;
    if (_multiplayerService.solveMode) return;

    await _multiplayerService.startSolveMode();
  }

  /// Soruyu Çöz onaylandığında
  Future<void> _onConfirmSolve() async {
    await _multiplayerService.confirmSolve();
  }

  /// Rakip kaçtığında gösterilecek dialog
  void _showOpponentAbandonedDialog() {
    final room = _multiplayerService.currentRoom;
    if (room == null) return;

    final abandonedByName = room.abandonedBy == room.hostId
        ? room.hostDisplayName
        : room.guestDisplayName ?? context.l10n.multiplayer_opponent;

    if (!mounted) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: Colors.white,
        contentPadding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
        actionsPadding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
        title: Text(
          context.l10n.multiplayer_opponentAbandoned_title,
          style: GoogleFonts.poppins(
            fontSize: 24,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF5D4037),
          ),
          textAlign: TextAlign.center,
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Mesaj
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF81C784).withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: const Color(0xFF81C784).withValues(alpha: 0.3),
                ),
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.emoji_events_rounded,
                    color: Color(0xFF81C784),
                    size: 48,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    context.l10n.multiplayer_opponentAbandoned_message(
                      abandonedByName,
                    ),
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFF5D4037),
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    context.l10n.multiplayer_youWon,
                    style: GoogleFonts.poppins(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF388E3C),
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Pusula kazancı
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF81C784).withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: const Color(0xFF81C784).withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.explore_rounded,
                    color: Color(0xFF81C784),
                    size: 24,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '+20',
                    style: GoogleFonts.poppins(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF388E3C),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    context.l10n.label_pusula,
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFF5D4037),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () async {
                _isLeaving = true;
                _multiplayerService.removeListener(_onServiceChanged);
                _jokerService.removeListener(_onJokerChanged);

                if (dialogContext.mounted) {
                  Navigator.of(dialogContext).pop();
                }

                await _multiplayerService.leaveRoom();
                _multiplayerService.clear();

                if (mounted) {
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(
                      builder: (context) => const OnlineMatchmakingPage(),
                    ),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF81C784),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 2,
              ),
              child: Text(
                context.l10n.multiplayer_backToLobby,
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showGameResultDialog() async {
    final room = _multiplayerService.currentRoom;
    if (room == null) return;

    final isHost = _multiplayerService.isHost;
    final myScore = isHost ? room.hostScore : room.guestScore;
    final opponentScore = isHost ? room.guestScore : room.hostScore;
    final myName = isHost
        ? room.hostDisplayName
        : room.guestDisplayName ?? context.l10n.multiplayer_opponent;
    final opponentName = isHost
        ? room.guestDisplayName ?? context.l10n.multiplayer_opponent
        : room.hostDisplayName;

    final isWinner = myScore > opponentScore;
    final isDraw = myScore == opponentScore;

    // Pusula değişimini hesapla (sadece gösterim için, işleme multiplayer_service'te yapılıyor)
    // Kazanç: +20, Mağlubiyet: -20, Berabere: +10
    final pusulaChange = isWinner ? 20 : (isDraw ? 10 : -20);

    if (!mounted) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: Colors.white,
        contentPadding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
        actionsPadding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
        title: Text(
          isDraw
              ? context.l10n.multiplayer_result_draw
              : (isWinner
                    ? context.l10n.multiplayer_result_won
                    : context.l10n.multiplayer_result_lost),
          style: GoogleFonts.poppins(
            fontSize: 24,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF5D4037),
          ),
          textAlign: TextAlign.center,
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Skor tablosu
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFF5E6D3),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  // Ben
                  Expanded(
                    child: Column(
                      children: [
                        Text(
                          myName,
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: const Color(0xFF5D4037),
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '$myScore',
                          style: GoogleFonts.poppins(
                            fontSize: 32,
                            fontWeight: FontWeight.w700,
                            color: isWinner || isDraw
                                ? const Color(0xFF81C784)
                                : const Color(0xFFE57373),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Text(
                      '-',
                      style: GoogleFonts.poppins(
                        fontSize: 24,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF8D6E63),
                      ),
                    ),
                  ),
                  // Rakip
                  Expanded(
                    child: Column(
                      children: [
                        Text(
                          opponentName,
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: const Color(0xFF5D4037),
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '$opponentScore',
                          style: GoogleFonts.poppins(
                            fontSize: 32,
                            fontWeight: FontWeight.w700,
                            color: !isWinner && !isDraw
                                ? const Color(0xFF81C784)
                                : const Color(0xFF8D6E63),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Pusula değişimi (Online maç için)
            if (room.gameType == 'ranked' || room.gameType == 'casual') ...[
              const SizedBox(height: 16),
              _buildSimplePusulaChangeWidget(pusulaChange, isWinner, isDraw),
            ],
          ],
        ),
        actions: [
          // Tam genişlikte belirgin buton
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () async {
                // Çıkış flag'ini ayarla - setState çağrılmasını engelle
                _isLeaving = true;

                // Listener'ları kaldır
                _multiplayerService.removeListener(_onServiceChanged);
                _jokerService.removeListener(_onJokerChanged);

                // Dialog'u kapat
                if (dialogContext.mounted) {
                  Navigator.of(dialogContext).pop();
                }

                // Odadan ayrıl ve servisi temizle
                await _multiplayerService.leaveRoom();
                _multiplayerService.clear();

                // Online Matchmaking sayfasına dön (pushReplacement ile açıldığı için pop çalışmaz)
                if (mounted) {
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(
                      builder: (context) => const OnlineMatchmakingPage(),
                    ),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFD4A574),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 2,
              ),
              child: Text(
                context.l10n.multiplayer_backToLobby,
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final room = _multiplayerService.currentRoom;
    final myState = _multiplayerService.myGameState;
    final opponentState = _multiplayerService.opponentGameState;

    if (room == null) {
      return Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFF5E6D3), Color(0xFFE8D5C4)],
            ),
          ),
          child: const Center(
            child: CircularProgressIndicator(color: Color(0xFFD4A574)),
          ),
        ),
      );
    }

    final isHost = _multiplayerService.isHost;
    final myName = isHost
        ? room.hostDisplayName
        : room.guestDisplayName ?? context.l10n.common_me;
    final opponentName = isHost
        ? room.guestDisplayName ?? context.l10n.multiplayer_opponent
        : room.hostDisplayName;
    final myScore = isHost ? room.hostScore : room.guestScore;
    final opponentScore = isHost ? room.guestScore : room.hostScore;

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

          // Blur overlay
          Positioned.fill(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: Container(color: Colors.white.withValues(alpha: 0.3)),
            ),
          ),

          // İçerik
          SafeArea(
            child: Column(
              children: [
                // Üst Bar (Timer dahil)
                _buildTopBar(room, myScore, opponentScore),

                const SizedBox(height: 12),

                // Scrollable içerik
                Expanded(
                  child: SingleChildScrollView(
                    physics: const ClampingScrollPhysics(),
                    child: Column(
                      children: [
                        // Rakibin kutuları
                        _buildOpponentSection(
                          opponentName,
                          opponentState,
                          room,
                        ),

                        const SizedBox(height: 12),

                        // Soru kartı
                        _buildQuestionCard(room),

                        const SizedBox(height: 8),

                        // Harf seçme modu bildirimi
                        if (_revealLetterMode) _buildRevealModeNotice(),

                        // Soruyu Çöz modu bildirimi
                        if (_multiplayerService.solveMode)
                          _buildSolveModeNotice(room),

                        // Benim kutularım
                        _buildMySection(myName, myState, room),

                        const SizedBox(height: 12),

                        // Joker butonları (scroll içinde)
                        _buildJokerButtons(),

                        const SizedBox(height: 8),
                      ],
                    ),
                  ),
                ),

                // Harf Havuzu (Yeni Grid Sistemi)
                _buildLetterGrid(),

                const SizedBox(height: 8),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopBar(MultiplayerRoom room, int myScore, int opponentScore) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          // Çıkış butonu
          _buildGlassButton(
            onTap: () {
              // Oyun devam ediyorsa puan kaybı uyarısı göster
              final isGamePlaying = room.status == RoomStatus.playing;

              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: Text(
                    isGamePlaying
                        ? context.l10n.dialog_attention
                        : context.l10n.dialog_exitGame_title,
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
                  ),
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isGamePlaying
                            ? context.l10n.multiplayer_exitPenalty_warning
                            : context.l10n.dialog_exitGame_content,
                        style: GoogleFonts.poppins(),
                      ),
                      if (isGamePlaying) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.red.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: Colors.red.withValues(alpha: 0.3),
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.warning_amber_rounded,
                                color: Colors.red,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  context.l10n.multiplayer_exitPenalty_label,
                                  style: GoogleFonts.poppins(
                                    color: Colors.red,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text(
                        context.l10n.common_cancel,
                        style: GoogleFonts.poppins(),
                      ),
                    ),
                    TextButton(
                      onPressed: () async {
                        // Çıkış flag'ini ayarla
                        _isLeaving = true;

                        // Listener'ları kaldır
                        _multiplayerService.removeListener(_onServiceChanged);
                        _jokerService.removeListener(_onJokerChanged);

                        // Dialog'u kapat
                        Navigator.pop(context);

                        // Oyun devam ediyorsa abandonGame çağır (puan kaybı)
                        // Değilse normal leaveRoom
                        if (isGamePlaying) {
                          await _multiplayerService.abandonGame();
                        } else {
                          await _multiplayerService.leaveRoom();
                        }
                        _multiplayerService.clear();

                        // Online Matchmaking sayfasına dön
                        if (mounted) {
                          Navigator.of(this.context).pushReplacement(
                            MaterialPageRoute(
                              builder: (context) =>
                                  const OnlineMatchmakingPage(),
                            ),
                          );
                        }
                      },
                      child: Text(
                        isGamePlaying
                            ? context.l10n.multiplayer_exitPenalty_confirm
                            : context.l10n.common_exit,
                        style: GoogleFonts.poppins(color: Colors.red),
                      ),
                    ),
                  ],
                ),
              );
            },
            child: const Icon(
              Icons.close_rounded,
              color: Color(0xFF5D4037),
              size: 24,
            ),
          ),

          const SizedBox(width: 8),

          // Timer Widget
          if (room.status == RoomStatus.playing)
            CompactTimerWidget(
              remainingSeconds: _multiplayerService.remainingSeconds,
              totalSeconds: room.timePerQuestion,
            ),

          const Spacer(),

          // Soru sayacı
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.8),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              context.l10n.multiplayer_questionCounter(
                room.currentQuestionIndex + 1,
                room.words.length,
              ),
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF5D4037),
              ),
            ),
          ),

          const Spacer(),

          // Skor
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.8),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.emoji_events_rounded,
                  color: Color(0xFFD4A574),
                  size: 18,
                ),
                const SizedBox(width: 8),
                Text(
                  '$myScore - $opponentScore',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF5D4037),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOpponentSection(
    String name,
    PlayerGameState? state,
    MultiplayerRoom room,
  ) {
    final currentWord = room.currentWord;
    if (currentWord == null) return const SizedBox.shrink();

    final wordLength = currentWord.word.length;
    final filledCount = state?.filledBoxCount ?? 0;

    // Rakibin avatar ID'si
    final isHost = _multiplayerService.isHost;
    final opponentAvatarId = isHost
        ? room.guestAvatarId ?? 1
        : room.hostAvatarId;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFD4A574).withValues(alpha: 0.2),
        ),
      ),
      child: Column(
        children: [
          // Rakip avatarı ve adı
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Rakip avatarı
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: const Color(0xFF8D6E63).withValues(alpha: 0.3),
                    width: 1.5,
                  ),
                ),
                child: ClipOval(
                  child: Image.asset(
                    'assets/avatars/$opponentAvatarId.png',
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        color: const Color(0xFF8D6E63).withValues(alpha: 0.15),
                        child: const Icon(
                          Icons.person_outline_rounded,
                          color: Color(0xFF8D6E63),
                          size: 16,
                        ),
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                name,
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF8D6E63),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Rakibin kutuları (harfler gizli) - Dinamik genişlik (çok kelimeli cevaplar için satır bölme)
          LayoutBuilder(
            builder: (context, constraints) {
              // Kelimeleri boşluklara göre böl
              final wordParts = currentWord.word.split(' ');
              final isMultiWord = wordParts.length > 1;

              // Toplam harf sayısını hesapla (boşluklar hariç)
              // final letterCount = currentWord.word.replaceAll(' ', '').length;

              // Kutu boyutlarını hesapla
              double boxWidth;
              double boxHeight;

              if (isMultiWord) {
                // Çok kelimeli: Her satır için ayrı hesapla, daha küçük kutular
                final maxWordLength = wordParts.isEmpty
                    ? 0
                    : wordParts
                          .map((w) => w.length)
                          .fold(0, (a, b) => a > b ? a : b);
                final totalMargin = 6.0 * maxWordLength;
                final availableWidth = constraints.maxWidth - totalMargin - 16;
                boxWidth = (availableWidth / maxWordLength).clamp(20.0, 28.0);
                boxHeight = boxWidth * 1.1;
              } else {
                // Tek kelime: Normal boyut
                final totalMargin = 6.0 * wordLength;
                final availableWidth = constraints.maxWidth - totalMargin - 16;
                boxWidth = (availableWidth / wordLength).clamp(24.0, 32.0);
                boxHeight = boxWidth * 1.2;
              }

              // Çok kelimeli cevaplar için satırlara böl
              if (isMultiWord) {
                int globalIndex = 0;
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: wordParts.asMap().entries.map((entry) {
                    final partIndex = entry.key;
                    final word = entry.value;
                    final startIndex = globalIndex;

                    final row = Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(word.length, (localIndex) {
                        final index = startIndex + localIndex;
                        final isFilled = index < filledCount;

                        return Container(
                          width: boxWidth,
                          height: boxHeight,
                          margin: const EdgeInsets.symmetric(horizontal: 2),
                          decoration: BoxDecoration(
                            color: isFilled
                                ? const Color(0xFFD4A574).withValues(alpha: 0.3)
                                : Colors.white.withValues(alpha: 0.5),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: isFilled
                                  ? const Color(
                                      0xFFD4A574,
                                    ).withValues(alpha: 0.5)
                                  : const Color(
                                      0xFFD4A574,
                                    ).withValues(alpha: 0.2),
                            ),
                          ),
                          child: Center(
                            child: isFilled
                                ? const Icon(
                                    Icons.circle,
                                    color: Color(0xFFD4A574),
                                    size: 6,
                                  )
                                : null,
                          ),
                        );
                      }),
                    );

                    // Global index'i güncelle (kelime + boşluk)
                    globalIndex += word.length;
                    if (partIndex < wordParts.length - 1) {
                      globalIndex += 1; // Boşluk için
                    }

                    return Padding(
                      padding: EdgeInsets.only(
                        bottom: partIndex < wordParts.length - 1 ? 4 : 0,
                      ),
                      child: row,
                    );
                  }).toList(),
                );
              }

              // Tek kelime için normal gösterim
              return Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(wordLength, (index) {
                  final isSpacePosition = currentWord.word[index] == ' ';
                  final isFilled = index < filledCount;

                  // Boşluk kutucuğu için özel tasarım
                  if (isSpacePosition) {
                    return Container(
                      width: boxWidth * 0.6, // Daha dar
                      height: boxHeight,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE0E0E0).withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: const Color(0xFF9E9E9E).withValues(alpha: 0.3),
                          width: 1,
                        ),
                      ),
                      child: Center(
                        child: Container(
                          width: boxWidth * 0.3,
                          height: 2,
                          color: const Color(0xFF9E9E9E).withValues(alpha: 0.5),
                        ),
                      ),
                    );
                  }

                  return Container(
                    width: boxWidth,
                    height: boxHeight,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: BoxDecoration(
                      color: isFilled
                          ? const Color(0xFFD4A574).withValues(alpha: 0.3)
                          : Colors.white.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: isFilled
                            ? const Color(0xFFD4A574).withValues(alpha: 0.5)
                            : const Color(0xFFD4A574).withValues(alpha: 0.2),
                      ),
                    ),
                    child: Center(
                      child: isFilled
                          ? const Icon(
                              Icons.circle,
                              color: Color(0xFFD4A574),
                              size: 8,
                            )
                          : null,
                    ),
                  );
                }),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildQuestionCard(MultiplayerRoom room) {
    final currentWord = room.currentWord;
    if (currentWord == null) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: const Color(0xFFD4A574).withValues(alpha: 0.3),
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFD4A574).withValues(alpha: 0.15),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.quiz_outlined,
                  color: Color(0xFFD4A574),
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  context.l10n.game_question,
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFFD4A574),
                    letterSpacing: 1.0,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              currentWord.hint,
              style: GoogleFonts.poppins(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF5D4037),
                height: 1.4,
              ),
              textAlign: TextAlign.center,
              softWrap: true,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRevealModeNotice() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFFE8A87C).withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: const Color(0xFFE8A87C).withValues(alpha: 0.5),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.touch_app_rounded,
              color: Color(0xFFD4956A),
              size: 20,
            ),
            const SizedBox(width: 8),
            Text(
              context.l10n.game_selectLetterToReveal,
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: const Color(0xFFD4956A),
              ),
            ),
            const SizedBox(width: 12),
            GestureDetector(
              onTap: _cancelRevealLetterMode,
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: const Color(0xFFE57373).withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.close,
                  color: Color(0xFFE57373),
                  size: 16,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Soruyu Çöz modu bildirimi - Cevap gösterilir ve Devam Et butonu
  Widget _buildSolveModeNotice(MultiplayerRoom room) {
    final currentWord = room.currentWord;
    if (currentWord == null) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        margin: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: const Color(0xFF81C784).withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: const Color(0xFF81C784).withValues(alpha: 0.5),
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF81C784).withValues(alpha: 0.2),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Başlık
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.lightbulb_rounded,
                  color: Color(0xFF388E3C),
                  size: 24,
                ),
                const SizedBox(width: 8),
                Text(
                  context.l10n.game_answer,
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF388E3C),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Cevap kelimesi
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: const Color(0xFF81C784).withValues(alpha: 0.3),
                ),
              ),
              child: Text(
                currentWord.word,
                style: GoogleFonts.poppins(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF388E3C),
                  letterSpacing: 4,
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Devam Et butonu
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _onConfirmSolve,
                icon: const Icon(Icons.arrow_forward_rounded, size: 20),
                label: Text(
                  context.l10n.game_continue,
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF81C784),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 2,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMySection(
    String name,
    PlayerGameState? state,
    MultiplayerRoom room,
  ) {
    final currentWord = room.currentWord;
    if (currentWord == null) return const SizedBox.shrink();

    final wordLength = currentWord.word.length;
    final selectedLetters = state?.selectedLetters ?? [];
    final revealedIndices = state?.revealedIndices ?? [];

    // Benim avatar ID'm
    final isHost = _multiplayerService.isHost;
    final myAvatarId = isHost ? room.hostAvatarId : room.guestAvatarId ?? 1;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFD4A574).withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        children: [
          // Benim avatarım ve adım
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Benim avatarım
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: const Color(0xFFD4A574).withValues(alpha: 0.5),
                    width: 2,
                  ),
                ),
                child: ClipOval(
                  child: Image.asset(
                    'assets/avatars/$myAvatarId.png',
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        color: const Color(0xFFD4A574).withValues(alpha: 0.15),
                        child: const Icon(
                          Icons.person_rounded,
                          color: Color(0xFFD4A574),
                          size: 16,
                        ),
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                name,
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF5D4037),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Benim kutularım - Dinamik genişlik (çok kelimeli cevaplar için satır bölme)
          LayoutBuilder(
            builder: (context, constraints) {
              // Kelimeleri boşluklara göre böl
              final wordParts = currentWord.word.split(' ');
              final isMultiWord = wordParts.length > 1;

              // Kutu boyutlarını hesapla
              double boxWidth;
              double boxHeight;
              double fontSize;

              if (isMultiWord) {
                // Çok kelimeli: Her satır için ayrı hesapla
                final maxWordLength = wordParts.isEmpty
                    ? 0
                    : wordParts
                          .map((w) => w.length)
                          .fold(0, (a, b) => a > b ? a : b);
                final totalMargin = 4.0 * maxWordLength;
                final availableWidth = constraints.maxWidth - totalMargin - 16;
                boxWidth = (availableWidth / maxWordLength).clamp(24.0, 32.0);
                boxHeight = boxWidth * 1.15;
                fontSize = (boxWidth * 0.5).clamp(12.0, 16.0);
              } else {
                // Tek kelime: Normal boyut
                final totalMargin = 6.0 * wordLength;
                final availableWidth = constraints.maxWidth - totalMargin - 16;
                boxWidth = (availableWidth / wordLength).clamp(28.0, 40.0);
                boxHeight = boxWidth * 1.2;
                fontSize = (boxWidth * 0.5).clamp(14.0, 20.0);
              }

              // Çok kelimeli cevaplar için satırlara böl
              if (isMultiWord) {
                int globalIndex = 0;
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: wordParts.asMap().entries.map((entry) {
                    final partIndex = entry.key;
                    final word = entry.value;
                    final startIndex = globalIndex;

                    final row = Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(word.length, (localIndex) {
                        final index = startIndex + localIndex;

                        final isRevealed = revealedIndices.contains(index);
                        final isSpacePosition = currentWord.word[index] == ' ';
                        String letter = '';

                        if (isRevealed || isSpacePosition) {
                          letter = currentWord.word[index];
                        } else {
                          // Açılmamış pozisyonlara seçilen harfleri yerleştir
                          int adjustedIdx = 0;
                          for (int i = 0; i < index; i++) {
                            if (currentWord.word[i] != ' ' &&
                                !revealedIndices.contains(i)) {
                              adjustedIdx++;
                            }
                          }
                          if (adjustedIdx >= 0 &&
                              adjustedIdx < selectedLetters.length) {
                            letter = selectedLetters[adjustedIdx];
                          }
                        }

                        final hasLetter = letter.isNotEmpty;

                        // Boşluk kontrolü (kelime içi boşluklar için - row içinde)
                        // Not: split(' ') ile kelimeleri ayırdığımız için row içinde boşluk olmaz
                        // ancak word[localIndex] ile değil currentWord.word[index] ile baktığımız için
                        // ve zaten split edilmiş kelimeler üzerinde döndüğümüz için burada boşluk karakteri gelmemeli.
                        // Yine de güvenlik için existing logic'i koruyoruz ama
                        // split mantığında boşluklar kelimeler arasında kalır, kelime içinde olmaz.
                        // Bu yüzden buradaki isSpacePosition false dönecektir.
                        // Kelime *aralarındaki* boşlukları Column yapısı hallediyor.

                        Widget boxWidget = AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: boxWidth,
                          height: boxHeight,
                          margin: const EdgeInsets.symmetric(horizontal: 2),
                          decoration: BoxDecoration(
                            color: isRevealed
                                ? const Color(
                                    0xFF81C784,
                                  ).withValues(alpha: 0.15)
                                : (hasLetter
                                      ? Colors.white
                                      : Colors.white.withValues(alpha: 0.5)),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: _revealLetterMode && !isRevealed
                                  ? const Color(0xFFE8A87C)
                                  : (isRevealed
                                        ? const Color(0xFF81C784)
                                        : (hasLetter
                                              ? const Color(0xFFD4A574)
                                              : const Color(
                                                  0xFFD4A574,
                                                ).withValues(alpha: 0.3))),
                              width: _revealLetterMode && !isRevealed ? 2.5 : 2,
                            ),
                            boxShadow:
                                hasLetter || (_revealLetterMode && !isRevealed)
                                ? [
                                    BoxShadow(
                                      color: _revealLetterMode && !isRevealed
                                          ? const Color(
                                              0xFFE8A87C,
                                            ).withValues(alpha: 0.3)
                                          : const Color(
                                              0xFFD4A574,
                                            ).withValues(alpha: 0.2),
                                      blurRadius: 8,
                                      offset: const Offset(0, 4),
                                    ),
                                  ]
                                : null,
                          ),
                          child: Center(
                            child: Text(
                              letter,
                              style: GoogleFonts.poppins(
                                fontSize: fontSize,
                                fontWeight: FontWeight.w700,
                                color: isRevealed
                                    ? const Color(0xFF388E3C)
                                    : const Color(0xFF5D4037),
                              ),
                            ),
                          ),
                        );

                        // Harf seçme modunda tıklanabilir
                        if (_revealLetterMode && !isRevealed) {
                          return GestureDetector(
                            onTap: () => _onWordBoxTap(index),
                            child: AnimatedBuilder(
                              animation: _shakeAnimation!,
                              builder: (context, child) {
                                return Transform.translate(
                                  offset: Offset(_shakeAnimation!.value, 0),
                                  child: child,
                                );
                              },
                              child: boxWidget,
                            ),
                          );
                        }

                        return boxWidget;
                      }),
                    );

                    // Global index'i güncelle (kelime + boşluk)
                    globalIndex += word.length;
                    if (partIndex < wordParts.length - 1) {
                      globalIndex += 1; // Boşluk için atla
                    }

                    return Padding(
                      padding: EdgeInsets.only(
                        bottom: partIndex < wordParts.length - 1 ? 8 : 0,
                      ),
                      child: row,
                    );
                  }).toList(),
                );
              }

              return Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(wordLength, (index) {
                  final isRevealed = revealedIndices.contains(index);
                  final isSpacePosition = currentWord.word[index] == ' ';
                  String letter = '';

                  if (isRevealed || isSpacePosition) {
                    letter = currentWord.word[index];
                  } else {
                    // Açılmamış pozisyonlara seçilen harfleri yerleştir
                    // Boşluk pozisyonlarını atla
                    int adjustedIdx = 0;
                    for (int i = 0; i < index; i++) {
                      if (currentWord.word[i] != ' ' &&
                          !revealedIndices.contains(i)) {
                        adjustedIdx++;
                      }
                    }
                    if (adjustedIdx >= 0 &&
                        adjustedIdx < selectedLetters.length) {
                      letter = selectedLetters[adjustedIdx];
                    }
                  }

                  final hasLetter = letter.isNotEmpty;

                  // Boşluk kutucuğu için özel tasarım
                  if (isSpacePosition) {
                    return Container(
                      width: boxWidth * 0.6, // Daha dar
                      height: boxHeight,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE0E0E0).withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: const Color(0xFF9E9E9E).withValues(alpha: 0.3),
                          width: 1,
                        ),
                      ),
                      child: Center(
                        child: Container(
                          width: boxWidth * 0.3,
                          height: 2,
                          color: const Color(0xFF9E9E9E).withValues(alpha: 0.5),
                        ),
                      ),
                    );
                  }

                  Widget boxWidget = AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: boxWidth,
                    height: boxHeight,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: BoxDecoration(
                      color: isRevealed
                          ? const Color(0xFF81C784).withValues(alpha: 0.15)
                          : (hasLetter
                                ? Colors.white
                                : Colors.white.withValues(alpha: 0.5)),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: _revealLetterMode && !isRevealed
                            ? const Color(0xFFE8A87C)
                            : (isRevealed
                                  ? const Color(0xFF81C784)
                                  : (hasLetter
                                        ? const Color(0xFFD4A574)
                                        : const Color(
                                            0xFFD4A574,
                                          ).withValues(alpha: 0.3))),
                        width: _revealLetterMode && !isRevealed ? 2.5 : 2,
                      ),
                      boxShadow: hasLetter || (_revealLetterMode && !isRevealed)
                          ? [
                              BoxShadow(
                                color: _revealLetterMode && !isRevealed
                                    ? const Color(
                                        0xFFE8A87C,
                                      ).withValues(alpha: 0.3)
                                    : const Color(
                                        0xFFD4A574,
                                      ).withValues(alpha: 0.2),
                                blurRadius: 8,
                                offset: const Offset(0, 4),
                              ),
                            ]
                          : null,
                    ),
                    child: Center(
                      child: Text(
                        letter,
                        style: GoogleFonts.poppins(
                          fontSize: fontSize,
                          fontWeight: FontWeight.w700,
                          color: isRevealed
                              ? const Color(0xFF388E3C)
                              : const Color(0xFF5D4037),
                        ),
                      ),
                    ),
                  );

                  // Harf seçme modunda tıklanabilir
                  if (_revealLetterMode && !isRevealed) {
                    return GestureDetector(
                      onTap: () => _onWordBoxTap(index),
                      child: AnimatedBuilder(
                        animation: _shakeAnimation!,
                        builder: (context, child) {
                          return Transform.translate(
                            offset: Offset(_shakeAnimation!.value, 0),
                            child: child,
                          );
                        },
                        child: boxWidget,
                      ),
                    );
                  }

                  return boxWidget;
                }),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildJokerButtons() {
    final hasRevealJoker = _jokerService.revealLetterCount > 0;
    final hasSolveJoker = _jokerService.skipCount > 0;
    final hasHintJoker = _jokerService.randomHintCount > 0;
    
    const themeColor = Color(0xFF8D6E63);

    // Yerelleştirilmiş etiketler
    final revealLabel = '${context.l10n.joker_revealLetterFull} (${_jokerService.revealLetterCount})';
    final solveLabel = '${context.l10n.joker_solveFull} (${_jokerService.skipCount})';
    final hintLabel = '${context.l10n.joker_hintFull} (${_jokerService.randomHintCount})';

    return Wrap(
      spacing: 12,
      runSpacing: 12,
      alignment: WrapAlignment.center,
      children: [
        // Harf Al Butonu
        _buildSimplifiedJokerButton(
          label: revealLabel,
          icon: Icons.lightbulb_outline_rounded,
          color: themeColor,
          isActive: hasRevealJoker && !_multiplayerService.solveMode,
          onTap: hasRevealJoker && !_multiplayerService.solveMode ? _onRevealLetterTap : null,
        ),
        
        // Soruyu Çöz Butonu
        _buildSimplifiedJokerButton(
          label: solveLabel,
          icon: Icons.check_circle_outline_rounded,
          color: Colors.green,
          isActive: hasSolveJoker && !_multiplayerService.solveMode,
          onTap: hasSolveJoker && !_multiplayerService.solveMode ? _onSolveTap : null,
        ),

        // Rastgele İpucu Butonu
        _buildSimplifiedJokerButton(
          label: hintLabel,
          icon: Icons.bolt_rounded,
          color: Colors.orange,
          isActive: hasHintJoker && !_multiplayerService.solveMode,
          onTap: hasHintJoker && !_multiplayerService.solveMode ? _onRandomHintTap : null,
        ),
      ],
    );
  }

  Widget _buildSimplifiedJokerButton({
    required String label,
    required IconData icon,
    required Color color,
    required bool isActive,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: isActive ? onTap : null,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isActive ? color : Colors.grey.shade300,
          borderRadius: BorderRadius.circular(12),
          boxShadow: isActive
              ? [
                  BoxShadow(
                    color: color.withValues(alpha: 0.4),
                    blurRadius: 6,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: Colors.white,
              size: 18,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Yeni harf havuzu grid sistemi (GamePage stili)
  Widget _buildLetterGrid() {
    final availableLetters = _multiplayerService.availableLetters;
    const tileColor = Color(0xFF8D6E63);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.9),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        alignment: WrapAlignment.center,
        children: List.generate(availableLetters.length, (index) {
          // GlobalKey ekle
          while (_poolKeys.length <= index) {
            _poolKeys.add(GlobalKey());
          }
          final letter = availableLetters[index];
          
          return GestureDetector(
            key: _poolKeys[index],
            onTap: () => _onPoolLetterTap(index),
            child: Container(
              width: 44,
              height: 48,
              decoration: BoxDecoration(
                color: tileColor,
                borderRadius: BorderRadius.circular(8),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.2),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Center(
                child: Text(
                  letter,
                  style: GoogleFonts.poppins(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  /// Harf havuzundan harf seçildiğinde
  void _onPoolLetterTap(int index) {
    if (_multiplayerService.solveMode) return;
    if (_revealLetterMode) return;
    
    _multiplayerService.selectLetterFromPool(index);
  }

  /// Basit Pusula değişimi widget'ı (sadece gösterim için)
  Widget _buildSimplePusulaChangeWidget(
    int pusulaChange,
    bool isWinner,
    bool isDraw,
  ) {
    final isPositive = pusulaChange > 0;
    final isNegative = pusulaChange < 0;
    final changeText = isPositive ? '+$pusulaChange' : '$pusulaChange';

    // Renk belirleme: Pozitif=Yeşil, Negatif=Kırmızı, Sıfır=Gri
    Color bgColor;
    Color borderColor;
    Color iconColor;
    Color textColor;

    if (isPositive) {
      bgColor = const Color(0xFF81C784).withValues(alpha: 0.15);
      borderColor = const Color(0xFF81C784).withValues(alpha: 0.3);
      iconColor = const Color(0xFF81C784);
      textColor = const Color(0xFF388E3C);
    } else if (isNegative) {
      bgColor = const Color(0xFFE57373).withValues(alpha: 0.15);
      borderColor = const Color(0xFFE57373).withValues(alpha: 0.3);
      iconColor = const Color(0xFFE57373);
      textColor = const Color(0xFFD32F2F);
    } else {
      bgColor = const Color(0xFF8D6E63).withValues(alpha: 0.15);
      borderColor = const Color(0xFF8D6E63).withValues(alpha: 0.3);
      iconColor = const Color(0xFF8D6E63);
      textColor = const Color(0xFF5D4037);
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.explore_rounded, color: iconColor, size: 24),
          const SizedBox(width: 8),
          Text(
            changeText,
            style: GoogleFonts.poppins(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: textColor,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            context.l10n.label_pusula,
            style: GoogleFonts.poppins(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: const Color(0xFF5D4037),
            ),
          ),
        ],
      ),
    );
  }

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
}
