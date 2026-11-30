import 'dart:io';

import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

class AlmacenamientoLocal {
  /// Copia el archivo temporal de imagen a una carpeta persistente de la app
  /// y devuelve la ruta definitiva del archivo guardado.
  Future<String> guardarImagen(String rutaTemporal) async {
    final Directory directorioApp = await getApplicationDocumentsDirectory();
    final Directory carpetaEvidencias = Directory(
      path.join(directorioApp.path, 'evidencias'),
    );

    if (!await carpetaEvidencias.exists()) {
      await carpetaEvidencias.create(recursive: true);
    }

    final String extension = path.extension(rutaTemporal).isNotEmpty
        ? path.extension(rutaTemporal)
        : '.jpg';
    final String nombreArchivo =
        'evidencia_${DateTime.now().millisecondsSinceEpoch}$extension';
    final String rutaDestino = path.join(carpetaEvidencias.path, nombreArchivo);

    final File archivoOrigen = File(rutaTemporal);
    final File archivoGuardado = await archivoOrigen.copy(rutaDestino);

    return archivoGuardado.path;
  }

  /// Elimina el archivo físico de imagen del almacenamiento local si existe.
  Future<void> eliminarImagen(String rutaImagen) async {
    if (rutaImagen.isEmpty) return;
    final File archivo = File(rutaImagen);
    if (await archivo.exists()) {
      await archivo.delete();
    }
  }
}
