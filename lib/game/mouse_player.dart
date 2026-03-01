import 'dart:math';
import 'dart:ui';
import 'package:flutter/material.dart';

/// Classe do personagem principal - O Ratinho 🐭
class MousePlayer {
  // Posição e dimensões
  double x;
  double y;
  double width;
  double height;

  // Física
  double velocityY = 0;
  final double gravity;
  final double jumpForce;
  final double doubleJumpForce;
  double groundY;

  // Estado
  bool isJumping = false;
  int jumpCount = 0;
  final int maxJumps = 2;

  // Animação
  int animFrame = 0;
  int animCounter = 0;
  final int animSpeed = 5;

  // Partículas de poeira
  List<Map<String, double>> dustParticles = [];

  MousePlayer({
    required this.x,
    required this.groundY,
    required double screenHeight,
  })  : width = screenHeight * 0.08,
        height = screenHeight * 0.1,
        gravity = screenHeight * 0.0015,
        jumpForce = -screenHeight * 0.035,
        doubleJumpForce = -screenHeight * 0.028,
        y = groundY - (screenHeight * 0.1); // CORREÇÃO: inicializar y

  /// Retângulo de colisão
  Rect get hitbox {
    final margin = width * 0.15;
    return Rect.fromLTWH(
      x + margin,
      y + margin,
      width - margin * 2,
      height - margin * 2,
    );
  }

  /// Faz o ratinho pular
  void jump() {
    if (jumpCount < maxJumps) {
      velocityY = jumpCount == 0 ? jumpForce : doubleJumpForce;
      isJumping = true;
      jumpCount++;
    }
  }

  /// Atualiza física e animação
  void update() {
    // Gravidade
    if (isJumping || y < groundY - height) {
      velocityY += gravity;
      y += velocityY;

      // Verificar chão
      if (y >= groundY - height) {
        y = groundY - height;
        velocityY = 0;
        isJumping = false;
        jumpCount = 0;
      }
    }

    // Animação de corrida
    animCounter++;
    if (animCounter >= animSpeed) {
      animCounter = 0;
      animFrame = (animFrame + 1) % 4;
    }

    // Atualizar partículas
    if (!isJumping && Random().nextDouble() < 0.3) {
      dustParticles.add({
        'x': x - width * 0.2,
        'y': groundY,
        'alpha': 150.0,
      });
    }

    dustParticles.removeWhere((dust) {
      dust['x'] = dust['x']! - 2;
      dust['y'] = dust['y']! - 0.5;
      dust['alpha'] = dust['alpha']! - 5;
      return dust['alpha']! <= 0;
    });
  }

  /// Desenha o ratinho
  void paint(Canvas canvas, Size size) {
    final currentY = y;

    // Partículas de poeira
    for (var dust in dustParticles) {
      final dustPaint = Paint()
        ..color = Color.fromARGB(
          dust['alpha']!.toInt(),
          210,
          180,
          140,
        );
      canvas.drawCircle(
        Offset(dust['x']!, dust['y']!),
        3 + (150 - dust['alpha']!) / 30,
        dustPaint,
      );
    }

    final cx = x + width / 2;
    final cy = currentY + height / 2;

    // === RABO ===
    final tailPath = Path()
      ..moveTo(x - width * 0.1, cy + height * 0.1)
      ..cubicTo(
        x - width * 0.4,
        cy - height * 0.2,
        x - width * 0.5,
        cy + height * 0.3 + sin(animCounter * 0.3) * 5,
        x - width * 0.6,
        cy - height * 0.1 + sin(animCounter * 0.2) * 8,
      );

    canvas.drawPath(
      tailPath,
      Paint()
        ..color = const Color.fromARGB(255, 200, 150, 150)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );

    // === CORPO ===
    canvas.drawOval(
      Rect.fromLTWH(
        x,
        currentY + height * 0.2,
        width * 0.85,
        height * 0.65,
      ),
      Paint()..color = const Color.fromARGB(255, 169, 169, 169),
    );

    // === PERNAS ===
    final legPaint = Paint()..color = const Color.fromARGB(255, 140, 140, 140);
    final legWidth = width * 0.12;
    final legHeight = height * 0.2;

    if (!isJumping) {
      // Animação de corrida
      final offsets = [
        sin(animFrame * pi / 2) * width * 0.15,
        sin((animFrame + 2) * pi / 2) * width * 0.15,
        sin((animFrame + 1) * pi / 2) * width * 0.15,
        sin((animFrame + 3) * pi / 2) * width * 0.15,
      ];

      final legPositions = [0.15, 0.3, 0.55, 0.7];

      for (int i = 0; i < 4; i++) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(
              x + width * legPositions[i] + offsets[i],
              currentY + height * 0.75,
              legWidth,
              legHeight,
            ),
            const Radius.circular(3),
          ),
          legPaint,
        );
      }
    } else {
      // Pernas encolhidas
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            x + width * 0.2,
            currentY + height * 0.65,
            legWidth,
            height * 0.2,
          ),
          const Radius.circular(3),
        ),
        legPaint,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            x + width * 0.6,
            currentY + height * 0.65,
            legWidth,
            height * 0.2,
          ),
          const Radius.circular(3),
        ),
        legPaint,
      );
    }

    // === CABEÇA ===
    final headSize = width * 0.45;
    final headX = x + width * 0.6;
    final headY = currentY + height * 0.05;

    canvas.drawOval(
      Rect.fromLTWH(headX, headY, headSize, headSize * 0.9),
      Paint()..color = const Color.fromARGB(255, 169, 169, 169),
    );

    // === ORELHAS ===
    final earSize = headSize * 0.4;
    final earPaint = Paint()..color = const Color.fromARGB(255, 169, 169, 169);
    final earInnerPaint = Paint()
      ..color = const Color.fromARGB(255, 255, 182, 193);

    // Orelha esquerda
    canvas.drawOval(
      Rect.fromLTWH(
        headX + headSize * 0.05,
        headY - earSize * 0.5,
        earSize,
        earSize,
      ),
      earPaint,
    );
    canvas.drawOval(
      Rect.fromLTWH(
        headX + headSize * 0.05 + earSize * 0.2,
        headY - earSize * 0.5 + earSize * 0.2,
        earSize * 0.6,
        earSize * 0.6,
      ),
      earInnerPaint,
    );

    // Orelha direita
    canvas.drawOval(
      Rect.fromLTWH(
        headX + headSize * 0.5,
        headY - earSize * 0.6,
        earSize,
        earSize,
      ),
      earPaint,
    );
    canvas.drawOval(
      Rect.fromLTWH(
        headX + headSize * 0.5 + earSize * 0.2,
        headY - earSize * 0.6 + earSize * 0.2,
        earSize * 0.6,
        earSize * 0.6,
      ),
      earInnerPaint,
    );

    // === OLHO ===
    final eyeRadius = headSize * 0.1;
    canvas.drawCircle(
      Offset(headX + headSize * 0.65, headY + headSize * 0.35),
      eyeRadius,
      Paint()..color = Colors.black,
    );

    // Brilho
    canvas.drawCircle(
      Offset(headX + headSize * 0.68, headY + headSize * 0.3),
      eyeRadius * 0.4,
      Paint()..color = Colors.white,
    );

    // === NARIZ ===
    canvas.drawCircle(
      Offset(headX + headSize * 0.9, headY + headSize * 0.45),
      headSize * 0.08,
      Paint()..color = const Color.fromARGB(255, 255, 105, 120),
    );

    // === BIGODES ===
    final whiskerPaint = Paint()
      ..color = const Color.fromARGB(255, 100, 100, 100)
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;

    final whiskerX = headX + headSize * 0.85;
    final whiskerY = headY + headSize * 0.5;

    canvas.drawLine(
      Offset(whiskerX, whiskerY),
      Offset(whiskerX + headSize * 0.5, whiskerY - headSize * 0.15),
      whiskerPaint,
    );
    canvas.drawLine(
      Offset(whiskerX, whiskerY),
      Offset(whiskerX + headSize * 0.5, whiskerY),
      whiskerPaint,
    );
    canvas.drawLine(
      Offset(whiskerX, whiskerY),
      Offset(whiskerX + headSize * 0.5, whiskerY + headSize * 0.15),
      whiskerPaint,
    );
  }

  void reset(double newGroundY) {
    groundY = newGroundY;
    y = groundY - height;
    velocityY = 0;
    isJumping = false;
    jumpCount = 0;
    dustParticles.clear();
  }
}