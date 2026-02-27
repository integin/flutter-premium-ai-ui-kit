import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:math' as math;

/// Oyun Zamanlayıcı Widget'ı
///
/// Dairesel geri sayım göstergesi.
/// Renk değişimi: Yeşil (60-30) → Sarı (30-10) → Kırmızı (10-0)
class GameTimerWidget extends StatefulWidget {
  final int remainingSeconds;
  final int totalSeconds;
  final double size;
  final bool showPulse;

  const GameTimerWidget({
    super.key,
    required this.remainingSeconds,
    this.totalSeconds = 60,
    this.size = 48,
    this.showPulse = true,
  });

  @override
  State<GameTimerWidget> createState() => _GameTimerWidgetState();
}

class _GameTimerWidgetState extends State<GameTimerWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.15).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void didUpdateWidget(GameTimerWidget oldWidget) {
    super.didUpdateWidget(oldWidget);

    // Son 10 saniyede pulse animasyonu
    if (widget.showPulse &&
        widget.remainingSeconds <= 10 &&
        widget.remainingSeconds > 0) {
      if (!_pulseController.isAnimating) {
        _pulseController.repeat(reverse: true);
      }
    } else {
      _pulseController.stop();
      _pulseController.reset();
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  Color _getTimerColor() {
    if (widget.remainingSeconds > 30) {
      return const Color(0xFF81C784); // Yeşil
    } else if (widget.remainingSeconds > 10) {
      return const Color(0xFFFFB74D); // Sarı
    } else {
      return const Color(0xFFE57373); // Kırmızı
    }
  }

  Color _getBackgroundColor() {
    if (widget.remainingSeconds > 30) {
      return const Color(0xFF81C784).withValues(alpha: 0.2);
    } else if (widget.remainingSeconds > 10) {
      return const Color(0xFFFFB74D).withValues(alpha: 0.2);
    } else {
      return const Color(0xFFE57373).withValues(alpha: 0.2);
    }
  }

  @override
  Widget build(BuildContext context) {
    final progress = widget.remainingSeconds / widget.totalSeconds;
    final color = _getTimerColor();
    final bgColor = _getBackgroundColor();

    Widget timerWidget = Container(
      width: widget.size,
      height: widget.size,
      decoration: BoxDecoration(
        color: bgColor,
        shape: BoxShape.circle,
        border: Border.all(color: color.withValues(alpha: 0.3), width: 2),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Dairesel progress
          CustomPaint(
            size: Size(widget.size, widget.size),
            painter: _CircularProgressPainter(
              progress: progress,
              color: color,
              strokeWidth: 4,
            ),
          ),
          // Süre metni
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.timer_rounded, color: color, size: widget.size * 0.3),
              Text(
                '${widget.remainingSeconds}',
                style: GoogleFonts.poppins(
                  fontSize: widget.size * 0.28,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ],
          ),
        ],
      ),
    );

    // Pulse animasyonu (son 10 saniye)
    if (widget.showPulse &&
        widget.remainingSeconds <= 10 &&
        widget.remainingSeconds > 0) {
      return AnimatedBuilder(
        animation: _pulseAnimation,
        builder: (context, child) {
          return Transform.scale(scale: _pulseAnimation.value, child: child);
        },
        child: timerWidget,
      );
    }

    return timerWidget;
  }
}

/// Dairesel progress painter
class _CircularProgressPainter extends CustomPainter {
  final double progress;
  final Color color;
  final double strokeWidth;

  _CircularProgressPainter({
    required this.progress,
    required this.color,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;

    // Arka plan çemberi
    final bgPaint = Paint()
      ..color = color.withValues(alpha: 0.2)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, bgPaint);

    // Progress çemberi
    final progressPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final sweepAngle = 2 * math.pi * progress;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2, // Başlangıç açısı (üstten)
      sweepAngle,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(_CircularProgressPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.color != color;
  }
}

/// Kompakt timer widget (üst bar için)
class CompactTimerWidget extends StatelessWidget {
  final int remainingSeconds;
  final int totalSeconds;

  const CompactTimerWidget({
    super.key,
    required this.remainingSeconds,
    this.totalSeconds = 60,
  });

  Color _getTimerColor() {
    if (remainingSeconds > 30) {
      return const Color(0xFF81C784);
    } else if (remainingSeconds > 10) {
      return const Color(0xFFFFB74D);
    } else {
      return const Color(0xFFE57373);
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _getTimerColor();
    final isLowTime = remainingSeconds <= 10;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.timer_rounded, color: color, size: 18),
          const SizedBox(width: 6),
          Text(
            '$remainingSeconds',
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
          if (isLowTime) ...[
            const SizedBox(width: 4),
            Icon(Icons.warning_rounded, color: color, size: 14),
          ],
        ],
      ),
    );
  }
}
