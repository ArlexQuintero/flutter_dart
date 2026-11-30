import 'dart:io';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';

import '../../domain/entities/fotografia.dart';
import '../../domain/usecases/actualizar_fotografia.dart';
import '../../domain/usecases/consultar_fotografias.dart';
import '../../domain/usecases/eliminar_fotografia.dart';
import '../../domain/usecases/registrar_fotografia.dart';
import '../../services/camera_service.dart';
import '../../services/location_service.dart';
import 'fotografias_page.dart';

class HomePage extends StatefulWidget {
  final CameraService cameraService;
  final LocationService locationService;
  final RegistrarFotografia registrarFotografia;
  final ConsultarFotografias consultarFotografias;
  final ActualizarFotografia actualizarFotografia;
  final EliminarFotografia eliminarFotografia;

  const HomePage({
    super.key,
    required this.cameraService,
    required this.locationService,
    required this.registrarFotografia,
    required this.consultarFotografias,
    required this.actualizarFotografia,
    required this.eliminarFotografia,
  });

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final TextEditingController _descripcionController = TextEditingController();
  final TextEditingController _observacionesController =
      TextEditingController();

  XFile? _fotoCapturada;
  double? _latitud;
  double? _longitud;
  String? _fechaHora;
  bool _cargandoCaptura = false;
  bool _guardando = false;

  @override
  void dispose() {
    _descripcionController.dispose();
    _observacionesController.dispose();
    super.dispose();
  }

  String _formatearFechaHora(DateTime dt) {
    final String dia = dt.day.toString().padLeft(2, '0');
    final String mes = dt.month.toString().padLeft(2, '0');
    final String anio = dt.year.toString();
    final String hora = dt.hour.toString().padLeft(2, '0');
    final String minuto = dt.minute.toString().padLeft(2, '0');
    final String segundo = dt.second.toString().padLeft(2, '0');
    return '$dia/$mes/$anio $hora:$minuto:$segundo';
  }

  void _mostrarMensaje(String mensaje, {bool esError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(mensaje),
        backgroundColor: esError ? Colors.red.shade700 : Colors.green.shade700,
      ),
    );
  }

  Future<void> _capturarFotoYGeolocalizar() async {
    if (!mounted) return;

    // Cierra el teclado antes de abrir la cámara / pedir permisos,
    // para evitar conflictos con el foco de los TextField.
    FocusScope.of(context).unfocus();

    setState(() {
      _cargandoCaptura = true;
    });

    try {
      final XFile? foto = await widget.cameraService.capturarFoto();
      if (!mounted) return;

      if (foto == null) {
        setState(() {
          _cargandoCaptura = false;
        });
        return;
      }

      final Position posicion =
          await widget.locationService.obtenerUbicacionActual();
      if (!mounted) return;

      final String fechaFormateada = _formatearFechaHora(DateTime.now());

      setState(() {
        _fotoCapturada = foto;
        _latitud = posicion.latitude;
        _longitud = posicion.longitude;
        _fechaHora = fechaFormateada;
        _cargandoCaptura = false;
      });
    } catch (e) {
      if (!mounted) return;
      _mostrarMensaje(
        e.toString().replaceFirst('Exception: ', ''),
        esError: true,
      );
      setState(() {
        _cargandoCaptura = false;
      });
    }
  }

  Future<void> _guardarEvidencia() async {
    if (_fotoCapturada == null ||
        _latitud == null ||
        _longitud == null ||
        _fechaHora == null) {
      _mostrarMensaje(
        'Primero captura una fotografía para obtener GPS y fecha/hora.',
        esError: true,
      );
      return;
    }

    if (!mounted) return;
    FocusScope.of(context).unfocus();

    setState(() {
      _guardando = true;
    });

    try {
      final Fotografia nuevaEvidencia = Fotografia(
        rutaImagen: _fotoCapturada!.path,
        descripcion: _descripcionController.text.trim(),
        latitud: _latitud!,
        longitud: _longitud!,
        fechaHora: _fechaHora!,
        observaciones: _observacionesController.text.trim(),
      );

      await widget.registrarFotografia(nuevaEvidencia);
      if (!mounted) return;

      _descripcionController.clear();
      _observacionesController.clear();

      setState(() {
        _fotoCapturada = null;
        _latitud = null;
        _longitud = null;
        _fechaHora = null;
        _guardando = false;
      });

      _mostrarMensaje('Evidencia registrada correctamente en SQLite.');
    } catch (e) {
      final String textoError =
          e is ArgumentError ? e.message.toString() : e.toString();
      if (!mounted) return;
      _mostrarMensaje(textoError, esError: true);
      setState(() {
        _guardando = false;
      });
    }
  }

  void _abrirListado() {
    FocusScope.of(context).unfocus();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FotografiasPage(
          consultarFotografias: widget.consultarFotografias,
          actualizarFotografia: widget.actualizarFotografia,
          eliminarFotografia: widget.eliminarFotografia,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Evidencias GPS'),
        actions: [
          IconButton(
            onPressed: _abrirListado,
            icon: const Icon(Icons.photo_library),
            tooltip: 'Ver evidencias',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              height: 230,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade400),
                borderRadius: BorderRadius.circular(12),
              ),
              clipBehavior: Clip.antiAlias,
              child: _fotoCapturada != null
                  ? Image.file(File(_fotoCapturada!.path), fit: BoxFit.cover)
                  : const Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.camera_alt, size: 44, color: Colors.grey),
                          SizedBox(height: 8),
                          Text('Sin fotografía capturada'),
                        ],
                      ),
                    ),
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: _cargandoCaptura ? null : _capturarFotoYGeolocalizar,
              icon: _cargandoCaptura
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.photo_camera),
              label: Text(
                _cargandoCaptura
                    ? 'Obteniendo foto y GPS...'
                    : 'Abrir cámara y obtener GPS',
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Latitud: ${_latitud?.toStringAsFixed(6) ?? "No disponible"}',
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Longitud: ${_longitud?.toStringAsFixed(6) ?? "No disponible"}',
                    ),
                    const SizedBox(height: 4),
                    Text('Fecha y hora: ${_fechaHora ?? "No disponible"}'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _observacionesController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Observaciones de la fotografia ',
                hintText: 'Ej. En la pintura se ve mas verde',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _descripcionController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Descripción de la fotografía',
                hintText: 'Ej. Inspección de punto de control en zona norte',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _guardando ? null : _guardarEvidencia,
              icon: const Icon(Icons.save),
              label: Text(_guardando ? 'Guardando...' : 'Guardar evidencia'),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _abrirListado,
              icon: const Icon(Icons.list_alt),
              label: const Text('Consultar evidencias guardadas'),
            ),
          ],
        ),
      ),
    );
  }
}