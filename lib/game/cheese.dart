import 'dart:math';
import 'dart:ui';
import 'package:flutter/material.dart';

/// Classe dos Queijos 🧀 - Coletáveis
class Cheese {
  double x;
  double y;
  double size;
  double speed;
  bool collected = false;

  double floatOffset = 0;
  double sparklePhase = 0;
  double glowAlpha = 0;

  Cheese({
    required this.x,
    required this.y,
    required this.speed,
    required double screenHeight,
  }) : size = screenHeight * 0.05 {
    sparklePhase = Random().nextDouble() * pi * 2;
  }

  Rect get hitbox => Rect.fromLTWH(
        x - size * 0.1,
        y + floatOffset - size * 0.1,
        size * 1.2,
        size * 1.2,
      );

  void update() {
    x -= speed;
    floatOffset = sin(sparklePhase) * size * 0.15;
    sparklePhase += 0.08;
    glowAlpha = 30 + sin(sparklePhase * 2) * 25;
  }

  void paint(Canvas canvas, Size size) {
    if (collected) return;

    final currentY = y + floatOffset;
    final cx = x + this.size / 2;
    final cy = currentY + this.size / 2;

    // Brilho
    canvas.drawCircle(
      Offset(cx, cy),
      this.size * 0.9,
      Paint()..color = Color.fromARGB(glowAlpha.toInt(), 255, 255, 100),
    );

    // Formato de fatia de queijo
    final cheesePath = Path()
      ..moveTo(x, currentY + this.size)
      ..lineTo(x + this.size, currentY + this.size)
      ..lineTo(x + this.size * 0.9, currentY)
      ..lineTo(x + this.size * 0.1, currentY + this.size * 0.2)
      ..close();

    // Sombra
    final shadowPath = Path()
      ..moveTo(x, currentY + this.size)
      ..lineTo(x + this.size * 0.1, currentY + this.size * 0.2)
      ..lineTo(x + this.size * 0.1, currentY + this.size * 0.25)
      ..lineTo(x + this.size * 0.05, currentY + this.size)
      ..close();

    canvas.drawPath(
      shadowPath,
      Paint()..color = const Color.fromARGB(255, 200, 160, 0),
    );

    // Corpo
    canvas.drawPath(
      cheesePath,
      Paint()..color = const Color.fromARGB(255, 255, 215, 0),
    );

    // Buracos
    final holePaint = Paint()..color = const Color.fromARGB(255, 230, 180, 0);
    canvas.drawCircle(
      Offset(x + this.size * 0.4, currentY + this.size * 0.5),
      this.size * 0.1,
      holePaint,
    );
    canvas.drawCircle(
      Offset(x + this.size * 0.7, currentY + this.size * 0.7),
      this.size * 0.07,
      holePaint,
    );
    canvas.drawCircle(
      Offset(x + this.size * 0.3, currentY + this.size * 0.8),
      this.size * 0.06,
      holePaint,
    );

    // Borda
    canvas.drawPath(
      cheesePath,
      Paint()
        ..color = const Color.fromARGB(255, 200, 160, 0)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    // Sparkle
    final sparkleSize = this.size * 0.08 + sin(sparklePhase * 3) * this.size * 0.04;
    if (sparkleSize > 0) {
      final sx = x + this.size * 0.75;
      final sy = currentY + this.size * 0.2;
      final sparklePaint = Paint()
        ..color = Color.fromARGB(
          (200 + sin(sparklePhase * 3) * 55).toInt(),
          255,
          255,
          255,
        );

      canvas.drawRect(
        Rect.fromLTWH(sx - sparkleSize, sy - 1, sparkleSize * 2, 2),
        sparklePaint,
      );
      canvas.drawRect(
        Rect.fromLTWH(sx - 1, sy - sparkleSize, 2, sparkleSize * 2),
        sparklePaint,
      );
    }
  }

  bool isOffScreen() => x + size < -50;
}