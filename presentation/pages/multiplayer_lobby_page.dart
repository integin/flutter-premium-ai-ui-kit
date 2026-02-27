import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:ui';
import '../../../../core/services/multiplayer_service.dart';
import '../../../../core/services/profile_service.dart';
import 'multiplayer_game_page.dart';
import '../../../../core/extensions/context_extensions.dart';

/// Multiplayer Lobi Sayfası
///
/// Kullanıcının oda oluşturabileceği veya mevcut odaya katılabileceği sayfa.
class MultiplayerLobbyPage extends StatefulWidget {
  const MultiplayerLobbyPage({super.key});

  @override
  State<MultiplayerLobbyPage> createState() => _MultiplayerLobbyPageState();
}

class _MultiplayerLobbyPageState extends State<MultiplayerLobbyPage> {
  final MultiplayerService _multiplayerService = MultiplayerService();
  final ProfileService _profileService = ProfileService();
  final TextEditingController _roomCodeController = TextEditingController();

  bool _isCreatingRoom = false;
  int _selectedQuestionCount = 5;
  String? _createdRoomCode;

  @override
  void initState() {
    super.initState();
    _multiplayerService.addListener(_onServiceChanged);
  }

  @override
  void dispose() {
    _multiplayerService.removeListener(_onServiceChanged);
    _roomCodeController.dispose();
    super.dispose();
  }

  void _onServiceChanged() {
    if (mounted) {
      setState(() {});

      // Oyun başladıysa oyun sayfasına git
      final room = _multiplayerService.currentRoom;
      if (room != null && room.isPlaying) {
        // push kullan (pushReplacement değil) - böylece geri dönüldüğünde lobi sayfası kalır
        Navigator.of(context)
            .push(
              MaterialPageRoute(
                builder: (context) => const MultiplayerGamePage(),
              ),
            )
            .then((_) {
              // Oyun sayfasından döndüğünde state'i sıfırla
              if (mounted) {
                setState(() {
                  _isCreatingRoom = false;
                  _createdRoomCode = null;
                });
              }
            });
      }
    }
  }

  Future<void> _handleJoinRoom() async {
    final code = _roomCodeController.text.trim().toUpperCase();
    if (code.length != 6) {
      _showError(context.l10n.multiplayer_enterRoleCodeError);
      return;
    }

    final success = await _multiplayerService.joinRoom(code);
    if (success && mounted) {
      // Bekleme ekranına geç
      setState(() {
        _createdRoomCode = code;
        _isCreatingRoom = true;
      });
    } else if (mounted) {
      final error = context.localizeMultiplayerError(_multiplayerService.errorMessage);
      _showError(error.isNotEmpty ? error : context.l10n.multiplayer_joinRoomError);
    }
  }

  Future<void> _handleCreateRoom() async {
    final roomCode = await _multiplayerService.createRoom(
      _selectedQuestionCount,
    );
    if (roomCode != null && mounted) {
      setState(() {
        _createdRoomCode = roomCode;
        _isCreatingRoom = true;
      });
    } else if (mounted) {
      final error = context.localizeMultiplayerError(_multiplayerService.errorMessage);
      _showError(error.isNotEmpty ? error : context.l10n.multiplayer_createRoomError);
    }
  }

  Future<void> _handleStartGame() async {
    final success = await _multiplayerService.startGame();
    if (!success && mounted) {
      final error = context.localizeMultiplayerError(_multiplayerService.errorMessage);
      _showError(error.isNotEmpty ? error : context.l10n.multiplayer_startGameError);
    }
  }

  Future<void> _handleLeaveRoom() async {
    await _multiplayerService.leaveRoom();
    if (mounted) {
      setState(() {
        _isCreatingRoom = false;
        _createdRoomCode = null;
      });
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: GoogleFonts.poppins()),
        backgroundColor: const Color(0xFFE57373),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(20),
      ),
    );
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
            child: _isCreatingRoom
                ? _buildWaitingScreen()
                : _buildLobbyScreen(),
          ),
        ],
      ),
    );
  }

  Widget _buildLobbyScreen() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          // Üst Bar
          _buildTopBar(),

          const SizedBox(height: 40),

          // İkon
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              color: const Color(0xFFD4A574).withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.people_rounded,
              size: 48,
              color: Color(0xFFD4A574),
            ),
          ),

          const SizedBox(height: 24),

          // Başlık
          Text(
            context.l10n.multiplayer_playWithFriend,
            style: GoogleFonts.poppins(
              fontSize: 28,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF5D4037),
            ),
          ),

          const SizedBox(height: 8),

          Text(
            context.l10n.multiplayer_playWithFriendSubtitle,
            style: GoogleFonts.poppins(
              fontSize: 14,
              color: const Color(0xFF8D6E63),
            ),
          ),

          const SizedBox(height: 40),

          // Oda Kodunu Gir
          _buildJoinRoomSection(),

          const SizedBox(height: 24),

          // Ayırıcı
          Row(
            children: [
              Expanded(
                child: Container(
                  height: 1,
                  color: const Color(0xFFD4A574).withValues(alpha: 0.3),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  context.l10n.common_or,
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    color: const Color(0xFF8D6E63),
                  ),
                ),
              ),
              Expanded(
                child: Container(
                  height: 1,
                  color: const Color(0xFFD4A574).withValues(alpha: 0.3),
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // Oda Oluştur
          _buildCreateRoomSection(),
        ],
      ),
    );
  }

  Widget _buildWaitingScreen() {
    final room = _multiplayerService.currentRoom;
    final isHost = _multiplayerService.isHost;
    final hasOpponent = room?.guestId != null;

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          // Üst Bar
          Row(
            children: [
              _buildGlassButton(
                onTap: _handleLeaveRoom,
                child: const Icon(
                  Icons.arrow_back_rounded,
                  color: Color(0xFF5D4037),
                  size: 24,
                ),
              ),
            ],
          ),

          const Spacer(),

          // Oda Kodu
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.9),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: const Color(0xFFD4A574).withValues(alpha: 0.3),
              ),
            ),
            child: Column(
              children: [
                Text(
                  context.l10n.multiplayer_roomCode,
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    color: const Color(0xFF8D6E63),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _createdRoomCode ?? room?.roomCode ?? '------',
                      style: GoogleFonts.poppins(
                        fontSize: 36,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 8,
                        color: const Color(0xFF5D4037),
                      ),
                    ),
                    const SizedBox(width: 12),
                    IconButton(
                      onPressed: () {
                        Clipboard.setData(
                          ClipboardData(
                            text: _createdRoomCode ?? room?.roomCode ?? '',
                          ),
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              context.l10n.multiplayer_codeCopied,
                              style: GoogleFonts.poppins(),
                            ),
                            backgroundColor: const Color(0xFF81C784),
                            behavior: SnackBarBehavior.floating,
                            duration: const Duration(seconds: 1),
                          ),
                        );
                      },
                      icon: const Icon(
                        Icons.copy_rounded,
                        color: Color(0xFFD4A574),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '${context.l10n.multiplayer_questionCount}: ${room?.questionCount ?? _selectedQuestionCount}',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    color: const Color(0xFF8D6E63),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 32),

          // Oyuncular
          Container(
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
                // Host
                _buildPlayerRow(
                  name:
                      room?.hostDisplayName ??
                      _profileService.currentProfile?.displayName ??
                      context.l10n.common_me,
                  avatarId:
                      room?.hostAvatarId ??
                      _profileService.currentProfile?.avatarId ??
                      1,
                  isHost: true,
                  isReady: true,
                ),

                const SizedBox(height: 16),

                // Ayırıcı
                Container(
                  height: 1,
                  color: const Color(0xFFD4A574).withValues(alpha: 0.2),
                ),

                const SizedBox(height: 16),

                // Guest
                if (hasOpponent)
                  _buildPlayerRow(
                    name:
                        room?.guestDisplayName ??
                        context.l10n.multiplayer_opponent,
                    avatarId: room?.guestAvatarId ?? 1,
                    isHost: false,
                    isReady: true,
                  )
                else
                  _buildWaitingForOpponent(),
              ],
            ),
          ),

          const Spacer(),

          // Başlat Butonu (sadece host ve rakip varsa)
          if (isHost)
            GestureDetector(
              onTap: hasOpponent ? _handleStartGame : null,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  gradient: hasOpponent
                      ? const LinearGradient(
                          colors: [Color(0xFFD4A574), Color(0xFFE8A87C)],
                        )
                      : null,
                  color: hasOpponent
                      ? null
                      : const Color(0xFFD4A574).withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: hasOpponent
                      ? [
                          BoxShadow(
                            color: const Color(
                              0xFFD4A574,
                            ).withValues(alpha: 0.3),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ]
                      : null,
                ),
                child: Center(
                  child: Text(
                    hasOpponent
                        ? context.l10n.multiplayer_startGame
                        : context.l10n.multiplayer_waitingForOpponent,
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: hasOpponent
                          ? Colors.white
                          : const Color(0xFF8D6E63),
                    ),
                  ),
                ),
              ),
            )
          else
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 16),
              decoration: BoxDecoration(
                color: const Color(0xFFD4A574).withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Center(
                child: Text(
                  context.l10n.multiplayer_waitingForHost,
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF8D6E63),
                  ),
                ),
              ),
            ),

          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildTopBar() {
    return Row(
      children: [
        _buildGlassButton(
          onTap: () => Navigator.of(context).pop(),
          child: const Icon(
            Icons.arrow_back_rounded,
            color: Color(0xFF5D4037),
            size: 24,
          ),
        ),
      ],
    );
  }

  Widget _buildJoinRoomSection() {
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n.multiplayer_enterRoomCodeTitle,
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF5D4037),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: const Color(0xFFD4A574).withValues(alpha: 0.3),
                    ),
                  ),
                  child: TextField(
                    controller: _roomCodeController,
                    textCapitalization: TextCapitalization.characters,
                    maxLength: 6,
                    style: GoogleFonts.poppins(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 4,
                      color: const Color(0xFF5D4037),
                    ),
                    textAlign: TextAlign.center,
                    decoration: InputDecoration(
                      hintText: '------',
                      hintStyle: GoogleFonts.poppins(
                        fontSize: 20,
                        fontWeight: FontWeight.w400,
                        letterSpacing: 4,
                        color: const Color(0xFF8D6E63).withValues(alpha: 0.5),
                      ),
                      border: InputBorder.none,
                      counterText: '',
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              GestureDetector(
                onTap: _multiplayerService.isLoading ? null : _handleJoinRoom,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFD4A574), Color(0xFFE8A87C)],
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: _multiplayerService.isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : Text(
                          context.l10n.common_join,
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCreateRoomSection() {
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n.multiplayer_createRoomTitle,
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF5D4037),
            ),
          ),
          const SizedBox(height: 16),

          // Soru Sayısı Seçimi
          Text(
            context.l10n.multiplayer_questionCount,
            style: GoogleFonts.poppins(
              fontSize: 14,
              color: const Color(0xFF8D6E63),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [3, 5, 7, 10, 15].map((count) {
              final isSelected = _selectedQuestionCount == count;
              return GestureDetector(
                onTap: () {
                  setState(() {
                    _selectedQuestionCount = count;
                  });
                },
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: isSelected ? const Color(0xFFD4A574) : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected
                          ? const Color(0xFFD4A574)
                          : const Color(0xFFD4A574).withValues(alpha: 0.3),
                    ),
                  ),
                  child: Center(
                    child: Text(
                      '$count',
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: isSelected
                            ? Colors.white
                            : const Color(0xFF5D4037),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),

          const SizedBox(height: 20),

          // Oluştur Butonu
          GestureDetector(
            onTap: _multiplayerService.isLoading ? null : _handleCreateRoom,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFD4A574), Color(0xFFE8A87C)],
                ),
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFD4A574).withValues(alpha: 0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Center(
                child: _multiplayerService.isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : Text(
                        context.l10n.multiplayer_createRoom,
                        style: GoogleFonts.poppins(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlayerRow({
    required String name,
    required int avatarId,
    required bool isHost,
    required bool isReady,
  }) {
    return Row(
      children: [
        // Avatar
        Stack(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: const Color(0xFFD4A574).withValues(alpha: 0.3),
                  width: 2,
                ),
              ),
              child: ClipOval(
                child: Image.asset(
                  'assets/avatars/$avatarId.png',
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      color: const Color(0xFFD4A574).withValues(alpha: 0.15),
                      child: Icon(
                        isHost ? Icons.star_rounded : Icons.person_rounded,
                        color: const Color(0xFFD4A574),
                        size: 24,
                      ),
                    );
                  },
                ),
              ),
            ),
            // Host rozeti
            if (isHost)
              Positioned(
                right: 0,
                bottom: 0,
                child: Container(
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFD700),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  child: const Icon(
                    Icons.star_rounded,
                    color: Colors.white,
                    size: 10,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF5D4037),
                ),
              ),
              Text(
                isHost
                    ? context.l10n.multiplayer_roomOwner
                    : context.l10n.multiplayer_opponent,
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: const Color(0xFF8D6E63),
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: const Color(0xFF81C784).withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            context.l10n.multiplayer_ready,
            style: GoogleFonts.poppins(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: const Color(0xFF81C784),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildWaitingForOpponent() {
    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: const Color(0xFF9E9E9E).withValues(alpha: 0.15),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.hourglass_empty_rounded,
            color: Color(0xFF9E9E9E),
            size: 24,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.l10n.multiplayer_waitingForOpponent,
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF9E9E9E),
                ),
              ),
              Text(
                context.l10n.multiplayer_shareRoomCode,
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: const Color(0xFFBDBDBD),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(
            color: Color(0xFFD4A574),
            strokeWidth: 2,
          ),
        ),
      ],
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
