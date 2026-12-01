import 'dart:math';

import 'package:flutter/material.dart';

import '../game/constants.dart';
import '../game/palette.dart';

/// Bottles are drawn in a fixed 'design' size and scaled to fit the screen.
const double kBottleW = 54;
const double _kSegH = 30.75;

/// Design-space height of a bottle that holds [capacity] layers.
double bottleHeightFor(int capacity) => 27 + capacity * _kSegH;

Color _shade(Color c, double amount) {
  final hsl = HSLColor.fromColor(c);
  return hsl.withLightness((hsl.lightness + amount).clamp(0.0, 1.0)).toColor();
}

/// Glass outline color: white on the dark theme, deep purple on the light one.
Color glassColorFor(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? Colors.white
    : const Color(0xFF4527A0);

/// Bottle looks that can be bought in the shop.
enum BottleStyle { classic, neon, gold }

BottleStyle bottleStyleFromId(String id) => switch (id) {
  'bt_neon' => BottleStyle.neon,
  'bt_gold' => BottleStyle.gold,
  _ => BottleStyle.classic,
};

/// Outline color for a style, readable on both the dark and the light theme.
Color bottleOutlineFor(BuildContext context, BottleStyle style) {
  final dark = Theme.of(context).brightness == Brightness.dark;
  return switch (style) {
    BottleStyle.classic => glassColorFor(context),
    BottleStyle.neon =>
      dark ? const Color(0xFF00E5FF) : const Color(0xFF0277BD),
    BottleStyle.gold =>
      dark ? const Color(0xFFFFC107) : const Color(0xFFB8860B),
  };
}

/// A distinct, simple shape for each color id (used by color-blind mode).
Path _symbolPath(int id, double r) {
  switch (id % kMaxColors) {
    case 0: // circle
      return Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: r));
    case 1: // square
      return Path()..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: r * 1.7, height: r * 1.7),
          Radius.circular(r * 0.2),
        ),
      );
    case 2: // triangle
      return Path()
        ..moveTo(0, -r)
        ..lineTo(r * 0.95, r * 0.75)
        ..lineTo(-r * 0.95, r * 0.75)
        ..close();
    case 3: // diamond
      return Path()
        ..moveTo(0, -r)
        ..lineTo(r * 0.85, 0)
        ..lineTo(0, r)
        ..lineTo(-r * 0.85, 0)
        ..close();
    case 4: // star
      final star = Path();
      for (var i = 0; i < 10; i++) {
        final rad = i.isEven ? r : r * 0.45;
        final a = -pi / 2 + i * pi / 5;
        final pt = Offset(cos(a) * rad, sin(a) * rad);
        i == 0 ? star.moveTo(pt.dx, pt.dy) : star.lineTo(pt.dx, pt.dy);
      }
      return star..close();
    case 5: // plus
    case 6: // cross (the plus, turned 45 degrees when drawn)
      final t = r * 0.5;
      return Path()
        ..moveTo(-t, -r)
        ..lineTo(t, -r)
        ..lineTo(t, -t)
        ..lineTo(r, -t)
        ..lineTo(r, t)
        ..lineTo(t, t)
        ..lineTo(t, r)
        ..lineTo(-t, r)
        ..lineTo(-t, t)
        ..lineTo(-r, t)
        ..lineTo(-r, -t)
        ..lineTo(-t, -t)
        ..close();
    case 7: // hexagon
      final hex = Path();
      for (var i = 0; i < 6; i++) {
        final a = -pi / 2 + i * pi / 3;
        final pt = Offset(cos(a) * r, sin(a) * r);
        i == 0 ? hex.moveTo(pt.dx, pt.dy) : hex.lineTo(pt.dx, pt.dy);
      }
      return hex..close();
    case 8: // ring
      return Path.combine(
        PathOperation.difference,
        Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: r)),
        Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: r * 0.5)),
      );
    case 9: // heart
      return Path()
        ..moveTo(0, r * 0.85)
        ..cubicTo(-r * 1.2, r * 0.1, -r * 0.9, -r * 0.9, 0, -r * 0.35)
        ..cubicTo(r * 0.9, -r * 0.9, r * 1.2, r * 0.1, 0, r * 0.85)
        ..close();
    default: // crescent
      return Path.combine(
        PathOperation.difference,
        Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: r)),
        Path()..addOval(
          Rect.fromCircle(center: Offset(r * 0.5, -r * 0.1), radius: r * 0.8),
        ),
      );
  }
}

void _drawSymbol(Canvas canvas, int id, Offset center, double r) {
  canvas.save();
  canvas.translate(center.dx, center.dy);
  if (id % kMaxColors == 6) canvas.rotate(pi / 4);
  final path = _symbolPath(id, r);
  canvas.drawPath(path, Paint()..color = Colors.white.withValues(alpha: 0.95));
  canvas.drawPath(
    path,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3
      ..color = Colors.black.withValues(alpha: 0.55),
  );
  canvas.restore();
}

class BottlePainter extends CustomPainter {
  final List<int> layers;
  final bool done;

  /// 0 = no cap, 1 = cap fully seated (it drops in from above).
  final double capT;

  /// Color of the glass outline / tint (see [glassColorFor]).
  final Color glass;

  /// Layers the bottle can hold on this level.
  final int capacity;

  /// Shop look (neon, gold rim ...). [glass] should come from [bottleOutlineFor].
  final BottleStyle style;

  /// Draw a symbol on every layer (color-blind mode).
  final bool symbols;

  BottlePainter(
    this.layers,
    this.done, {
    this.capacity = kDefaultCapacity,
    this.capT = 0,
    this.glass = Colors.white,
    this.style = BottleStyle.classic,
    this.symbols = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / kBottleW);
    const w = kBottleW;
    final bh = bottleHeightFor(capacity) - 8; // room for the floor shadow

    // floor shadow
    canvas.drawOval(
      Rect.fromLTWH(w * 0.08, bh - 2, w * 0.84, 10),
      Paint()..color = Colors.black.withValues(alpha: 0.28),
    );

    final shape = RRect.fromRectAndCorners(
      Rect.fromLTWH(0, 0, w, bh),
      topLeft: const Radius.circular(8),
      topRight: const Radius.circular(8),
      bottomLeft: Radius.circular(w * 0.45),
      bottomRight: Radius.circular(w * 0.45),
    );
    final inner = shape.deflate(3);

    // liquid layers (clipped to the glass)
    canvas.save();
    canvas.clipRRect(inner);
    canvas.drawRect(
      inner.outerRect,
      Paint()..color = glass.withValues(alpha: 0.07),
    );

    const topPad = 16.0;
    final bottom = bh - 3;
    final segH = (bottom - topPad) / capacity;
    for (var i = 0; i < layers.length; i++) {
      final c = palette[layers[i]];
      final rect = Rect.fromLTWH(0, bottom - segH * (i + 1), w, segH + 0.6);
      canvas.drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(
            colors: [_shade(c, 0.16), c, _shade(c, -0.12)],
            stops: const [0.0, 0.45, 1.0],
          ).createShader(rect),
      );
      if (symbols) {
        _drawSymbol(
          canvas,
          layers[i],
          Offset(w / 2, rect.top + segH / 2),
          min(segH * 0.3, 9.0),
        );
      }
      if (i > 0) {
        canvas.drawLine(
          Offset(0, rect.bottom),
          Offset(w, rect.bottom),
          Paint()
            ..color = Colors.black.withValues(alpha: 0.12)
            ..strokeWidth = 1,
        );
      }
    }
    canvas.restore();

    // cap drops onto the bottle once the celebration is over
    if (capT > 0 && layers.isNotEmpty) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(w * 0.16, -7 - (1 - capT) * 26, w * 0.68, 10),
          const Radius.circular(4),
        ),
        Paint()
          ..color =
              (style == BottleStyle.gold
                      ? glass
                      : _shade(palette[layers.first], -0.05))
                  .withValues(alpha: capT.clamp(0.0, 1.0)),
      );
    }

    // glass outline + highlights
    if (style == BottleStyle.neon) {
      // soft glow under a crisp bright line
      canvas.drawRRect(
        shape.deflate(1),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4)
          ..color = glass.withValues(alpha: done ? 0.85 : 0.55),
      );
    }
    canvas.drawRRect(
      shape.deflate(1),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = style == BottleStyle.gold ? 3.2 : 2.2
        ..color = style == BottleStyle.classic
            ? glass.withValues(alpha: done ? 0.95 : 0.55)
            : glass.withValues(alpha: 1.0),
    );
    if (style == BottleStyle.gold) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-1, -1, w + 2, 6),
          const Radius.circular(3),
        ),
        Paint()..color = glass,
      );
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.17, bh * 0.14, w * 0.09, bh * 0.58),
        const Radius.circular(5),
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.24),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant BottlePainter old) => true;
}
