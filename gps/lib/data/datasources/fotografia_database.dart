import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

class FotografiaDatabase {
  static final FotografiaDatabase instance = FotografiaDatabase._internal();
  static Database? _database;

  FotografiaDatabase._internal();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final String dbPath = await getDatabasesPath();
    final String rutaCompleta = path.join(dbPath, 'evidencias_gps.db');

    return openDatabase(rutaCompleta, version: 1, onCreate: _onCreate);
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE fotografias (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        ruta_imagen TEXT NOT NULL,
        descripcion TEXT NOT NULL,
        latitud REAL NOT NULL,
        longitud REAL NOT NULL,
        fecha_hora TEXT NOT NULL
      )
    ''');
  }
}
