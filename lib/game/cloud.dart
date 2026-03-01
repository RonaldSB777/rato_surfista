import 'dart:math';
import 'dart:ui';
import 'package:flutter/material.dart';

/// Nuvens decorativas ☁️
class Cloud {
  double x;
  double y;
  double speed;
  int alpha;
  List<double> circleSizes = [];
  List<double> circleOffsets = [];

  Cloud({
    required this.x,
    required this.y,
    required this.speed,
    required double screenHeight,
  }) : alpha = 150 + Random().nextInt(80) {
    final numCircles = 3 + Random().nextInt(3);
    final baseSize = screenHeight * 0.03 + Random().nextDouble() * screenHeight * 0.04;

    for (int i = 0; i < numCircles; i++) {
      circleSizes.add(baseSize * (0.6 + Random().nextDouble() * 0.6));
      circleOffsets.add(i * baseSize * 0.7);
    }
  }

  void update() {
    x -= speed;
  }

  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Color.fromARGB(alpha, 255, 255, 255);

    for (int i = 0; i < circleSizes.length; i++) {
      final yOff = i % 2 == 0 ? 0.0 : -circleSizes[i] * 0.3;
      canvas.drawCircle(
        Offset(x + circleOffsets[i], y + yOff),
        circleSizes[i],
        paint,
      );
    }
  }

  double get totalWidth {
    if (circleOffsets.isEmpty) return 0;
    return circleOffsets.last + circleSizes.last * 2;
  }

  bool isOffScreen() => x + totalWidth < -100;
}