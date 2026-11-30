import 'dart:io';

import 'package:flutter/material.dart';

import '../../domain/entities/fotografia.dart';
import '../../domain/usecases/actualizar_fotografia.dart';
import '../../domain/usecases/consultar_fotografias.dart';
import '../../domain/usecases/eliminar_fotografia.dart';

class FotografiasPage extends StatefulWidget {
  final ConsultarFotografias consultarFotografias;
  final ActualizarFotografia actualizarFotografia;
  final EliminarFotografia eliminarFotografia;

  const FotografiasPage({
    super.key,
    required this.consultarFotografias,
    required this.actualizarFotografia,
    required this.eliminarFotografia,
  });

  @override
  State<FotografiasPage> createState() => _FotografiasPageState();
}

class _FotografiasPageState extends State<FotografiasPage> {
  List<Fotografia> _fotografias = [];
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _cargarFotografias();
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

  Future<void> _cargarFotografias() async {
    if (!mounted) return;
    setState(() {
      _cargando = true;
    });

    try {
      final List<Fotografia> datos = await widget.consultarFotografias();
      if (mounted) {
        setState(() {
          _fotografias = datos;
        });
      }
    } catch (e) {
      _mostrarMensaje('Error al consultar evidencias: $e', esError: true);
    } finally {
      if (mounted) {
        setState(() {
          _cargando = false;
        });
      }
    }
  }

  Future<void> _editarDescripcion(Fotografia foto) async {
    // Los controllers viven dentro del diálogo (_DialogoEditarEvidencia),
    // así se liberan cuando el diálogo ya se destruyó por completo.
    final Map<String, String>? resultado =
        await showDialog<Map<String, String>>(
      context: context,
      builder: (_) => _DialogoEditarEvidencia(
        descripcion: foto.descripcion,
        observaciones: foto.observaciones,
      ),
    );

    if (!mounted) return;
    if (resultado == null || foto.id == null) return;

    try {
      await widget.actualizarFotografia(
        foto.id!,
        resultado['descripcion']!,
        resultado['observaciones']!,
      );
      _mostrarMensaje('Evidencia actualizada.');
      await _cargarFotografias();
    } catch (e) {
      final String textoError =
          e is ArgumentError ? e.message.toString() : e.toString();
      _mostrarMensaje(textoError, esError: true);
    }
  }

  Future<void> _confirmarEliminar(Fotografia foto) async {
    if (foto.id == null) return;

    final bool? confirmar = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Eliminar evidencia'),
          content: const Text(
            '¿Deseas eliminar este registro y su archivo fotográfico del dispositivo?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Eliminar'),
            ),
          ],
        );
      },
    );

    if (!mounted) return;
    if (confirmar != true) return;

    try {
      await widget.eliminarFotografia(foto.id!);
      _mostrarMensaje('Evidencia eliminada.');
      await _cargarFotografias();
    } catch (e) {
      _mostrarMensaje('Error al eliminar evidencia: $e', esError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Evidencias registradas'),
        actions: [
          IconButton(
            onPressed: _cargarFotografias,
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualizar lista',
          ),
        ],
      ),
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : _fotografias.isEmpty
              ? const Center(child: Text('No hay fotografías registradas aún.'))
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: _fotografias.length,
                  itemBuilder: (context, index) {
                    final Fotografia foto = _fotografias[index];
                    final File archivoImagen = File(foto.rutaImagen);

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            height: 200,
                            width: double.infinity,
                            child: archivoImagen.existsSync()
                                ? Image.file(archivoImagen, fit: BoxFit.cover)
                                : const Center(
                                    child: Text('Archivo no encontrado'),
                                  ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  foto.descripcion,
                                  style:
                                      Theme.of(context).textTheme.titleMedium,
                                ),
                                const SizedBox(height: 6),
                                Text(foto.observaciones),
                                const SizedBox(height: 6),
                                Text(
                                  'Lat: ${foto.latitud.toStringAsFixed(6)} | Lng: ${foto.longitud.toStringAsFixed(6)}',
                                ),
                                const SizedBox(height: 2),
                                Text('Fecha y hora: ${foto.fechaHora}'),
                                const SizedBox(height: 8),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    TextButton.icon(
                                      onPressed: () => _editarDescripcion(foto),
                                      icon: const Icon(Icons.edit),
                                      label: const Text('Editar'),
                                    ),
                                    const SizedBox(width: 8),
                                    TextButton.icon(
                                      onPressed: () =>
                                          _confirmarEliminar(foto),
                                      icon: const Icon(
                                        Icons.delete,
                                        color: Colors.red,
                                      ),
                                      label: const Text(
                                        'Eliminar',
                                        style: TextStyle(color: Colors.red),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
    );
  }
}

/// Diálogo de edición con sus propios controllers.
/// Se liberan en dispose(), que Flutter llama cuando el diálogo
/// terminó de cerrarse (incluida la animación).
class _DialogoEditarEvidencia extends StatefulWidget {
  final String descripcion;
  final String observaciones;

  const _DialogoEditarEvidencia({
    required this.descripcion,
    required this.observaciones,
  });

  @override
  State<_DialogoEditarEvidencia> createState() =>
      _DialogoEditarEvidenciaState();
}

class _DialogoEditarEvidenciaState extends State<_DialogoEditarEvidencia> {
  late final TextEditingController _descController;
  late final TextEditingController _obsController;

  @override
  void initState() {
    super.initState();
    _descController = TextEditingController(text: widget.descripcion);
    _obsController = TextEditingController(text: widget.observaciones);
  }

  @override
  void dispose() {
    _descController.dispose();
    _obsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Actualizar evidencia'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _descController,
              maxLines: 3,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Nueva descripción',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _obsController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Observaciones',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, {
            'descripcion': _descController.text,
            'observaciones': _obsController.text,
          }),
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}