import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'recorrido.dart';

class DBHelper {
  static Database? _db;

  static Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _init();
    return _db!;
  }

  static Future<Database> _init() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'recorridos.db');
    return await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE recorridos (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            nombre TEXT NOT NULL,
            fecha TEXT NOT NULL,
            puntos TEXT NOT NULL
          )
        ''');
      },
    );
  }

  static Future<int> insertRecorrido(Recorrido r) async {
    final db = await database;
    return await db.insert('recorridos', r.toMap());
  }

  static Future<List<Recorrido>> getRecorridos() async {
    final db = await database;
    final rows = await db.query('recorridos', orderBy: 'id DESC');
    return rows.map((m) => Recorrido.fromMap(m)).toList();
  }

  static Future<int> updateRecorrido(Recorrido r) async {
    final db = await database;
    return await db.update('recorridos', r.toMap(),
        where: 'id = ?', whereArgs: [r.id]);
  }

  static Future<int> deleteRecorrido(int id) async {
    final db = await database;
    return await db.delete('recorridos', where: 'id = ?', whereArgs: [id]);
  }
}

