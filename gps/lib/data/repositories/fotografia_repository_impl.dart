import '../../domain/entities/fotografia.dart';
import '../../domain/repositories/fotografia_repository.dart';
import '../datasources/almacenamiento_local.dart';
import '../datasources/fotografia_database.dart';

class FotografiaRepositoryImpl implements FotografiaRepository {
  final FotografiaDatabase _databaseProvider;
  final AlmacenamientoLocal _almacenamientoLocal;

  FotografiaRepositoryImpl({
    FotografiaDatabase? databaseProvider,
    AlmacenamientoLocal? almacenamientoLocal,
  })  : _databaseProvider = databaseProvider ?? FotografiaDatabase.instance,
        _almacenamientoLocal = almacenamientoLocal ?? AlmacenamientoLocal();

  @override
  Future<int> registrarFotografia(Fotografia fotografia) async {
    final db = await _databaseProvider.database;
    final String rutaPersistente = await _almacenamientoLocal.guardarImagen(
      fotografia.rutaImagen,
    );

    final Fotografia fotografiaParaGuardar = fotografia.copyWith(
      rutaImagen: rutaPersistente,
    );

    return db.insert('fotografias', fotografiaParaGuardar.toMap());
  }

  @override
  Future<List<Fotografia>> consultarFotografias() async {
    final db = await _databaseProvider.database;
    final List<Map<String, dynamic>> filas = await db.query(
      'fotografias',
      orderBy: 'id DESC',
    );

    return filas.map((map) => Fotografia.fromMap(map)).toList();
  }

  @override
  Future<int> actualizarDescripcion(int id, String nuevaDescripcion, String nuevasObservaciones) async {
    final db = await _databaseProvider.database;
    return db.update(
      'fotografias',
      {'descripcion': nuevaDescripcion, 'observaciones': nuevasObservaciones},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<int> eliminarFotografia(int id) async {
    final db = await _databaseProvider.database;

    final List<Map<String, dynamic>> filas = await db.query(
      'fotografias',
      columns: ['ruta_imagen'],
      where: 'id = ?',
      whereArgs: [id],
    );

    String? rutaImagen;
    if (filas.isNotEmpty) {
      rutaImagen = filas.first['ruta_imagen'] as String?;
    }

    final int eliminados = await db.delete(
      'fotografias',
      where: 'id = ?',
      whereArgs: [id],
    );

    if (eliminados > 0 && rutaImagen != null) {
      await _almacenamientoLocal.eliminarImagen(rutaImagen);
    }

    return eliminados;
  }
}
