import 'dart:math';
import 'dart:ui';
import 'package:flutter/material.dart';

/// Classe das Ondas 🌊 - Obstáculos
class Wave {
  double x;
  double y;
  double width;
  double height;
  double speed;
  bool passed = false;
  int type; // 0=pequena, 1=média, 2=grande, 3=dupla

  double wavePhase = 0;
  double splashOffset = 0;

  Wave({
    required this.x,
    required double groundY,
    required this.speed,
    required this.type,
    required double screenHeight,
  }) : y = 0, // CORREÇÃO: inicializar temporariamente
       width = 0, // CORREÇÃO: inicializar temporariamente
       height = 0 { // CORREÇÃO: inicializar temporariamente
    
    wavePhase = Random().nextDouble() * pi * 2;

    // CORREÇÃO: Definir valores após inicialização
    switch (type) {
      case 0:
        width = screenHeight * 0.06;
        height = screenHeight * 0.08;
        break;
      case 1:
        width = screenHeight * 0.08;
        height = screenHeight * 0.12;
        break;
      case 2:
        width = screenHeight * 0.1;
        height = screenHeight * 0.16;
        break;
      case 3:
        width = screenHeight * 0.15;
        height = screenHeight * 0.1;
        break;
      default:
        width = screenHeight * 0.07;
        height = screenHeight * 0.1;
    }

    y = groundY - height;
  }

  Rect get hitbox {
    final marginX = width * 0.2;
    final marginY = height * 0.15;
    return Rect.fromLTWH(
      x + marginX,
      y + marginY,
      width - marginX * 2,
      height - marginY,
    );
  }

  void update() {
    x -= speed;
    wavePhase += 0.1;
    splashOffset = sin(wavePhase) * 3;
  }

  void paint(Canvas canvas, Size size) {
    final groundBottom = y + height;

    if (type == 3) {
      _drawSingleWave(canvas, x, y, width * 0.5, height, groundBottom);
      _drawSingleWave(
        canvas,
        x + width * 0.55,
        y + height * 0.1,
        width * 0.45,
        height * 0.9,
        groundBottom,
      );
    } else {
      _drawSingleWave(canvas, x, y, width, height, groundBottom);
    }

    // Gotas de espuma
    final foamPaint = Paint()..color = const Color.fromARGB(255, 220, 240, 255);
    for (int i = 0; i < 3; i++) {
      final dropX = x + width * 0.3 + sin(wavePhase + i * 1.5) * width * 0.3;
      final dropY = y - height * 0.1 + cos(wavePhase + i) * height * 0.15;
      final dropSize = 2 + sin(wavePhase + i * 0.7) * 1.5;

      if (dropSize > 0) {
        canvas.drawCircle(Offset(dropX, dropY), dropSize, foamPaint);
      }
    }
  }

  void _drawSingleWave(
    Canvas canvas,
    double wx,
    double wy,
    double ww,
    double wh,
    double bottom,
  ) {
    final wavePath = Path()
      ..moveTo(wx, bottom)
      ..lineTo(wx, wy + wh * 0.5)
      ..cubicTo(
        wx + ww * 0.1,
        wy + wh * 0.1,
        wx + ww * 0.3,
        wy - wh * 0.05 + splashOffset,
        wx + ww * 0.5,
        wy,
      )
      ..cubicTo(
        wx + ww * 0.7,
        wy + wh * 0.05,
        wx + ww * 0.85,
        wy + wh * 0.15,
        wx + ww,
        wy + wh * 0.4,
      )
      ..lineTo(wx + ww, bottom)
      ..close();

    final wavePaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          const Color.fromARGB(255, 70, 160, 255),
          const Color.fromARGB(255, 20, 80, 180),
        ],
      ).createShader(Rect.fromLTWH(wx, wy, ww, wh));

    canvas.drawPath(wavePath, wavePaint);

    // Espuma no topo
    final foamPath = Path()
      ..moveTo(wx + ww * 0.2, wy + wh * 0.15)
      ..cubicTo(
        wx + ww * 0.3,
        wy - wh * 0.02 + splashOffset,
        wx + ww * 0.45,
        wy - wh * 0.03,
        wx + ww * 0.55,
        wy + wh * 0.05,
      )
      ..cubicTo(
        wx + ww * 0.65,
        wy + wh * 0.1,
        wx + ww * 0.5,
        wy + wh * 0.2,
        wx + ww * 0.2,
        wy + wh * 0.15,
      )
      ..close();

    canvas.drawPath(
      foamPath,
      Paint()..color = const Color.fromARGB(255, 220, 240, 255),
    );
  }

  bool isOffScreen() => x + width < -50;
}