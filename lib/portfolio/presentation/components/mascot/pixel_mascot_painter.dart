import 'package:flutter/material.dart';
import 'package:ismailmagdy/portfolio/presentation/components/mascot/interactive_pixel_mascot.dart';

class PixelMascotPainter extends CustomPainter {
  PixelMascotPainter({
    required this.mood,
    required this.isBlinking,
    required this.primaryColor,
    required this.accentColor,
    required this.pulsePhase,
  });

  final MascotMood mood;
  final bool isBlinking;
  final Color primaryColor;
  final Color accentColor;
  final double pulsePhase;

  static const int _gridSize = 16;

  static const List<String> _baseGrid = [
    '..OO........OO..',
    '.OAAO......OAAO.',
    '.OABBOOOOOOBBAO.',
    'OABHHHHHHHHHHBAO',
    'OBHBBBBBBBBBBBBO',
    'OBBBBBBBBBBBBBBO',
    'OBBBBBBBBBBBBBBO',
    'OBBBBBBBBBBBBBBO',
    'OBBBBBBBBBBBBBBO',
    'OBBBBBBBBBBBBBBO',
    'ODBDDDDDDDDDDBDO',
    '.OODBBBBBBBBDDO.',
    '.OBBHHHHHHHHBBO.',
    '.ODBBBBBBBBBDBO.',
    '..OODDO..ODDOO..',
    '..OOOO....OOOO..',
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final px = size.width / _gridSize;
    final paint = Paint()..isAntiAlias = false;

    const darkOutline = Color(0xFF0F172A);
    final baseColor = primaryColor;
    final shadowColor = Color.lerp(primaryColor, Colors.black, 0.32)!;
    final highlightColor = Color.lerp(primaryColor, Colors.white, 0.35)!;
    const white = Color(0xFFF8FAFC);
    const blush = Color(0xFFFB7185);
    const angryRed = Color(0xFFEF4444);

    void drawPixel(int x, int y, Color color) {
      if (x < 0 || x >= _gridSize || y < 0 || y >= _gridSize) return;
      paint.color = color;
      canvas.drawRect(
        Rect.fromLTWH(x * px, y * px, px + 0.35, px + 0.35),
        paint,
      );
    }

    for (var y = 0; y < _gridSize; y++) {
      final row = _baseGrid[y];
      for (var x = 0; x < _gridSize; x++) {
        switch (row[x]) {
          case 'O':
            drawPixel(x, y, darkOutline);
          case 'B':
            drawPixel(x, y, baseColor);
          case 'D':
            drawPixel(x, y, shadowColor);
          case 'H':
            drawPixel(x, y, highlightColor);
          case 'A':
            drawPixel(x, y, accentColor);
        }
      }
    }

    if (isBlinking) {
      for (final x in [3, 4, 5, 10, 11, 12]) {
        drawPixel(x, 6, darkOutline);
      }
    } else {
      switch (mood) {
        case MascotMood.idle:
          drawPixel(4, 5, white);
          drawPixel(5, 5, darkOutline);
          drawPixel(4, 6, darkOutline);
          drawPixel(5, 6, darkOutline);

          drawPixel(10, 5, white);
          drawPixel(11, 5, darkOutline);
          drawPixel(10, 6, darkOutline);
          drawPixel(11, 6, darkOutline);

        case MascotMood.mischievous:
          drawPixel(3, 4, darkOutline);
          drawPixel(4, 4, darkOutline);
          drawPixel(11, 3, darkOutline);
          drawPixel(12, 3, darkOutline);

          drawPixel(4, 5, white);
          drawPixel(5, 5, darkOutline);
          drawPixel(4, 6, white);
          drawPixel(5, 6, darkOutline);

          drawPixel(10, 5, white);
          drawPixel(11, 5, darkOutline);
          drawPixel(10, 6, white);
          drawPixel(11, 6, darkOutline);

        case MascotMood.excited:
          drawPixel(3, 6, darkOutline);
          drawPixel(4, 5, darkOutline);
          drawPixel(5, 6, darkOutline);

          drawPixel(10, 6, darkOutline);
          drawPixel(11, 5, darkOutline);
          drawPixel(12, 6, darkOutline);

          if (pulsePhase > 0.3) {
            drawPixel(0, 3, accentColor);
            drawPixel(15, 3, accentColor);
          }

        case MascotMood.angry:
          drawPixel(3, 4, darkOutline);
          drawPixel(4, 5, darkOutline);
          drawPixel(12, 4, darkOutline);
          drawPixel(11, 5, darkOutline);

          drawPixel(4, 6, angryRed);
          drawPixel(5, 6, darkOutline);
          drawPixel(10, 6, darkOutline);
          drawPixel(11, 6, angryRed);

          drawPixel(13, 2, angryRed);
          drawPixel(14, 1, angryRed);

        case MascotMood.shy:
          drawPixel(4, 6, darkOutline);
          drawPixel(5, 6, darkOutline);
          drawPixel(10, 6, darkOutline);
          drawPixel(11, 6, darkOutline);

          drawPixel(2, 7, blush);
          drawPixel(3, 7, blush);
          drawPixel(12, 7, blush);
          drawPixel(13, 7, blush);

        case MascotMood.dizzy:
          drawPixel(3, 5, darkOutline);
          drawPixel(5, 5, darkOutline);
          drawPixel(4, 6, darkOutline);
          drawPixel(3, 7, darkOutline);
          drawPixel(5, 7, darkOutline);

          drawPixel(10, 5, darkOutline);
          drawPixel(12, 5, darkOutline);
          drawPixel(11, 6, darkOutline);
          drawPixel(10, 7, darkOutline);
          drawPixel(12, 7, darkOutline);
      }
    }

    switch (mood) {
      case MascotMood.idle:
        drawPixel(6, 8, darkOutline);
        drawPixel(7, 9, darkOutline);
        drawPixel(8, 9, darkOutline);
        drawPixel(9, 8, darkOutline);

      case MascotMood.mischievous:
        drawPixel(6, 9, darkOutline);
        drawPixel(7, 9, darkOutline);
        drawPixel(8, 8, darkOutline);
        drawPixel(9, 8, darkOutline);
        drawPixel(9, 9, white);

      case MascotMood.excited:
        drawPixel(6, 8, darkOutline);
        drawPixel(7, 8, darkOutline);
        drawPixel(8, 8, darkOutline);
        drawPixel(9, 8, darkOutline);
        drawPixel(7, 9, blush);
        drawPixel(8, 9, blush);

      case MascotMood.angry:
        drawPixel(6, 9, darkOutline);
        drawPixel(7, 8, darkOutline);
        drawPixel(8, 8, darkOutline);
        drawPixel(9, 9, darkOutline);

      case MascotMood.shy:
        drawPixel(6, 8, darkOutline);
        drawPixel(7, 9, darkOutline);
        drawPixel(8, 9, darkOutline);
        drawPixel(9, 8, darkOutline);

      case MascotMood.dizzy:
        drawPixel(6, 9, darkOutline);
        drawPixel(7, 8, darkOutline);
        drawPixel(8, 9, darkOutline);
        drawPixel(9, 8, darkOutline);
    }
  }

  @override
  bool shouldRepaint(covariant PixelMascotPainter oldDelegate) {
    return oldDelegate.mood != mood ||
        oldDelegate.isBlinking != isBlinking ||
        oldDelegate.primaryColor != primaryColor ||
        oldDelegate.accentColor != accentColor ||
        (mood == .excited && oldDelegate.pulsePhase != pulsePhase);
  }
}
