import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() {
  runApp(const SnakeApp());
}

/// Paleta de colores personalizable para la serpiente.
class SnakeThemeOption {
  const SnakeThemeOption({
    required this.nombre,
    required this.cabeza,
    required this.cuerpo,
    required this.borde,
  });

  final String nombre;
  final Color cabeza;
  final Color cuerpo;
  final Color borde;
}

const List<SnakeThemeOption> kSnakeThemes = [
  SnakeThemeOption(
    nombre: 'Verde',
    cabeza: Colors.lightGreenAccent,
    cuerpo: Colors.green,
    borde: Color(0xFF1B5E20),
  ),
  SnakeThemeOption(
    nombre: 'Azul',
    cabeza: Colors.cyanAccent,
    cuerpo: Colors.blue,
    borde: Color(0xFF0D47A1),
  ),
  SnakeThemeOption(
    nombre: 'Morado',
    cabeza: Colors.purpleAccent,
    cuerpo: Colors.deepPurple,
    borde: Color(0xFF4A148C),
  ),
  SnakeThemeOption(
    nombre: 'Naranja',
    cabeza: Colors.amberAccent,
    cuerpo: Colors.deepOrange,
    borde: Color(0xFFBF360C),
  ),
];

/// Opciones de multiplicador de velocidad (hasta x3).
const List<double> kMultiplicadoresVelocidad = [1.0, 1.5, 2.0, 2.5, 3.0];

/// Registro de una partida para la tabla de récords (Top 5).
class RecordPartida {
  const RecordPartida({
    required this.puntos,
    required this.multiplicador,
    required this.nivel,
  });

  final int puntos;
  final double multiplicador;
  final int nivel;
}

String formatearMultiplicador(double mult) {
  return mult == mult.roundToDouble() ? 'x${mult.toInt()}' : 'x$mult';
}

/// Aplicación principal del videojuego Snake.
class SnakeApp extends StatelessWidget {
  const SnakeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Snake Evolution',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true).copyWith(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.green,
          brightness: Brightness.dark,
        ),
      ),
      home: const SnakePage(),
    );
  }
}

/// Pantalla principal del videojuego Snake.
class SnakePage extends StatefulWidget {
  const SnakePage({super.key});

  @override
  State<SnakePage> createState() => _SnakePageState();
}

class _SnakePageState extends State<SnakePage>
    with SingleTickerProviderStateMixin {
  // Tamaño del tablero (20x20 casillas)
  final int filas = 20;
  final int columnas = 20;

  // Posiciones de la serpiente (el índice 0 es la cabeza)
  List<Offset> serpiente = [
    const Offset(10, 10),
    const Offset(9, 10),
    const Offset(8, 10),
  ];

  // Posición de la comida
  Offset comida = const Offset(15, 10);

  // Dirección actual y próxima dirección solicitada
  Offset direccion = const Offset(1, 0);
  Offset proximaDireccion = const Offset(1, 0);

  // Puntuación, tabla de récords (Top 5) y comidas acumuladas
  int puntos = 0;
  int comidasComidas = 0;
  final List<RecordPartida> tablaRecords = [];

  // Multiplicador de velocidad elegido antes de iniciar o al reintentar (1x..3x)
  double multiplicadorVelocidad = 1.0;

  // Estados del juego
  bool enBienvenida = true;
  bool pausado = false;
  bool terminado = false;

  // Personalización del color de la serpiente
  int indiceTema = 0;

  // Temporizador para el movimiento automático
  Timer? temporizador;

  // Animación de pulso para la comida y detalles visuales dinámicos
  late final AnimationController _pulsoController;

  // Generador de números aleatorios
  final Random random = Random();

  // Foco para capturar teclas de dirección y WASD
  final FocusNode _focusNode = FocusNode();

  // Duración actual del intervalo combinando velocidad base progresiva y multiplicador
  int get _intervaloMs {
    final int nivelProgresivo = comidasComidas ~/ 5;
    final int baseMs = max(100, 250 - nivelProgresivo * 25);
    return max(45, (baseMs / multiplicadorVelocidad).round());
  }

  int get _nivelVelocidad => (comidasComidas ~/ 5) + 1;

  int get _mejorPuntuacion =>
      tablaRecords.isEmpty ? 0 : tablaRecords.first.puntos;

  SnakeThemeOption get _temaActual => kSnakeThemes[indiceTema];

  @override
  void initState() {
    super.initState();
    _pulsoController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    temporizador?.cancel();
    _pulsoController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  /// Registra el puntaje en el Top 5 ordenado de mayor a menor.
  void _registrarRecord() {
    if (puntos <= 0) return;

    tablaRecords.add(
      RecordPartida(
        puntos: puntos,
        multiplicador: multiplicadorVelocidad,
        nivel: _nivelVelocidad,
      ),
    );
    tablaRecords.sort((a, b) => b.puntos.compareTo(a.puntos));
    if (tablaRecords.length > 5) {
      tablaRecords.removeRange(5, tablaRecords.length);
    }
  }

  /// Inicia o reinicia el temporizador con la velocidad actual.
  void iniciarTemporizador() {
    temporizador?.cancel();
    if (enBienvenida || pausado || terminado) return;

    temporizador = Timer.periodic(
      Duration(milliseconds: _intervaloMs),
      (_) => moverSerpiente(),
    );
  }

  /// Comienza la partida desde la pantalla de bienvenida.
  void comenzarJuego() {
    setState(() {
      enBienvenida = false;
      pausado = false;
      terminado = false;
    });
    _focusNode.requestFocus();
    iniciarTemporizador();
  }

  /// Alterna el estado de pausa durante la partida.
  void alternarPausa() {
    if (enBienvenida || terminado) return;

    setState(() {
      pausado = !pausado;
    });

    if (pausado) {
      temporizador?.cancel();
    } else {
      _focusNode.requestFocus();
      iniciarTemporizador();
    }
  }

  /// Cambia la dirección evitando girar 180 grados directamente hacia atrás.
  void cambiarDireccion(Offset nuevaDireccion) {
    if (enBienvenida || pausado || terminado) return;

    if (nuevaDireccion.dx == -direccion.dx &&
        nuevaDireccion.dy == -direccion.dy) {
      return;
    }

    proximaDireccion = nuevaDireccion;
  }

  /// Ejecuta un paso de movimiento de la serpiente.
  void moverSerpiente() {
    if (enBienvenida || pausado || terminado) return;

    direccion = proximaDireccion;

    final Offset cabeza = serpiente.first;
    final Offset nuevaCabeza = Offset(
      cabeza.dx + direccion.dx,
      cabeza.dy + direccion.dy,
    );

    final bool comio = nuevaCabeza == comida;

    // Detectar choque contra las paredes
    final bool chocoPared =
        nuevaCabeza.dx < 0 ||
        nuevaCabeza.dx >= columnas ||
        nuevaCabeza.dy < 0 ||
        nuevaCabeza.dy >= filas;

    // Detectar choque contra el cuerpo (si no come, la cola se libera)
    final List<Offset> cuerpoARevisar = comio
        ? serpiente
        : serpiente.take(serpiente.length - 1).toList();
    final bool chocoCuerpo = cuerpoARevisar.contains(nuevaCabeza);

    if (chocoPared || chocoCuerpo) {
      temporizador?.cancel();
      setState(() {
        terminado = true;
        _registrarRecord();
      });
      return;
    }

    final int intervaloAnterior = _intervaloMs;

    setState(() {
      serpiente.insert(0, nuevaCabeza);

      if (comio) {
        puntos += 10;
        comidasComidas += 1;
        generarComida();
      } else {
        serpiente.removeLast();
      }
    });

    // Velocidad progresiva: si cambió el intervalo cada 5 comidas, reinicia el Timer
    if (comio && _intervaloMs != intervaloAnterior) {
      iniciarTemporizador();
    }
  }

  /// Genera comida en una casilla aleatoria libre.
  void generarComida() {
    if (serpiente.length >= filas * columnas) return;

    Offset nuevaComida;
    do {
      nuevaComida = Offset(
        random.nextInt(columnas).toDouble(),
        random.nextInt(filas).toDouble(),
      );
    } while (serpiente.contains(nuevaComida));

    comida = nuevaComida;
  }

  /// Reinicia la partida usando la velocidad seleccionada al morir.
  void reiniciarJuego() {
    temporizador?.cancel();

    setState(() {
      serpiente = [
        const Offset(10, 10),
        const Offset(9, 10),
        const Offset(8, 10),
      ];
      direccion = const Offset(1, 0);
      proximaDireccion = const Offset(1, 0);
      comida = const Offset(15, 10);
      puntos = 0;
      comidasComidas = 0;
      pausado = false;
      terminado = false;
    });

    _focusNode.requestFocus();
    iniciarTemporizador();
  }

  /// Maneja eventos de teclado (flechas, WASD y barra espaciadora para pausa).
  KeyEventResult _manejarTecla(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;

    final LogicalKeyboardKey key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowUp || key == LogicalKeyboardKey.keyW) {
      cambiarDireccion(const Offset(0, -1));
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowDown || key == LogicalKeyboardKey.keyS) {
      cambiarDireccion(const Offset(0, 1));
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowLeft || key == LogicalKeyboardKey.keyA) {
      cambiarDireccion(const Offset(-1, 0));
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowRight || key == LogicalKeyboardKey.keyD) {
      cambiarDireccion(const Offset(1, 0));
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.space) {
      if (enBienvenida) {
        comenzarJuego();
      } else if (terminado) {
        reiniciarJuego();
      } else {
        alternarPausa();
      }
      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }

  /// Abre el apartado de la tabla de récords (Top 5).
  void _mostrarTablaRecords() {
    final bool estabaJugando = !enBienvenida && !pausado && !terminado;
    if (estabaJugando) {
      alternarPausa();
    }

    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF141B14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: Colors.green.shade700, width: 1.5),
        ),
        title: const Row(
          children: [
            Icon(Icons.emoji_events_rounded, color: Colors.amberAccent),
            SizedBox(width: 10),
            Text('Tabla de Récords (Top 5)'),
          ],
        ),
        content: SizedBox(
          width: 340,
          child: tablaRecords.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Text(
                    'Aún no hay récords registrados.\n¡Completa una partida para aparecer aquí!',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey.shade400),
                  ),
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(tablaRecords.length, (i) {
                    final rec = tablaRecords[i];
                    final Color colorPuesto = switch (i) {
                      0 => Colors.amberAccent,
                      1 => Colors.grey.shade300,
                      2 => Colors.orangeAccent,
                      _ => Colors.greenAccent,
                    };
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade900,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: i == 0
                              ? Colors.amber.withValues(alpha: 0.6)
                              : Colors.grey.shade800,
                        ),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 14,
                            backgroundColor: colorPuesto.withValues(alpha: 0.2),
                            child: Text(
                              '#${i + 1}',
                              style: TextStyle(
                                color: colorPuesto,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              '${rec.puntos} pts',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.green.shade900,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              '${formatearMultiplicador(rec.multiplicador)} · Nv.${rec.nivel}',
                              style: TextStyle(
                                color: Colors.greenAccent.shade100,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }

  /// Selector reutilizable de velocidad (solo visible en bienvenida y al morir).
  Widget construirSelectorVelocidad({bool compacto = false}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Velocidad (${formatearMultiplicador(multiplicadorVelocidad)})',
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: Colors.white,
            fontSize: compacto ? 13 : 15,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: compacto ? 6 : 8,
          runSpacing: 6,
          alignment: WrapAlignment.center,
          children: kMultiplicadoresVelocidad.map((mult) {
            final seleccionado = multiplicadorVelocidad == mult;
            return ChoiceChip(
              label: Text(
                formatearMultiplicador(mult),
                style: TextStyle(
                  fontSize: compacto ? 12 : 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
              selected: seleccionado,
              selectedColor: Colors.green.shade700,
              visualDensity:
                  compacto ? VisualDensity.compact : VisualDensity.standard,
              onSelected: (_) =>
                  setState(() => multiplicadorVelocidad = mult),
            );
          }).toList(),
        ),
      ],
    );
  }

  /// Construye la pantalla de bienvenida.
  Widget construirBienvenida() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 430),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF182418), Color(0xFF0E130E)],
            ),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: Colors.green.shade700, width: 2),
            boxShadow: [
              BoxShadow(
                color: Colors.green.withValues(alpha: 0.2),
                blurRadius: 20,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.videogame_asset_rounded,
                size: 64,
                color: _temaActual.cabeza,
              ),
              const SizedBox(height: 10),
              const Text(
                'Snake Evolution',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Recoge manzanas, crece y evita chocar.\nCada 5 comidas aumenta la velocidad.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey.shade300, fontSize: 14),
              ),
              const SizedBox(height: 18),
              const Text(
                'Color de la serpiente',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: List.generate(kSnakeThemes.length, (i) {
                  final tema = kSnakeThemes[i];
                  return ChoiceChip(
                    label: Text(tema.nombre),
                    selected: i == indiceTema,
                    avatar: CircleAvatar(backgroundColor: tema.cabeza),
                    onSelected: (_) => setState(() => indiceTema = i),
                  );
                }),
              ),
              const SizedBox(height: 18),
              construirSelectorVelocidad(),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: comenzarJuego,
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text(
                    'Comenzar',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green.shade700,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _mostrarTablaRecords,
                  icon: const Icon(
                    Icons.emoji_events_rounded,
                    color: Colors.amberAccent,
                  ),
                  label: const Text('Tabla de Récords (Top 5)'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: BorderSide(color: Colors.green.shade700),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Construye la barra superior de puntuación, récord y velocidad activa.
  Widget construirMarcador() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF131A13),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.green.shade900, width: 1.5),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _ChipMarcador(
            etiqueta: 'Puntos',
            valor: '$puntos',
            color: Colors.white,
          ),
          _ChipMarcador(
            etiqueta: 'Récord',
            valor: '$_mejorPuntuacion',
            color: Colors.amberAccent,
          ),
          _ChipMarcador(
            etiqueta: 'Velocidad',
            valor:
                '${formatearMultiplicador(multiplicadorVelocidad)} · Nv.$_nivelVelocidad',
            color: _temaActual.cabeza,
          ),
        ],
      ),
    );
  }

  /// Construye la cabeza de la serpiente con ojos orientados hacia la dirección actual.
  Widget _construirCabezaSerpiente() {
    Alignment alineacionOjos;
    Axis ejeOjos;
    if (direccion == const Offset(1, 0)) {
      alineacionOjos = Alignment.centerRight;
      ejeOjos = Axis.vertical;
    } else if (direccion == const Offset(-1, 0)) {
      alineacionOjos = Alignment.centerLeft;
      ejeOjos = Axis.vertical;
    } else if (direccion == const Offset(0, -1)) {
      alineacionOjos = Alignment.topCenter;
      ejeOjos = Axis.horizontal;
    } else {
      alineacionOjos = Alignment.bottomCenter;
      ejeOjos = Axis.horizontal;
    }

    const Widget ojo = DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.black,
        shape: BoxShape.circle,
      ),
      child: SizedBox(width: 3.5, height: 3.5),
    );

    return Container(
      margin: const EdgeInsets.all(0.8),
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: _temaActual.cabeza,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: _temaActual.borde, width: 1),
        boxShadow: [
          BoxShadow(
            color: _temaActual.cabeza.withValues(alpha: 0.45),
            blurRadius: 4,
          ),
        ],
      ),
      child: Align(
        alignment: alineacionOjos,
        child: Flex(
          direction: ejeOjos,
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          mainAxisSize: MainAxisSize.max,
          children: const [ojo, ojo],
        ),
      ),
    );
  }

  /// Construye el tablero de 20x20 casillas con diseño dinámico y overlays.
  Widget construirTablero() {
    return GestureDetector(
      onVerticalDragUpdate: (details) {
        if (details.delta.dy < -4) {
          cambiarDireccion(const Offset(0, -1));
        } else if (details.delta.dy > 4) {
          cambiarDireccion(const Offset(0, 1));
        }
      },
      onHorizontalDragUpdate: (details) {
        if (details.delta.dx < -4) {
          cambiarDireccion(const Offset(-1, 0));
        } else if (details.delta.dx > 4) {
          cambiarDireccion(const Offset(1, 0));
        }
      },
      child: AspectRatio(
        aspectRatio: 1,
        child: Stack(
          children: [
            Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: const Color(0xFF0A0F0A),
                border: Border.all(color: Colors.green.shade700, width: 2.5),
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.green.withValues(alpha: 0.18),
                    blurRadius: 16,
                    spreadRadius: 1,
                  ),
                ],
              ),
              child: GridView.builder(
                physics: const NeverScrollableScrollPhysics(),
                itemCount: filas * columnas,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columnas,
                ),
                itemBuilder: (context, index) {
                  final int fila = index ~/ columnas;
                  final int columna = index % columnas;
                  final Offset posicion = Offset(
                    columna.toDouble(),
                    fila.toDouble(),
                  );

                  final bool celdaOscura = (fila + columna).isEven;
                  final Color fondoCelda = celdaOscura
                      ? const Color(0xFF141B14)
                      : const Color(0xFF192219);

                  if (serpiente.first == posicion) {
                    return _construirCabezaSerpiente();
                  }

                  final int indiceSegmento = serpiente.indexOf(posicion);
                  if (indiceSegmento > 0) {
                    final bool esCola = indiceSegmento == serpiente.length - 1;
                    return Container(
                      margin: EdgeInsets.all(esCola ? 2.2 : 1.2),
                      decoration: BoxDecoration(
                        color: _temaActual.cuerpo,
                        borderRadius: BorderRadius.circular(esCola ? 6 : 4),
                        border: Border.all(
                          color: _temaActual.borde.withValues(alpha: 0.7),
                          width: 0.8,
                        ),
                      ),
                    );
                  }

                  if (comida == posicion) {
                    return Container(
                      decoration: BoxDecoration(
                        color: fondoCelda,
                        borderRadius: BorderRadius.circular(2),
                      ),
                      child: ScaleTransition(
                        scale: Tween<double>(begin: 0.85, end: 1.12)
                            .animate(_pulsoController),
                        child: const Center(
                          child: Icon(
                            Icons.apple_rounded,
                            color: Colors.redAccent,
                            size: 16,
                          ),
                        ),
                      ),
                    );
                  }

                  return Container(
                    margin: const EdgeInsets.all(0.5),
                    decoration: BoxDecoration(
                      color: fondoCelda,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  );
                },
              ),
            ),
            if (pausado && !terminado)
              Container(
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Center(
                  child: Text(
                    'PAUSA',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 4,
                    ),
                  ),
                ),
              ),
            if (terminado)
              Container(
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.82),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          '¡GAME OVER!',
                          style: TextStyle(
                            color: Colors.redAccent,
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Puntuación: $puntos',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 14),
                        construirSelectorVelocidad(compacto: true),
                        const SizedBox(height: 16),
                        Wrap(
                          spacing: 10,
                          runSpacing: 8,
                          alignment: WrapAlignment.center,
                          children: [
                            ElevatedButton.icon(
                              onPressed: reiniciarJuego,
                              icon: const Icon(Icons.refresh),
                              label: const Text('Jugar nuevamente'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.green.shade700,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                              ),
                            ),
                            OutlinedButton.icon(
                              onPressed: _mostrarTablaRecords,
                              icon: const Icon(
                                Icons.emoji_events_rounded,
                                color: Colors.amberAccent,
                              ),
                              label: const Text('Top 5'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.white,
                                side: BorderSide(color: Colors.green.shade700),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// Crea un botón de dirección más grande, detallado y con bordes de separación.
  Widget botonDireccion(
    IconData icono,
    Offset nuevaDireccion,
    String etiqueta,
  ) {
    final bool deshabilitado = terminado || pausado;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: deshabilitado ? null : () => cambiarDireccion(nuevaDireccion),
        borderRadius: BorderRadius.circular(14),
        child: Ink(
          width: 68,
          height: 54,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: deshabilitado
                  ? [Colors.grey.shade800, Colors.grey.shade900]
                  : [Colors.green.shade600, Colors.green.shade800],
            ),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: deshabilitado
                  ? Colors.grey.shade700
                  : Colors.lightGreenAccent.withValues(alpha: 0.65),
              width: 2,
            ),
            boxShadow: deshabilitado
                ? null
                : [
                    BoxShadow(
                      color: Colors.green.withValues(alpha: 0.3),
                      blurRadius: 6,
                      offset: const Offset(0, 3),
                    ),
                  ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icono, color: Colors.white, size: 28),
              Text(
                etiqueta,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 9,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Construye los controles direccionales con bordes y separación clara.
  Widget construirControles() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF101610),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.green.shade900, width: 1.5),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          botonDireccion(Icons.keyboard_arrow_up, const Offset(0, -1), 'ARRIBA'),
          const SizedBox(height: 8),
          Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              botonDireccion(
                Icons.keyboard_arrow_left,
                const Offset(-1, 0),
                'IZQ',
              ),
              const SizedBox(width: 14),
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.grey.shade900,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.green.shade800, width: 1.5),
                ),
                child: Icon(
                  Icons.gamepad_rounded,
                  color: Colors.green.shade400,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              botonDireccion(
                Icons.keyboard_arrow_right,
                const Offset(1, 0),
                'DER',
              ),
            ],
          ),
          const SizedBox(height: 8),
          botonDireccion(
            Icons.keyboard_arrow_down,
            const Offset(0, 1),
            'ABAJO',
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: _manejarTecla,
      child: Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          title: const Text('Snake Game'),
          backgroundColor: Colors.green.shade800,
          foregroundColor: Colors.white,
          actions: [
            IconButton(
              tooltip: 'Tabla de Récords (Top 5)',
              onPressed: _mostrarTablaRecords,
              icon: const Icon(Icons.emoji_events_rounded),
            ),
            if (!enBienvenida && !terminado)
              IconButton(
                tooltip: pausado ? 'Reanudar' : 'Pausar',
                onPressed: alternarPausa,
                icon: Icon(pausado ? Icons.play_arrow : Icons.pause),
              ),
          ],
        ),
        body: enBienvenida
            ? construirBienvenida()
            : Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    construirMarcador(),
                    const SizedBox(height: 10),
                    Expanded(
                      child: Center(child: construirTablero()),
                    ),
                    const SizedBox(height: 10),
                    construirControles(),
                  ],
                ),
              ),
      ),
    );
  }
}

class _ChipMarcador extends StatelessWidget {
  const _ChipMarcador({
    required this.etiqueta,
    required this.valor,
    required this.color,
  });

  final String etiqueta;
  final String valor;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          etiqueta,
          style: TextStyle(color: Colors.grey.shade400, fontSize: 12),
        ),
        Text(
          valor,
          style: TextStyle(
            color: color,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}
