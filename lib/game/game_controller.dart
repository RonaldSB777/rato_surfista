import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'game_state.dart';
import 'mouse_player.dart';
import 'wave.dart';
import 'cheese.dart';
import 'cloud.dart';

/// Controlador principal do jogo
class GameController extends ChangeNotifier {
  // Estado
  GameState gameState = GameState.menu;

  // Dimensões
  Size screenSize = Size.zero;
  double groundY = 0;

  // Personagem
  MousePlayer? mouse;

  // Objetos
  List<Wave> waves = [];
  List<Cheese> cheeses = [];
  List<Cloud> clouds = [];
  List<Map<String, double>> collectEffects = [];

  // Pontuação
  int score = 0;
  int cheeseCount = 0;
  int highScore = 0;
  int highCheese = 0;

  // Velocidade
  double gameSpeed = 0;
  double initialSpeed = 0;
  double maxSpeed = 0;
  double speedIncrement = 0.002;

  // Timers
  int waveSpawnTimer = 0;
  int waveSpawnInterval = 80;
  int cheeseSpawnTimer = 0;
  int cheeseSpawnInterval = 120;

  // Animação do oceano
  double oceanPhase = 0;
  List<double> oceanWavePoints = [];

  // Efeitos
  double screenShake = 0;

  // Timer do jogo
  Timer? gameTimer;

  final Random random = Random();

  bool _initialized = false;

  Future<void> init(Size size) async {
    print('=== INIT GAME CONTROLLER ===');
    print('Size: $size');
    
    if (_initialized) {
      print('Já inicializado, pulando...');
      return;
    }
    
    screenSize = size;
    groundY = size.height * 0.75;

    print('GroundY: $groundY');

    // Carregar recordes
    final prefs = await SharedPreferences.getInstance();
    highScore = prefs.getInt('highScore') ?? 0;
    highCheese = prefs.getInt('highCheese') ?? 0;

    print('High Score: $highScore');
    print('High Cheese: $highCheese');

    // Oceano
    oceanWavePoints = List.generate(20, (_) => 0.0);

    _initialized = true;
    print('=== INIT COMPLETO ===');
    notifyListeners();
  }

  void startGame() {
    print('=== INICIANDO JOGO ===');
    print('Screen size: $screenSize');
    
    if (screenSize == Size.zero) {
      print('ERRO: screenSize é zero!');
      return;
    }

    gameState = GameState.playing;
    print('Game state alterado para: $gameState');

    // Velocidade
    initialSpeed = screenSize.width * 0.008;
    maxSpeed = screenSize.width * 0.025;
    gameSpeed = initialSpeed;

    print('Velocidade inicial: $initialSpeed');

    // Ratinho
    mouse = MousePlayer(
      x: screenSize.width * 0.12,
      groundY: groundY,
      screenHeight: screenSize.height,
    );

    print('Mouse criado em x: ${mouse!.x}, y: ${mouse!.y}');

    // Resetar listas
    waves.clear();
    cheeses.clear();
    clouds.clear();
    collectEffects.clear();

    // Pontuação
    score = 0;
    cheeseCount = 0;

    // Timers
    waveSpawnTimer = 0;
    cheeseSpawnTimer = 0;

    // Oceano
    oceanPhase = 0;

    screenShake = 0;

    // Nuvens iniciais
    for (int i = 0; i < 5; i++) {
      clouds.add(Cloud(
        x: random.nextDouble() * screenSize.width,
        y: screenSize.height * 0.05 + random.nextDouble() * screenSize.height * 0.25,
        speed: 0.3 + random.nextDouble() * 0.7,
        screenHeight: screenSize.height,
      ));
    }

    print('Nuvens criadas: ${clouds.length}');

    // Iniciar loop
    gameTimer?.cancel();
    gameTimer = Timer.periodic(
      const Duration(milliseconds: 16),
      (_) => update(),
    );

    print('Game timer iniciado!');
    print('=== JOGO INICIADO COM SUCESSO ===');

    notifyListeners();
  }

  void update() {
    if (gameState != GameState.playing) return;
    if (mouse == null) return;

    // Aumentar velocidade
    if (gameSpeed < maxSpeed) {
      gameSpeed += speedIncrement;
    }

    // Score
    score++;

    // Atualizar ratinho
    mouse!.update();

    // Spawn ondas
    waveSpawnTimer++;
    if (waveSpawnTimer >= waveSpawnInterval) {
      waveSpawnTimer = 0;
      waveSpawnInterval = max(40, (100 - gameSpeed * 5).toInt());

      final rand = random.nextDouble();
      int type;
      if (rand < 0.35) {
        type = 0;
      } else if (rand < 0.65) {
        type = 1;
      } else if (rand < 0.85) {
        type = 2;
      } else {
        type = 3;
      }

      waves.add(Wave(
        x: screenSize.width + 50,
        groundY: groundY,
        speed: gameSpeed,
        type: type,
        screenHeight: screenSize.height,
      ));
    }

    // Spawn queijos
    cheeseSpawnTimer++;
    if (cheeseSpawnTimer >= cheeseSpawnInterval) {
      cheeseSpawnTimer = 0;
      cheeseSpawnInterval = 80 + random.nextInt(100);

      final cheeseY = groundY -
          screenSize.height * 0.12 -
          random.nextDouble() * screenSize.height * 0.2;

      cheeses.add(Cheese(
        x: screenSize.width + 50,
        y: cheeseY,
        speed: gameSpeed,
        screenHeight: screenSize.height,
      ));
    }

    // Spawn nuvens
    if (random.nextDouble() < 0.005) {
      clouds.add(Cloud(
        x: screenSize.width + 100,
        y: screenSize.height * 0.03 +
            random.nextDouble() * screenSize.height * 0.2,
        speed: 0.3 + random.nextDouble() * 0.7,
        screenHeight: screenSize.height,
      ));
    }

    // Atualizar objetos
    for (var wave in waves) {
      wave.update();
    }
    waves.removeWhere((w) => w.isOffScreen());

    for (var cheese in cheeses) {
      cheese.update();
    }
    cheeses.removeWhere((c) => c.isOffScreen() || c.collected);

    for (var cloud in clouds) {
      cloud.update();
    }
    clouds.removeWhere((c) => c.isOffScreen());

    // Efeitos
    for (var effect in collectEffects) {
      effect['alpha'] = effect['alpha']! - 4;
      effect['size'] = effect['size']! + 1;
      effect['y'] = effect['y']! - 2;
    }
    collectEffects.removeWhere((e) => e['alpha']! <= 0);

    // Oceano
    oceanPhase += 0.03;
    for (int i = 0; i < oceanWavePoints.length; i++) {
      oceanWavePoints[i] = sin(oceanPhase + i * 0.5) * screenSize.height * 0.01;
    }

    // Screen shake
    if (screenShake > 0) {
      screenShake *= 0.85;
      if (screenShake < 0.5) screenShake = 0;
    }

    // Colisões
    checkCollisions();

    notifyListeners();
  }

  void checkCollisions() {
    if (mouse == null) return;
    
    final mouseHitbox = mouse!.hitbox;

    // Ondas
    for (var wave in waves) {
      if (!wave.passed && mouseHitbox.overlaps(wave.hitbox)) {
        print('COLISÃO COM ONDA!');
        gameOver();
        return;
      }
      if (!wave.passed && wave.x + wave.width < mouse!.x) {
        wave.passed = true;
      }
    }

    // Queijos
    for (var cheese in cheeses) {
      if (!cheese.collected && mouseHitbox.overlaps(cheese.hitbox)) {
        print('QUEIJO COLETADO!');
        cheese.collected = true;
        cheeseCount++;
        score += 50;

        collectEffects.add({
          'x': cheese.x,
          'y': cheese.y,
          'alpha': 255.0,
          'size': cheese.size,
        });
      }
    }
  }

  void gameOver() async {
    print('=== GAME OVER ===');
    print('Score final: $score');
    print('Queijos: $cheeseCount');
    
    gameState = GameState.gameOver;
    screenShake = 15;
    gameTimer?.cancel();

    // Salvar recordes
    final prefs = await SharedPreferences.getInstance();
    if (score > highScore) {
      highScore = score;
      await prefs.setInt('highScore', highScore);
      print('NOVO RECORDE DE DISTÂNCIA: $highScore');
    }
    if (cheeseCount > highCheese) {
      highCheese = cheeseCount;
      await prefs.setInt('highCheese', highCheese);
      print('NOVO RECORDE DE QUEIJOS: $highCheese');
    }

    notifyListeners();
  }

  void jump() {
    if (gameState == GameState.playing && mouse != null) {
      print('PULO!');
      mouse!.jump();
    }
  }

  @override
  void dispose() {
    print('=== DISPOSING GAME CONTROLLER ===');
    gameTimer?.cancel();
    super.dispose();
  }
}