import 'dart:math';

import 'package:flutter/material.dart';

/// A short celebratory burst (ring, confetti and a bouncing star) played over a
/// bottle the moment it is filled. Size it with a 140x140 box.
class CelebrationPop extends StatelessWidget {
  final Color color;
  const CelebrationPop({super.key, required this.color});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 850),
      builder: (context, t, _) {
        final scale = Curves.elasticOut.transform((t / 0.5).clamp(0.0, 1.0));
        final fade =
            1 - Curves.easeIn.transform(((t - 0.7) / 0.3).clamp(0.0, 1.0));
        return Stack(
          alignment: Alignment.center,
          children: [
            CustomPaint(
              size: const Size(140, 140),
              painter: _BurstPainter(t, color),
            ),
            Opacity(
              opacity: fade,
              child: Transform.translate(
                offset: Offset(0, -6 - 16 * t),
                child: Transform.scale(
                  scale: scale,
                  child: const Icon(
                    Icons.star_rounded,
                    color: Colors.amber,
                    size: 44,
                    shadows: [Shadow(color: Colors.black38, blurRadius: 6)],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _BurstPainter extends CustomPainter {
  final double t;
  final Color color;
  _BurstPainter(this.t, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final out = Curves.easeOutCubic.transform(t);
    final fade = 1 - ((t - 0.55) / 0.45).clamp(0.0, 1.0);

    // expanding ring
    canvas.drawCircle(
      c,
      10 + 52 * out,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4 * (1 - t)
        ..color = Colors.amber.withValues(alpha: (1 - t).clamp(0.0, 1.0)),
    );

    // confetti
    final colors = [color, Colors.white, Colors.amber];
    const n = 12;
    for (var i = 0; i < n; i++) {
      final a = i * 2 * pi / n + 0.25;
      final d = 16 + 50 * out;
      final p = c + Offset(cos(a), sin(a)) * d;
      final paint = Paint()
        ..color = colors[i % 3].withValues(alpha: fade.clamp(0.0, 1.0));
      final r = 5.0 - 3.0 * t;
      if (i.isEven) {
        canvas.drawCircle(p, r, paint);
      } else {
        canvas.save();
        canvas.translate(p.dx, p.dy);
        canvas.rotate(a + t * 4);
        canvas.drawRect(
          Rect.fromCenter(center: Offset.zero, width: r * 2, height: r * 1.2),
          paint,
        );
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(covariant _BurstPainter old) => old.t != t;
}
