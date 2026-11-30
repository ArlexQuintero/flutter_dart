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

    return openDatabase(
      rutaCompleta,
      version: 1,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE fotografias (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        ruta_imagen TEXT NOT NULL,
        descripcion TEXT NOT NULL,
        latitud REAL NOT NULL,
        longitud REAL NOT NULL,
        fecha_hora TEXT NOT NULL,
        observaciones TEXT NOT NULL DEFAULT ''
      )
    ''');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute(
        'ALTER TABLE fotografias ADD COLUMN observaciones TEXT NOT NULL DEFAULT ""',
      );
    }
  }
}
