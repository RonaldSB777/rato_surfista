import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: GamePage(),
    );
  }
}

class GamePage extends StatefulWidget {
  const GamePage({super.key});

  @override
  State<GamePage> createState() => _GamePageState();
}

class _GamePageState extends State<GamePage> {
  String estado = 'menu';
  
  double telaW = 0;
  double telaH = 0;
  double chaoY = 0;
  
  double ratoX = 50;
  double ratoY = 200;
  double ratoW = 100;
  double ratoH = 70;
  double velY = 0;
  bool pulando = false;
  bool subindo = false;
  int pulos = 0;
  int frame = 0;
  double squash = 1.0;
  int coyoteTime = 0;
  int jumpBuffer = 0;
  
  double pataFase = 0;
  double raboFase = 0;
  double olhoFase = 0;
  double bocaAberta = 0;
  
  double gravidade = 0;
  double gravidadeSubindo = 0;
  double gravidadeDescendo = 0;
  double forcaPulo = 0;
  double forcaPuloDuplo = 0;
  
  List<Map<String, dynamic>> ondas = [];
  List<Map<String, dynamic>> queijos = [];
  List<Map<String, double>> nuvens = [];
  List<Map<String, dynamic>> particulas = [];
  List<Map<String, dynamic>> linhasVelocidade = [];
  
  int pontos = 0;
  int queijosColetados = 0;
  int recorde = 0;
  int recordeQueijos = 0;
  double velocidade = 6;
  int frameOndas = 0;
  int frameQueijos = 0;
  
  bool mostrarHitbox = false;
  
  Timer? timer;
  Random rnd = Random();

  @override
  void initState() {
    super.initState();
    _carregarRecorde();
  }

  Future<void> _carregarRecorde() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      recorde = prefs.getInt('recorde') ?? 0;
      recordeQueijos = prefs.getInt('recordeQueijos') ?? 0;
    });
  }

  Future<void> _salvarRecorde() async {
    final prefs = await SharedPreferences.getInstance();
    if (pontos > recorde) {
      recorde = pontos;
      await prefs.setInt('recorde', recorde);
    }
    if (queijosColetados > recordeQueijos) {
      recordeQueijos = queijosColetados;
      await prefs.setInt('recordeQueijos', recordeQueijos);
    }
  }

  void _inicializar(double w, double h) {
    telaW = w;
    telaH = h;
    chaoY = telaH * 0.78;
    
    ratoW = telaH * 0.25;
    ratoH = telaH * 0.18;
    ratoX = telaW * 0.10;
    ratoY = chaoY - ratoH;
    
    gravidadeSubindo = telaH * 0.0018;
    gravidadeDescendo = telaH * 0.0028;
    forcaPulo = -telaH * 0.042;
    forcaPuloDuplo = -telaH * 0.035;
    
    nuvens.clear();
    for (int i = 0; i < 5; i++) {
      nuvens.add({
        'x': rnd.nextDouble() * telaW,
        'y': telaH * 0.08 + rnd.nextDouble() * telaH * 0.20,
        'tam': telaH * 0.07 + rnd.nextDouble() * telaH * 0.06,
        'vel': 0.4 + rnd.nextDouble() * 0.6,
      });
    }
  }

  void _iniciarJogo() {
    pontos = 0;
    queijosColetados = 0;
    ondas.clear();
    queijos.clear();
    particulas.clear();
    linhasVelocidade.clear();
    
    ratoY = chaoY - ratoH;
    velY = 0;
    pulando = false;
    subindo = false;
    pulos = 0;
    squash = 1.0;
    coyoteTime = 0;
    jumpBuffer = 0;
    velocidade = 5;
    frameOndas = 0;
    frameQueijos = 0;
    frame = 0;
    pataFase = 0;
    raboFase = 0;
    olhoFase = 0;
    bocaAberta = 0;
    
    setState(() => estado = 'jogando');
    
    timer?.cancel();
    timer = Timer.periodic(const Duration(milliseconds: 16), (_) => _atualizar());
  }

  void _atualizar() {
    if (estado != 'jogando') return;
    
    setState(() {
      pontos++;
      frame++;
      
      // Animações
      if (!pulando) {
        pataFase += 0.5;
        raboFase += 0.12;
        olhoFase += 0.03;
        bocaAberta = sin(pataFase * 0.3) * 0.3 + 0.2;
      } else {
        raboFase += 0.08;
        olhoFase += 0.02;
        bocaAberta = subindo ? 0.8 : 0.3;
      }
      
      // Linhas de velocidade
      if (!pulando && rnd.nextDouble() < 0.3) {
        linhasVelocidade.add({
          'x': ratoX - 10,
          'y': ratoY + ratoH * 0.3 + rnd.nextDouble() * ratoH * 0.4,
          'vida': 10 + rnd.nextInt(8),
          'tamanho': 20 + rnd.nextDouble() * 30,
        });
      }
      
      for (var linha in linhasVelocidade) {
        linha['x'] -= velocidade * 1.5;
        linha['vida']--;
      }
      linhasVelocidade.removeWhere((l) => l['vida'] <= 0);
      
      if (velocidade < 14) velocidade += 0.003;
      
      if (velY < 0) {
        gravidade = gravidadeSubindo;
        subindo = true;
      } else {
        gravidade = gravidadeDescendo;
        subindo = false;
      }
      
      velY += gravidade;
      ratoY += velY;
      
      if (velY > telaH * 0.025) velY = telaH * 0.025;
      
      if (coyoteTime > 0) coyoteTime--;
      if (jumpBuffer > 0) jumpBuffer--;
      
      if (ratoY >= chaoY - ratoH) {
        ratoY = chaoY - ratoH;
        if (velY > telaH * 0.01) {
          squash = 0.7;
          _criarParticulasPouso();
        }
        velY = 0;
        pulando = false;
        pulos = 0;
        coyoteTime = 8;
        if (jumpBuffer > 0) {
          _executarPulo();
          jumpBuffer = 0;
        }
      }
      
      if (squash < 1.0) {
        squash += 0.08;
        if (squash > 1.0) squash = 1.0;
      }
      
      frameOndas++;
      int intervaloOnda = max(60, 100 - (velocidade * 3).toInt());
      if (frameOndas > intervaloOnda) {
        frameOndas = 0;
        _criarOnda();
      }
      
      frameQueijos++;
      if (frameQueijos > 55) {
        frameQueijos = 0;
        _criarQueijo();
      }
      
      if (rnd.nextDouble() < 0.006) {
        nuvens.add({
          'x': telaW + 50,
          'y': telaH * 0.08 + rnd.nextDouble() * telaH * 0.20,
          'tam': telaH * 0.07 + rnd.nextDouble() * telaH * 0.06,
          'vel': 0.4 + rnd.nextDouble() * 0.6,
        });
      }
      
      for (var onda in ondas) {
        onda['x'] = onda['x']! - velocidade;
      }
      ondas.removeWhere((o) => o['x']! + o['w']! < -50);
      
      for (var queijo in queijos) {
        queijo['x'] = queijo['x']! - velocidade;
        queijo['fase'] = (queijo['fase'] ?? 0.0) + 0.08;
        queijo['rotacao'] = (queijo['rotacao'] ?? 0.0) + 0.05;
      }
      queijos.removeWhere((q) => q['x']! + q['tam']! < -50 || q['coletado'] == true);
      
      for (var nuvem in nuvens) {
        nuvem['x'] = nuvem['x']! - nuvem['vel']!;
      }
      nuvens.removeWhere((n) => n['x']! + n['tam']! * 2 < -50);
      
      for (var p in particulas) {
        p['x'] += p['vx'];
        p['y'] += p['vy'];
        p['vy'] += 0.3;
        p['vida']--;
      }
      particulas.removeWhere((p) => p['vida'] <= 0);
      
      _verificarColisoes();
    });
  }

  void _criarOnda() {
    double rand = rnd.nextDouble();
    int tipo;
    
    if (rand < 0.35) tipo = 0;
    else if (rand < 0.65) tipo = 1;
    else if (rand < 0.85) tipo = 2;
    else tipo = 3;
    
    double altura, largura;
    
    switch (tipo) {
      case 0:
        altura = telaH * 0.10;
        largura = telaH * 0.10;
        break;
      case 1:
        altura = telaH * 0.15;
        largura = telaH * 0.12;
        break;
      case 2:
        altura = telaH * 0.20;
        largura = telaH * 0.14;
        break;
      case 3:
        altura = telaH * 0.12;
        largura = telaH * 0.10;
        break;
      default:
        altura = telaH * 0.12;
        largura = telaH * 0.11;
    }
    
    ondas.add({
      'x': telaW + 10,
      'y': chaoY - altura,
      'w': largura,
      'h': altura,
      'tipo': tipo,
      'fase': rnd.nextDouble() * 3.14,
    });
    
    if (tipo == 3) {
      ondas.add({
        'x': telaW + 10 + largura + telaW * 0.08,
        'y': chaoY - altura * 1.1,
        'w': largura * 0.9,
        'h': altura * 1.1,
        'tipo': 1,
        'fase': rnd.nextDouble() * 3.14,
      });
    }
  }

  void _criarQueijo() {
    double queijoX = telaW + 10;
    double queijoY;
    double tam = telaH * 0.10;
    
    int posicao = rnd.nextInt(4);
    
    switch (posicao) {
      case 0:
        queijoY = chaoY - tam - telaH * 0.05;
        break;
      case 1:
        queijoY = chaoY - tam - telaH * 0.15;
        break;
      case 2:
        queijoY = chaoY - tam - telaH * 0.28;
        break;
      case 3:
        queijoY = chaoY - tam - telaH * 0.35;
        break;
      default:
        queijoY = chaoY - tam - telaH * 0.12;
    }
    
    for (var onda in ondas) {
      if (onda['x']! > telaW * 0.7 && onda['x']! < telaW * 1.2) {
        queijoX = onda['x']! + onda['w']! / 2 - tam / 2;
        queijoY = onda['y']! - tam - telaH * 0.08;
        break;
      }
    }
    
    queijos.add({
      'x': queijoX,
      'y': queijoY,
      'tam': tam,
      'coletado': false,
      'fase': rnd.nextDouble() * 3.14,
      'rotacao': rnd.nextDouble() * 3.14,
    });
  }

  void _verificarColisoes() {
    double hitboxMargemX = ratoW * 0.22;
    double hitboxMargemY = ratoH * 0.20;
    
    Rect ratoRect = Rect.fromLTWH(
      ratoX + hitboxMargemX,
      ratoY + hitboxMargemY,
      ratoW - hitboxMargemX * 2,
      ratoH - hitboxMargemY * 1.5,
    );
    
    for (var onda in ondas) {
      double ondaMargemX = onda['w']! * 0.25;
      double ondaMargemTopo = onda['h']! * 0.15;
      
      Rect ondaRect = Rect.fromLTWH(
        onda['x']! + ondaMargemX,
        onda['y']! + ondaMargemTopo,
        onda['w']! - ondaMargemX * 2,
        onda['h']! - ondaMargemTopo,
      );
      
      if (ratoRect.overlaps(ondaRect)) {
        _gameOver();
        return;
      }
    }
    
    for (var queijo in queijos) {
      if (queijo['coletado'] == true) continue;
      
      double qx = queijo['x']!;
      double qy = queijo['y']! + sin(queijo['fase'] ?? 0) * 5;
      double qtam = queijo['tam']!;
      
      Rect queijoRect = Rect.fromLTWH(
        qx - qtam * 0.1,
        qy - qtam * 0.1,
        qtam * 1.2,
        qtam * 1.2,
      );
      
      if (ratoRect.overlaps(queijoRect)) {
        queijo['coletado'] = true;
        queijosColetados++;
        pontos += 50;
        _criarParticulasQueijo(qx + qtam / 2, qy + qtam / 2);
      }
    }
  }

  void _criarParticulasPouso() {
    for (int i = 0; i < 10; i++) {
      particulas.add({
        'x': ratoX + ratoW / 2 + rnd.nextDouble() * 40 - 20,
        'y': chaoY - 5,
        'vx': rnd.nextDouble() * 6 - 3,
        'vy': -rnd.nextDouble() * 5 - 2,
        'vida': 20 + rnd.nextInt(15),
        'cor': const Color(0xFFD4A574),
        'tam': 4 + rnd.nextDouble() * 5,
      });
    }
  }

  void _criarParticulasQueijo(double x, double y) {
    for (int i = 0; i < 15; i++) {
      double angulo = (i / 15) * 3.14 * 2;
      particulas.add({
        'x': x,
        'y': y,
        'vx': cos(angulo) * (3 + rnd.nextDouble() * 4),
        'vy': sin(angulo) * (3 + rnd.nextDouble() * 4) - 3,
        'vida': 30 + rnd.nextInt(20),
        'cor': Color.lerp(Colors.yellow, Colors.orange, rnd.nextDouble())!,
        'tam': 5 + rnd.nextDouble() * 7,
      });
    }
    
    // Estrelinhas
    for (int i = 0; i < 5; i++) {
      particulas.add({
        'x': x + rnd.nextDouble() * 40 - 20,
        'y': y + rnd.nextDouble() * 40 - 20,
        'vx': rnd.nextDouble() * 2 - 1,
        'vy': -rnd.nextDouble() * 3 - 1,
        'vida': 40 + rnd.nextInt(20),
        'cor': Colors.white,
        'tam': 8 + rnd.nextDouble() * 6,
        'estrela': true,
      });
    }
  }

  void _pular() {
    if (estado != 'jogando') return;
    
    if (pulando && pulos >= 2) {
      jumpBuffer = 10;
      return;
    }
    
    _executarPulo();
  }

  void _executarPulo() {
    if (pulos == 0 || coyoteTime > 0) {
      velY = forcaPulo;
      pulando = true;
      pulos = 1;
      coyoteTime = 0;
      squash = 1.4;
      _criarParticulasPulo();
    } else if (pulos == 1) {
      velY = forcaPuloDuplo;
      pulos = 2;
      squash = 1.35;
      _criarParticulasPulo();
    }
  }

  void _criarParticulasPulo() {
    for (int i = 0; i < 8; i++) {
      double angulo = (i / 8) * 3.14 + 3.14;
      particulas.add({
        'x': ratoX + ratoW / 2,
        'y': chaoY - 5,
        'vx': cos(angulo) * 3,
        'vy': sin(angulo) * 2 - 1,
        'vida': 15 + rnd.nextInt(10),
        'cor': Colors.white.withOpacity(0.7),
        'tam': 4 + rnd.nextDouble() * 4,
      });
    }
  }

  void _gameOver() {
    timer?.cancel();
    _salvarRecorde();
    setState(() => estado = 'fim');
  }

  void _toque() {
    if (estado == 'menu' || estado == 'fim') {
      _iniciarJogo();
    } else if (estado == 'jogando') {
      _pular();
    }
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          if (telaW != constraints.maxWidth || telaH != constraints.maxHeight) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              _inicializar(constraints.maxWidth, constraints.maxHeight);
              setState(() {});
            });
          }
          
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (_) => _toque(),
            child: CustomPaint(
              painter: GamePainter(
                estado: estado,
                telaW: telaW,
                telaH: telaH,
                chaoY: chaoY,
                ratoX: ratoX,
                ratoY: ratoY,
                ratoW: ratoW,
                ratoH: ratoH,
                frame: frame,
                pataFase: pataFase,
                raboFase: raboFase,
                olhoFase: olhoFase,
                bocaAberta: bocaAberta,
                squash: squash,
                pulando: pulando,
                subindo: subindo,
                pulos: pulos,
                ondas: ondas,
                queijos: queijos,
                nuvens: nuvens,
                particulas: particulas,
                linhasVelocidade: linhasVelocidade,
                pontos: pontos,
                queijosColetados: queijosColetados,
                recorde: recorde,
                recordeQueijos: recordeQueijos,
                mostrarHitbox: mostrarHitbox,
              ),
              size: Size(constraints.maxWidth, constraints.maxHeight),
            ),
          );
        },
      ),
    );
  }
}

// ==================== GAME PAINTER ====================
class GamePainter extends CustomPainter {
  final String estado;
  final double telaW, telaH, chaoY;
  final double ratoX, ratoY, ratoW, ratoH;
  final int frame;
  final double pataFase, raboFase, olhoFase, bocaAberta, squash;
  final bool pulando, subindo;
  final int pulos;
  final List<Map<String, dynamic>> ondas, queijos, particulas, linhasVelocidade;
  final List<Map<String, double>> nuvens;
  final int pontos, queijosColetados, recorde, recordeQueijos;
  final bool mostrarHitbox;

  GamePainter({
    required this.estado,
    required this.telaW,
    required this.telaH,
    required this.chaoY,
    required this.ratoX,
    required this.ratoY,
    required this.ratoW,
    required this.ratoH,
    required this.frame,
    required this.pataFase,
    required this.raboFase,
    required this.olhoFase,
    required this.bocaAberta,
    required this.squash,
    required this.pulando,
    required this.subindo,
    required this.pulos,
    required this.ondas,
    required this.queijos,
    required this.nuvens,
    required this.particulas,
    required this.linhasVelocidade,
    required this.pontos,
    required this.queijosColetados,
    required this.recorde,
    required this.recordeQueijos,
    required this.mostrarHitbox,
  });

  @override
  void paint(Canvas canvas, Size size) {
    _desenharCeu(canvas, size);
    _desenharSol(canvas, size);
    _desenharNuvens(canvas);
    _desenharOceano(canvas, size);
    _desenharPraia(canvas, size);
    _desenharLinhasVelocidade(canvas);
    _desenharParticulas(canvas);
    _desenharOndas(canvas);
    _desenharQueijos(canvas);
    
    if (estado != 'menu') {
      _desenharRatinhoCartoon(canvas);
    }
    
    if (estado == 'jogando') {
      _desenharHUD(canvas, size);
      _desenharIndicadorPulos(canvas);
      if (pontos < 200) _desenharInstrucao(canvas, size);
    }
    
    if (estado == 'menu') _desenharMenu(canvas, size);
    if (estado == 'fim') _desenharGameOver(canvas, size);
  }

  void _desenharCeu(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(0, 0, size.width, size.height);
    final gradient = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xFF87CEEB), Color(0xFFB6E3F4), Color(0xFFD4F1F9)],
    );
    canvas.drawRect(rect, Paint()..shader = gradient.createShader(rect));
  }

  void _desenharSol(Canvas canvas, Size size) {
    final sunX = size.width * 0.88;
    final sunY = size.height * 0.12;
    final sunR = size.height * 0.08;
    
    // Raios
    for (int i = 0; i < 12; i++) {
      final angle = (i / 12) * 3.14 * 2 + frame * 0.01;
      final x1 = sunX + cos(angle) * sunR * 1.2;
      final y1 = sunY + sin(angle) * sunR * 1.2;
      final x2 = sunX + cos(angle) * sunR * 1.8;
      final y2 = sunY + sin(angle) * sunR * 1.8;
      
      canvas.drawLine(
        Offset(x1, y1),
        Offset(x2, y2),
        Paint()
          ..color = Colors.yellow.withOpacity(0.4)
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round,
      );
    }
    
    canvas.drawCircle(Offset(sunX, sunY), sunR * 1.5, Paint()..color = Colors.yellow.withOpacity(0.2));
    canvas.drawCircle(Offset(sunX, sunY), sunR, Paint()..color = const Color(0xFFFFEB3B));
    canvas.drawCircle(Offset(sunX, sunY), sunR * 0.7, Paint()..color = const Color(0xFFFFF59D));
  }

  void _desenharNuvens(Canvas canvas) {
    for (var nuvem in nuvens) {
      final x = nuvem['x']!;
      final y = nuvem['y']!;
      final tam = nuvem['tam']!;
      
      final paint = Paint()..color = Colors.white.withOpacity(0.9);
      
      canvas.drawOval(Rect.fromCenter(center: Offset(x, y), width: tam * 1.5, height: tam * 0.8), paint);
      canvas.drawOval(Rect.fromCenter(center: Offset(x + tam * 0.6, y - tam * 0.2), width: tam * 1.2, height: tam * 0.7), paint);
      canvas.drawOval(Rect.fromCenter(center: Offset(x + tam * 1.1, y), width: tam, height: tam * 0.6), paint);
      canvas.drawOval(Rect.fromCenter(center: Offset(x - tam * 0.4, y + tam * 0.1), width: tam * 0.9, height: tam * 0.5), paint);
    }
  }

  void _desenharOceano(Canvas canvas, Size size) {
    final path = Path()..moveTo(0, chaoY);
    
    for (double x = 0; x <= size.width; x += 15) {
      final y = chaoY + sin(frame * 0.05 + x * 0.02) * 4;
      path.lineTo(x, y);
    }
    
    path.lineTo(size.width, size.height);
    path.lineTo(0, size.height);
    path.close();
    
    final rect = Rect.fromLTWH(0, chaoY, size.width, size.height - chaoY);
    final gradient = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xFF4FC3F7), Color(0xFF0288D1), Color(0xFF01579B)],
    );
    canvas.drawPath(path, Paint()..shader = gradient.createShader(rect));
    
    // Ondas decorativas
    for (int i = 0; i < 3; i++) {
      final wavePaint = Paint()
        ..color = Colors.white.withOpacity(0.1 - i * 0.02)
        ..style = PaintingStyle.fill;
      
      final wavePath = Path()..moveTo(0, chaoY + 8 + i * 12);
      for (double x = 0; x <= size.width; x += 20) {
        final y = chaoY + 8 + i * 12 + sin(frame * 0.04 + x * 0.025 + i * 0.5) * 5;
        wavePath.lineTo(x, y);
      }
      wavePath.lineTo(size.width, size.height);
      wavePath.lineTo(0, size.height);
      wavePath.close();
      canvas.drawPath(wavePath, wavePaint);
    }
  }

  void _desenharPraia(Canvas canvas, Size size) {
    final path = Path()..moveTo(0, chaoY - 6);
    
    for (double x = 0; x <= size.width; x += 30) {
      final y = chaoY - 6 + sin(frame * 0.03 + x * 0.02) * 2;
      path.lineTo(x, y);
    }
    
    path.lineTo(size.width, chaoY + 8);
    path.lineTo(0, chaoY + 8);
    path.close();
    
    final gradient = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xFFFFF8E1), Color(0xFFFFE082), Color(0xFFFFCA28)],
    );
    canvas.drawPath(path, Paint()..shader = gradient.createShader(Rect.fromLTWH(0, chaoY - 8, size.width, 16)));
  }

  void _desenharLinhasVelocidade(Canvas canvas) {
    for (var linha in linhasVelocidade) {
      final opacity = (linha['vida'] / 18).clamp(0.0, 1.0);
      canvas.drawLine(
        Offset(linha['x'], linha['y']),
        Offset(linha['x'] - linha['tamanho'], linha['y']),
        Paint()
          ..color = Colors.white.withOpacity(opacity * 0.5)
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  void _desenharParticulas(Canvas canvas) {
    for (var p in particulas) {
      final opacity = (p['vida'] / 30).clamp(0.0, 1.0);
      final cor = (p['cor'] as Color).withOpacity(opacity);
      
      if (p['estrela'] == true) {
        _desenharEstrela(canvas, p['x'], p['y'], p['tam'] * opacity, cor);
      } else {
        canvas.drawCircle(Offset(p['x'], p['y']), p['tam'] * opacity, Paint()..color = cor);
      }
    }
  }

  void _desenharEstrela(Canvas canvas, double x, double y, double tam, Color cor) {
    final path = Path();
    for (int i = 0; i < 5; i++) {
      final angle = (i * 72 - 90) * 3.14159 / 180;
      final innerAngle = ((i * 72) + 36 - 90) * 3.14159 / 180;
      
      if (i == 0) {
        path.moveTo(x + cos(angle) * tam, y + sin(angle) * tam);
      } else {
        path.lineTo(x + cos(angle) * tam, y + sin(angle) * tam);
      }
      path.lineTo(x + cos(innerAngle) * tam * 0.4, y + sin(innerAngle) * tam * 0.4);
    }
    path.close();
    canvas.drawPath(path, Paint()..color = cor);
  }

  void _desenharOndas(Canvas canvas) {
    for (var onda in ondas) {
      final x = onda['x']!;
      final y = onda['y']!;
      final w = onda['w']!;
      final h = onda['h']!;
      final fase = onda['fase'] ?? 0.0;
      
      // Onda principal
      final path = Path()
        ..moveTo(x, chaoY)
        ..lineTo(x, y + h * 0.4)
        ..cubicTo(
          x + w * 0.1, y + h * 0.1,
          x + w * 0.3, y - h * 0.05 + sin(frame * 0.1 + fase) * 3,
          x + w * 0.5, y,
        )
        ..cubicTo(
          x + w * 0.7, y + h * 0.05,
          x + w * 0.9, y + h * 0.2,
          x + w, y + h * 0.35,
        )
        ..lineTo(x + w, chaoY)
        ..close();
      
      final gradient = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          const Color(0xFF81D4FA),
          const Color(0xFF29B6F6),
          const Color(0xFF0288D1),
        ],
      );
      
      canvas.drawPath(path, Paint()..shader = gradient.createShader(Rect.fromLTWH(x, y, w, h)));
      
      // Espuma
      final foamPath = Path()
        ..moveTo(x + w * 0.15, y + h * 0.15)
        ..cubicTo(
          x + w * 0.25, y - h * 0.02,
          x + w * 0.4, y - h * 0.02,
          x + w * 0.55, y + h * 0.08,
        )
        ..cubicTo(
          x + w * 0.45, y + h * 0.15,
          x + w * 0.3, y + h * 0.18,
          x + w * 0.15, y + h * 0.15,
        )
        ..close();
      
      canvas.drawPath(foamPath, Paint()..color = Colors.white.withOpacity(0.9));
      
      // Gotas
      for (int i = 0; i < 3; i++) {
        final dropX = x + w * 0.3 + sin(frame * 0.15 + i * 1.5) * w * 0.15;
        final dropY = y - h * 0.05 + cos(frame * 0.1 + i) * h * 0.08;
        canvas.drawCircle(Offset(dropX, dropY), 3, Paint()..color = Colors.white.withOpacity(0.7));
      }
    }
  }

  void _desenharQueijos(Canvas canvas) {
    for (var queijo in queijos) {
      if (queijo['coletado'] == true) continue;
      
      final x = queijo['x']!;
      final y = queijo['y']! + sin(queijo['fase'] ?? 0) * 6;
      final tam = queijo['tam']!;
      final rot = queijo['rotacao'] ?? 0.0;
      
      canvas.save();
      canvas.translate(x + tam / 2, y + tam / 2);
      canvas.rotate(sin(rot) * 0.15);
      canvas.translate(-tam / 2, -tam / 2);
      
      // Brilho
      canvas.drawCircle(
        Offset(tam / 2, tam / 2),
        tam * 0.8,
        Paint()..color = Colors.yellow.withOpacity(0.3 + sin(frame * 0.1) * 0.1),
      );
      
      // Queijo
      final cheesePath = Path()
        ..moveTo(0, tam * 0.9)
        ..lineTo(tam * 0.1, tam * 0.2)
        ..lineTo(tam * 0.9, 0)
        ..lineTo(tam, tam * 0.8)
        ..close();
      
      canvas.drawPath(cheesePath, Paint()..color = const Color(0xFFFFD54F));
      canvas.drawPath(cheesePath, Paint()
        ..color = const Color(0xFFFF8F00)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2);
      
      // Buracos
      canvas.drawOval(
        Rect.fromCenter(center: Offset(tam * 0.35, tam * 0.5), width: tam * 0.2, height: tam * 0.15),
        Paint()..color = const Color(0xFFFFB300),
      );
      canvas.drawOval(
        Rect.fromCenter(center: Offset(tam * 0.65, tam * 0.65), width: tam * 0.15, height: tam * 0.12),
        Paint()..color = const Color(0xFFFFB300),
      );
      canvas.drawOval(
        Rect.fromCenter(center: Offset(tam * 0.5, tam * 0.3), width: tam * 0.1, height: tam * 0.08),
        Paint()..color = const Color(0xFFFFB300),
      );
      
      // Brilho
      canvas.drawCircle(
        Offset(tam * 0.8, tam * 0.15),
        tam * 0.08,
        Paint()..color = Colors.white.withOpacity(0.8),
      );
      
      canvas.restore();
    }
  }

  void _desenharRatinhoCartoon(Canvas canvas) {
    canvas.save();
    
    // Transformações para squash/stretch e rotação
    final centerX = ratoX + ratoW / 2;
    final centerY = ratoY + ratoH;
    
    canvas.translate(centerX, centerY);
    
    // Rotação durante o pulo
    if (pulando) {
      canvas.rotate(subindo ? -0.2 : 0.15);
    }
    
    // Squash/Stretch
    canvas.scale(1 / squash, squash);
    
    canvas.translate(-centerX, -centerY);
    
    final x = ratoX;
    final y = ratoY;
    final w = ratoW;
    final h = ratoH;
    
    // ========== SOMBRA ==========
    if (!pulando) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(x + w * 0.5, chaoY - 2), width: w * 0.7, height: 10),
        Paint()..color = Colors.black.withOpacity(0.15),
      );
    }
    
    // ========== RABO ==========
    final raboPath = Path()
      ..moveTo(x + w * 0.05, y + h * 0.45);
    
    final raboWave = sin(raboFase) * 15;
    final raboWave2 = sin(raboFase * 1.5) * 10;
    
    raboPath.cubicTo(
      x - w * 0.15, y + h * 0.35 + raboWave * 0.5,
      x - w * 0.25, y + h * 0.25 + raboWave,
      x - w * 0.35, y + h * 0.15 + raboWave2,
    );
    
    canvas.drawPath(
      raboPath,
      Paint()
        ..color = const Color(0xFFEEB4B4)
        ..style = PaintingStyle.stroke
        ..strokeWidth = h * 0.08
        ..strokeCap = StrokeCap.round,
    );
    
    // ========== PATAS TRASEIRAS ==========
    final pataOffset1 = sin(pataFase) * h * 0.15;
    final pataOffset2 = sin(pataFase + 3.14) * h * 0.15;
    
    if (!pulando) {
      _desenharPata(canvas, x + w * 0.12, y + h * 0.7, w * 0.12, h * 0.35, pataOffset1, -0.2 + sin(pataFase) * 0.3);
      _desenharPata(canvas, x + w * 0.22, y + h * 0.7, w * 0.11, h * 0.33, pataOffset2, -0.15 + sin(pataFase + 3.14) * 0.3);
    } else {
      _desenharPata(canvas, x + w * 0.15, y + h * 0.65, w * 0.12, h * 0.25, 0, 0.5);
      _desenharPata(canvas, x + w * 0.25, y + h * 0.68, w * 0.11, h * 0.22, 0, 0.3);
    }
    
    // ========== CORPO ==========
    final corpoPath = Path();
    
    // Corpo oval estilizado
    corpoPath.moveTo(x + w * 0.15, y + h * 0.65);
    corpoPath.cubicTo(
      x + w * 0.05, y + h * 0.45,
      x + w * 0.08, y + h * 0.25,
      x + w * 0.25, y + h * 0.20,
    );
    corpoPath.cubicTo(
      x + w * 0.45, y + h * 0.12,
      x + w * 0.65, y + h * 0.15,
      x + w * 0.75, y + h * 0.25,
    );
    corpoPath.cubicTo(
      x + w * 0.85, y + h * 0.40,
      x + w * 0.82, y + h * 0.60,
      x + w * 0.70, y + h * 0.72,
    );
    corpoPath.cubicTo(
      x + w * 0.55, y + h * 0.80,
      x + w * 0.35, y + h * 0.78,
      x + w * 0.15, y + h * 0.65,
    );
    corpoPath.close();
    
    // Gradiente do corpo
    final corpoGradient = RadialGradient(
      center: const Alignment(-0.3, -0.5),
      radius: 1.2,
      colors: [
        const Color(0xFFD0D0D0),
        const Color(0xFFB0B0B0),
        const Color(0xFF909090),
      ],
    );
    
    canvas.drawPath(corpoPath, Paint()..shader = corpoGradient.createShader(Rect.fromLTWH(x, y, w, h)));
    
    // Barriga
    final barrigaPath = Path();
    barrigaPath.moveTo(x + w * 0.25, y + h * 0.55);
    barrigaPath.cubicTo(
      x + w * 0.20, y + h * 0.40,
      x + w * 0.30, y + h * 0.30,
      x + w * 0.45, y + h * 0.32,
    );
    barrigaPath.cubicTo(
      x + w * 0.58, y + h * 0.35,
      x + w * 0.62, y + h * 0.50,
      x + w * 0.55, y + h * 0.62,
    );
    barrigaPath.cubicTo(
      x + w * 0.45, y + h * 0.68,
      x + w * 0.32, y + h * 0.65,
      x + w * 0.25, y + h * 0.55,
    );
    barrigaPath.close();
    
    canvas.drawPath(barrigaPath, Paint()..color = const Color(0xFFE8E8E8));
    
    // ========== PATAS DIANTEIRAS ==========
    if (!pulando) {
      _desenharPata(canvas, x + w * 0.55, y + h * 0.68, w * 0.10, h * 0.32, pataOffset2 * 0.7, -0.1 + sin(pataFase + 1.57) * 0.25);
      _desenharPata(canvas, x + w * 0.65, y + h * 0.65, w * 0.09, h * 0.35, pataOffset1 * 0.7, -0.05 + sin(pataFase + 4.71) * 0.25);
    } else {
      _desenharPata(canvas, x + w * 0.58, y + h * 0.55, w * 0.10, h * 0.25, 0, -0.6);
      _desenharPata(canvas, x + w * 0.68, y + h * 0.50, w * 0.09, h * 0.28, 0, -0.8);
    }
    
    // ========== CABEÇA ==========
    final headX = x + w * 0.62;
    final headY = y - h * 0.05;
    final headW = w * 0.50;
    final headH = h * 0.55;
    
    // Orelhas (atrás da cabeça)
    _desenharOrelha(canvas, headX - headW * 0.1, headY - headH * 0.25, headW * 0.35, headH * 0.45, -0.3);
    _desenharOrelha(canvas, headX + headW * 0.35, headY - headH * 0.35, headW * 0.35, headH * 0.45, 0.3);
    
    // Cabeça principal
    final headPath = Path();
    headPath.moveTo(headX, headY + headH * 0.5);
    headPath.cubicTo(
      headX - headW * 0.1, headY + headH * 0.2,
      headX, headY - headH * 0.05,
      headX + headW * 0.4, headY,
    );
    headPath.cubicTo(
      headX + headW * 0.8, headY + headH * 0.05,
      headX + headW * 0.95, headY + headH * 0.35,
      headX + headW * 0.85, headY + headH * 0.6,
    );
    headPath.cubicTo(
      headX + headW * 0.7, headY + headH * 0.85,
      headX + headW * 0.3, headY + headH * 0.8,
      headX, headY + headH * 0.5,
    );
    headPath.close();
    
    final headGradient = RadialGradient(
      center: const Alignment(-0.2, -0.4),
      radius: 1.0,
      colors: [
        const Color(0xFFD8D8D8),
        const Color(0xFFC0C0C0),
        const Color(0xFFA8A8A8),
      ],
    );
    
    canvas.drawPath(headPath, Paint()..shader = headGradient.createShader(Rect.fromLTWH(headX, headY, headW, headH)));
    
    // Focinho
    final snoutX = headX + headW * 0.75;
    final snoutY = headY + headH * 0.45;
    
    final snoutPath = Path();
    snoutPath.moveTo(snoutX - headW * 0.2, snoutY);
    snoutPath.cubicTo(
      snoutX - headW * 0.1, snoutY - headH * 0.15,
      snoutX + headW * 0.15, snoutY - headH * 0.12,
      snoutX + headW * 0.2, snoutY + headH * 0.05,
    );
    snoutPath.cubicTo(
      snoutX + headW * 0.15, snoutY + headH * 0.2,
      snoutX - headW * 0.05, snoutY + headH * 0.18,
      snoutX - headW * 0.2, snoutY,
    );
    snoutPath.close();
    
    canvas.drawPath(snoutPath, Paint()..color = const Color(0xFFE0E0E0));
    
    // Nariz
    final noseX = headX + headW * 0.95;
    final noseY = headY + headH * 0.42;
    
    canvas.drawOval(
      Rect.fromCenter(center: Offset(noseX, noseY), width: headW * 0.18, height: headH * 0.15),
      Paint()..color = const Color(0xFFFF6B6B),
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(noseX - headW * 0.02, noseY - headH * 0.02), width: headW * 0.06, height: headH * 0.05),
      Paint()..color = Colors.white.withOpacity(0.5),
    );
    
    // Olho
    final eyeX = headX + headW * 0.35;
    final eyeY = headY + headH * 0.28;
    final eyeW = headW * 0.28;
    final eyeH = headH * 0.32;
    
    // Fundo do olho
    canvas.drawOval(
      Rect.fromCenter(center: Offset(eyeX, eyeY), width: eyeW, height: eyeH),
      Paint()..color = Colors.white,
    );
    
    // Íris/Pupila
    final pupilOffset = sin(olhoFase) * eyeW * 0.08;
    canvas.drawOval(
      Rect.fromCenter(center: Offset(eyeX + eyeW * 0.1 + pupilOffset, eyeY), width: eyeW * 0.55, height: eyeH * 0.7),
      Paint()..color = const Color(0xFF2C2C2C),
    );
    
    // Brilho do olho
    canvas.drawOval(
      Rect.fromCenter(center: Offset(eyeX + eyeW * 0.15, eyeY - eyeH * 0.15), width: eyeW * 0.2, height: eyeH * 0.2),
      Paint()..color = Colors.white,
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(eyeX + eyeW * 0.25, eyeY + eyeH * 0.1), width: eyeW * 0.1, height: eyeH * 0.1),
      Paint()..color = Colors.white.withOpacity(0.5),
    );
    
    // Sobrancelha
    final browPath = Path()
      ..moveTo(eyeX - eyeW * 0.4, eyeY - eyeH * 0.55)
      ..quadraticBezierTo(eyeX, eyeY - eyeH * 0.75, eyeX + eyeW * 0.5, eyeY - eyeH * 0.5);
    
    canvas.drawPath(
      browPath,
      Paint()
        ..color = const Color(0xFF707070)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
    
    // Boca
    final mouthX = headX + headW * 0.65;
    final mouthY = headY + headH * 0.65;
    
    if (bocaAberta > 0.3) {
      // Boca aberta (sorrindo ou ofegante)
      final mouthPath = Path()
        ..moveTo(mouthX - headW * 0.12, mouthY)
        ..quadraticBezierTo(
          mouthX, mouthY + headH * 0.15 * bocaAberta,
          mouthX + headW * 0.15, mouthY - headH * 0.02,
        );
      
      canvas.drawPath(
        mouthPath,
        Paint()
          ..color = const Color(0xFF505050)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..strokeCap = StrokeCap.round,
      );
      
      // Língua
      if (bocaAberta > 0.5) {
        canvas.drawOval(
          Rect.fromCenter(center: Offset(mouthX, mouthY + headH * 0.08), width: headW * 0.12, height: headH * 0.08),
          Paint()..color = const Color(0xFFFF8A80),
        );
      }
    } else {
      // Boca fechada
      final mouthPath = Path()
        ..moveTo(mouthX - headW * 0.08, mouthY)
        ..quadraticBezierTo(mouthX, mouthY + headH * 0.05, mouthX + headW * 0.1, mouthY - headH * 0.02);
      
      canvas.drawPath(
        mouthPath,
        Paint()
          ..color = const Color(0xFF505050)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round,
      );
    }
    
    // Bigodes
    final whiskerX = headX + headW * 0.85;
    final whiskerY = headY + headH * 0.52;
    
    for (int i = 0; i < 3; i++) {
      final angle = -0.25 + i * 0.25 + sin(raboFase * 2 + i) * 0.05;
      final length = headW * 0.45;
      
      canvas.drawLine(
        Offset(whiskerX, whiskerY + i * headH * 0.08),
        Offset(whiskerX + cos(angle) * length, whiskerY + i * headH * 0.08 + sin(angle) * length * 0.3),
        Paint()
          ..color = const Color(0xFF606060)
          ..strokeWidth = 1.5
          ..strokeCap = StrokeCap.round,
      );
    }
    
    // Bochechas rosadas
    canvas.drawOval(
      Rect.fromCenter(center: Offset(headX + headW * 0.18, headY + headH * 0.55), width: headW * 0.18, height: headH * 0.12),
      Paint()..color = const Color(0xFFFFB6C1).withOpacity(0.4),
    );
    
    canvas.restore();
  }

  void _desenharPata(Canvas canvas, double x, double y, double w, double h, double offset, double angle) {
    canvas.save();
    canvas.translate(x + w / 2, y);
    canvas.rotate(angle);
    canvas.translate(-w / 2, 0);
    
    // Perna
    final legPath = Path()
      ..moveTo(0, 0)
      ..cubicTo(w * 0.1, h * 0.3, w * 0.15, h * 0.6, w * 0.2, h * 0.85)
      ..lineTo(w * 0.8, h * 0.85)
      ..cubicTo(w * 0.85, h * 0.6, w * 0.9, h * 0.3, w, 0)
      ..close();
    
    canvas.drawPath(legPath, Paint()..color = const Color(0xFFA8A8A8));
    
    // Patinha
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.5, h * 0.92), width: w * 1.1, height: h * 0.2),
      Paint()..color = const Color(0xFFEEB4B4),
    );
    
    canvas.restore();
  }

  void _desenharOrelha(Canvas canvas, double x, double y, double w, double h, double angle) {
    canvas.save();
    canvas.translate(x + w / 2, y + h);
    canvas.rotate(angle);
    canvas.translate(-w / 2, -h);
    
    // Orelha externa
    final earPath = Path();
    earPath.moveTo(w * 0.5, h);
    earPath.cubicTo(
      w * 0.1, h * 0.8,
      w * 0.0, h * 0.4,
      w * 0.3, h * 0.05,
    );
    earPath.cubicTo(
      w * 0.5, -h * 0.05,
      w * 0.7, h * 0.0,
      w * 0.8, h * 0.15,
    );
    earPath.cubicTo(
      w * 1.0, h * 0.5,
      w * 0.9, h * 0.8,
      w * 0.5, h,
    );
    earPath.close();
    
    canvas.drawPath(earPath, Paint()..color = const Color(0xFFB8B8B8));
    
    // Orelha interna
    final innerEarPath = Path();
    innerEarPath.moveTo(w * 0.5, h * 0.85);
    innerEarPath.cubicTo(
      w * 0.25, h * 0.7,
      w * 0.2, h * 0.4,
      w * 0.35, h * 0.2,
    );
    innerEarPath.cubicTo(
      w * 0.5, h * 0.1,
      w * 0.65, h * 0.15,
      w * 0.7, h * 0.25,
    );
    innerEarPath.cubicTo(
      w * 0.8, h * 0.5,
      w * 0.75, h * 0.7,
      w * 0.5, h * 0.85,
    );
    innerEarPath.close();
    
    canvas.drawPath(innerEarPath, Paint()..color = const Color(0xFFFFB6C1));
    
    canvas.restore();
  }

  void _desenharHUD(Canvas canvas, Size size) {
    // Fundo do HUD
    final hudRect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(15, 10, 200, 65),
      const Radius.circular(15),
    );
    canvas.drawRRect(hudRect, Paint()..color = Colors.black.withOpacity(0.5));
    
    // Textos
    _desenharTexto(canvas, '🏃 $pontos', const Offset(30, 32), 24, Colors.white, FontWeight.bold);
    _desenharTexto(canvas, '🧀 $queijosColetados', const Offset(30, 58), 20, const Color(0xFFFFD700), FontWeight.bold);
    _desenharTexto(canvas, '🏆 $recorde', Offset(size.width - 25, 32), 16, Colors.white70, FontWeight.normal, TextAlign.right);
  }

  void _desenharIndicadorPulos(Canvas canvas) {
    final x = ratoX + ratoW / 2 - 20;
    final y = ratoY - 30;
    
    for (int i = 0; i < 2; i++) {
      final ativo = pulos <= i;
      canvas.drawCircle(
        Offset(x + i * 22, y),
        8,
        Paint()..color = ativo ? Colors.white : Colors.white24,
      );
      if (ativo) {
        canvas.drawCircle(
          Offset(x + i * 22, y),
          8,
          Paint()
            ..color = Colors.white.withOpacity(0.5)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
      }
    }
  }

  void _desenharInstrucao(Canvas canvas, Size size) {
    final rect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(size.width / 2, size.height * 0.72), width: 380, height: 35),
      const Radius.circular(20),
    );
    canvas.drawRRect(rect, Paint()..color = Colors.black.withOpacity(0.4));
    _desenharTexto(canvas, '👆 TOQUE = PULAR  |  👆👆 = PULO DUPLO', Offset(size.width / 2, size.height * 0.72), 14, Colors.white, FontWeight.normal, TextAlign.center);
  }

  void _desenharMenu(Canvas canvas, Size size) {
    // Overlay
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), Paint()..color = Colors.black.withOpacity(0.5));
    
    // Caixa do menu
    final menuRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(size.width / 2, size.height / 2), width: size.width * 0.7, height: size.height * 0.7),
      const Radius.circular(25),
    );
    
    final menuGradient = const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF1A237E), Color(0xFF283593), Color(0xFF3949AB)],
    );
    
    canvas.drawRRect(menuRect, Paint()..shader = menuGradient.createShader(menuRect.outerRect));
    canvas.drawRRect(menuRect, Paint()
      ..color = const Color(0xFFFFD700)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4);
    
    // Textos
    _desenharTexto(canvas, '🐭', Offset(size.width / 2 - 120, size.height / 2 - 20), 80, Colors.white, FontWeight.normal, TextAlign.center);
    _desenharTexto(canvas, 'RATINHO', Offset(size.width / 2 + 50, size.height / 2 - 50), 45, const Color(0xFFFFD700), FontWeight.bold, TextAlign.center);
    _desenharTexto(canvas, 'SURFISTA', Offset(size.width / 2 + 50, size.height / 2), 35, Colors.white, FontWeight.w300, TextAlign.center);
    _desenharTexto(canvas, '🌊 🧀 🌊', Offset(size.width / 2 + 50, size.height / 2 + 40), 25, Colors.white, FontWeight.normal, TextAlign.center);
    
    // Botão
    final btnRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(size.width / 2, size.height / 2 + 100), width: 180, height: 50),
      const Radius.circular(25),
    );
    canvas.drawRRect(btnRect, Paint()..color = const Color(0xFFFF9800));
    _desenharTexto(canvas, '▶ JOGAR', Offset(size.width / 2, size.height / 2 + 102), 24, Colors.white, FontWeight.bold, TextAlign.center);
    
    // Instruções
    _desenharTexto(canvas, '👆 Toque = Pular | 2x = Duplo', Offset(size.width / 2, size.height / 2 + 145), 14, Colors.white70, FontWeight.normal, TextAlign.center);
    
    if (recorde > 0) {
      _desenharTexto(canvas, '🏆 $recorde  |  🧀 $recordeQueijos', Offset(size.width / 2, size.height / 2 + 170), 14, Colors.white60, FontWeight.normal, TextAlign.center);
    }
  }

  void _desenharGameOver(Canvas canvas, Size size) {
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), Paint()..color = const Color(0xDD000000));
    
    final menuRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(size.width / 2, size.height / 2), width: size.width * 0.6, height: size.height * 0.65),
      const Radius.circular(25),
    );
    
    final menuGradient = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xFF8B0000), Color(0xFF5D0000)],
    );
    
    canvas.drawRRect(menuRect, Paint()..shader = menuGradient.createShader(menuRect.outerRect));
    canvas.drawRRect(menuRect, Paint()
      ..color = Colors.red
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3);
    
    _desenharTexto(canvas, '💀 GAME OVER', Offset(size.width / 2, size.height / 2 - 80), 40, Colors.white, FontWeight.bold, TextAlign.center);
    
    if (pontos >= recorde && pontos > 0) {
      _desenharTexto(canvas, '⭐ NOVO RECORDE! ⭐', Offset(size.width / 2, size.height / 2 - 35), 20, const Color(0xFFFFD700), FontWeight.bold, TextAlign.center);
    }
    
    _desenharTexto(canvas, '🏃 $pontos', Offset(size.width / 2 - 50, size.height / 2 + 15), 28, Colors.white, FontWeight.bold, TextAlign.center);
    _desenharTexto(canvas, '🧀 $queijosColetados', Offset(size.width / 2 + 50, size.height / 2 + 15), 28, const Color(0xFFFFD700), FontWeight.bold, TextAlign.center);
    
    final btnRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(size.width / 2, size.height / 2 + 80), width: 220, height: 50),
      const Radius.circular(25),
    );
    canvas.drawRRect(btnRect, Paint()..color = const Color(0xFF4CAF50));
    _desenharTexto(canvas, '🔄 JOGAR DE NOVO', Offset(size.width / 2, size.height / 2 + 82), 20, Colors.white, FontWeight.bold, TextAlign.center);
  }

  void _desenharTexto(Canvas canvas, String texto, Offset pos, double tamanho, Color cor, FontWeight peso, [TextAlign alinhamento = TextAlign.left]) {
    final textPainter = TextPainter(
      text: TextSpan(
        text: texto,
        style: TextStyle(color: cor, fontSize: tamanho, fontWeight: peso),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    
    double x = pos.dx;
    if (alinhamento == TextAlign.center) x -= textPainter.width / 2;
    if (alinhamento == TextAlign.right) x -= textPainter.width;
    
    textPainter.paint(canvas, Offset(x, pos.dy - textPainter.height / 2));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}