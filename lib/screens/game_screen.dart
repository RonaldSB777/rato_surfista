import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../game/game_controller.dart';
import '../game/game_state.dart';
import '../game/mouse_player.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with SingleTickerProviderStateMixin {
  late GameController controller;
  late AnimationController _animationController;

  @override
  void initState() {
    super.initState();
    controller = GameController();

    // Tela cheia
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

    // Animation controller
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 16),
    )..addListener(() {
        if (mounted) setState(() {});
      });

    // Inicializar
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final size = MediaQuery.of(context).size;
      print('📱 Tamanho da tela: $size');
      controller.init(size).then((_) {
        if (mounted) {
          print('✅ Inicialização completa');
          setState(() {});
          _animationController.repeat();
        }
      });
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    controller.dispose();
    super.dispose();
  }

  void _startGame() {
    print('🚀 Botão pressionado! Estado: ${controller.gameState}');
    
    if (controller.gameState == GameState.menu) {
      controller.startGame();
      setState(() {});
    } else if (controller.gameState == GameState.gameOver) {
      controller.startGame();
      setState(() {});
    }
  }

  void _handleTap() {
    if (controller.gameState == GameState.playing) {
      controller.jump();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF87CEEB),
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _handleTap,
        child: Stack(
          children: [
            // Game Canvas
            Positioned.fill(
              child: CustomPaint(
                painter: GamePainter(controller),
              ),
            ),
            
            // Botão START visível
            if (controller.gameState == GameState.menu)
              Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(height: 100),
                    ElevatedButton(
                      onPressed: _startGame,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 60,
                          vertical: 20,
                        ),
                        textStyle: const TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      child: const Text('INICIAR JOGO'),
                    ),
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'Estado: ${controller.gameState}\n'
                        'Mouse: ${controller.mouse != null ? "✓" : "✗"}\n'
                        'Ondas: ${controller.waves.length}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ),
              ),
            
            // Botão RESTART quando game over
            if (controller.gameState == GameState.gameOver)
              Center(
                child: ElevatedButton(
                  onPressed: _startGame,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 50,
                      vertical: 20,
                    ),
                    textStyle: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  child: const Text('JOGAR NOVAMENTE'),
                ),
              ),
            
            // Debug info no topo
            Positioned(
              top: 10,
              left: 10,
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.black87,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  'FPS: 60 | Estado: ${controller.gameState.toString().split('.').last}',
                  style: const TextStyle(
                    color: Colors.greenAccent,
                    fontSize: 12,
                    fontFamily: 'monospace',
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Painter que desenha todo o jogo
class GamePainter extends CustomPainter {
  final GameController controller;

  GamePainter(this.controller);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width == 0 || size.height == 0) return;

    final random = Random();

    // Screen shake
    if (controller.screenShake > 0) {
      canvas.save();
      canvas.translate(
        (random.nextDouble() - 0.5) * controller.screenShake * 2,
        (random.nextDouble() - 0.5) * controller.screenShake * 2,
      );
    }

    // Céu
    _drawSky(canvas, size);

    // Nuvens
    for (var cloud in controller.clouds) {
      cloud.paint(canvas, size);
    }

    // Sol
    _drawSun(canvas, size);

    // Oceano
    _drawOcean(canvas, size);

    // Chão
    _drawGround(canvas, size);

    // Ondas
    for (var wave in controller.waves) {
      wave.paint(canvas, size);
    }

    // Queijos
    for (var cheese in controller.cheeses) {
      cheese.paint(canvas, size);
    }

    // Ratinho (SEMPRE desenhar quando não for menu)
    if (controller.gameState == GameState.playing || 
        controller.gameState == GameState.gameOver) {
      if (controller.mouse != null) {
        controller.mouse!.paint(canvas, size);
      }
    }

    // Efeitos
    _drawCollectEffects(canvas);

    // HUD
    if (controller.gameState == GameState.playing) {
      _drawHUD(canvas, size);
    }

    // Menu (apenas título)
    if (controller.gameState == GameState.menu) {
      _drawMenuTitle(canvas, size);
    }

    // Game Over
    if (controller.gameState == GameState.gameOver) {
      _drawGameOverOverlay(canvas, size);
    }

    if (controller.screenShake > 0) {
      canvas.restore();
    }
  }

  void _drawSky(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(0, 0, size.width, size.height);
    final gradient = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        Color(0xFF87CEEB),
        Color(0xFFB0E2FF),
      ],
    );

    canvas.drawRect(rect, Paint()..shader = gradient.createShader(rect));
  }

  void _drawSun(Canvas canvas, Size size) {
    final sunX = size.width * 0.85;
    final sunY = size.height * 0.12;
    final sunRadius = size.height * 0.06;

    canvas.drawCircle(
      Offset(sunX, sunY),
      sunRadius * 2,
      Paint()..color = const Color(0x1EFFFF64),
    );

    canvas.drawCircle(
      Offset(sunX, sunY),
      sunRadius,
      Paint()..color = const Color(0xFFFFFa64),
    );

    canvas.drawCircle(
      Offset(sunX, sunY),
      sunRadius * 0.6,
      Paint()..color = const Color(0xFFFFFFC8),
    );
  }

  void _drawOcean(Canvas canvas, Size size) {
    if (controller.oceanWavePoints.isEmpty) return;

    final path = Path()..moveTo(0, controller.groundY);

    for (int i = 0; i <= controller.oceanWavePoints.length; i++) {
      final px = i / controller.oceanWavePoints.length * size.width;
      final py = controller.groundY +
          (i < controller.oceanWavePoints.length
              ? controller.oceanWavePoints[i]
              : controller.oceanWavePoints[0]);
      if (i == 0) {
        path.moveTo(px, py);
      } else {
        path.lineTo(px, py);
      }
    }

    path.lineTo(size.width, size.height);
    path.lineTo(0, size.height);
    path.close();

    final rect = Rect.fromLTWH(0, controller.groundY, size.width, size.height);
    final gradient = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        Color(0xFF1E90FF),
        Color(0xFF003278),
      ],
    );

    canvas.drawPath(path, Paint()..shader = gradient.createShader(rect));
  }

  void _drawGround(Canvas canvas, Size size) {
    final sandHeight = size.height * 0.015;
    canvas.drawRect(
      Rect.fromLTWH(
        0,
        controller.groundY - sandHeight / 2,
        size.width,
        sandHeight,
      ),
      Paint()..color = const Color(0xFFEED6AF),
    );
  }

  void _drawCollectEffects(Canvas canvas) {
    for (var effect in controller.collectEffects) {
      final alpha = effect['alpha']!.toInt();
      if (alpha <= 0) continue;

      final paint = Paint()
        ..color = Color.fromARGB(alpha, 255, 215, 0)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3;

      canvas.drawCircle(
        Offset(effect['x']!, effect['y']!),
        effect['size']!,
        paint,
      );

      final textPainter = TextPainter(
        text: TextSpan(
          text: '+50',
          style: TextStyle(
            color: Color.fromARGB(alpha, 255, 215, 0),
            fontSize: controller.screenSize.height * 0.04,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      textPainter.paint(
        canvas,
        Offset(
          effect['x']! - textPainter.width / 2,
          effect['y']! - effect['size']! - textPainter.height,
        ),
      );
    }
  }

  void _drawHUD(Canvas canvas, Size size) {
    final padding = size.width * 0.03;
    final topY = size.height * 0.08;

    _drawText(
      canvas,
      'DIST: ${controller.score.toString().padLeft(5, '0')}',
      Offset(padding, topY),
      size.height * 0.06,
      Colors.white,
      FontWeight.bold,
    );

    _drawText(
      canvas,
      '🧀 x ${controller.cheeseCount}',
      Offset(padding, topY + size.height * 0.07),
      size.height * 0.045,
      const Color(0xFFFFD700),
      FontWeight.bold,
    );

    _drawText(
      canvas,
      'HI: ${controller.highScore}',
      Offset(size.width - padding, topY),
      size.height * 0.035,
      const Color(0xFFFFFFC8),
      FontWeight.normal,
      align: TextAlign.right,
    );
  }

  void _drawMenuTitle(Canvas canvas, Size size) {
    final centerX = size.width / 2;
    final centerY = size.height * 0.25;

    _drawText(
      canvas,
      '🐭 RATINHO SURFISTA 🌊',
      Offset(centerX, centerY),
      size.height * 0.08,
      const Color(0xFFFFD700),
      FontWeight.bold,
      align: TextAlign.center,
    );
  }

  void _drawGameOverOverlay(Canvas canvas, Size size) {
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()..color = const Color(0x66000000),
    );

    final centerX = size.width / 2;
    final centerY = size.height * 0.3;

    _drawText(
      canvas,
      'GAME OVER',
      Offset(centerX, centerY),
      size.height * 0.1,
      const Color(0xFFFF5050),
      FontWeight.bold,
      align: TextAlign.center,
    );

    _drawText(
      canvas,
      'Distância: ${controller.score}',
      Offset(centerX, centerY + size.height * 0.1),
      size.height * 0.045,
      Colors.white,
      FontWeight.normal,
      align: TextAlign.center,
    );

    _drawText(
      canvas,
      'Queijos: ${controller.cheeseCount}',
      Offset(centerX, centerY + size.height * 0.15),
      size.height * 0.045,
      Colors.white,
      FontWeight.normal,
      align: TextAlign.center,
    );
  }

  void _drawText(
    Canvas canvas,
    String text,
    Offset position,
    double fontSize,
    Color color,
    FontWeight weight, {
    TextAlign align = TextAlign.left,
  }) {
    final textPainter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: weight,
          fontFamily: 'monospace',
        ),
      ),
      textDirection: TextDirection.ltr,
      textAlign: align,
    )..layout();

    double x = position.dx;
    if (align == TextAlign.center) {
      x -= textPainter.width / 2;
    } else if (align == TextAlign.right) {
      x -= textPainter.width;
    }

    textPainter.paint(canvas, Offset(x, position.dy - textPainter.height / 2));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}