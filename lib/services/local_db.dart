import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:flutter/foundation.dart';
import 'package:calling_app/models/call_model.dart';
import 'dart:io';

class LocalDatabase {
  static final LocalDatabase instance = LocalDatabase._init();
  static Database? _database;

  LocalDatabase._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('appels.db');
    return _database!;
  }

  Future<String> getDatabasePath() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'appels.db');
    debugPrint('Database path: $path');
    return path;
  }

  Future<bool> databaseExists() async {
    final path = await getDatabasePath();
    return File(path).exists();
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    debugPrint('Initializing database at: $path');

    // Vérifier si le répertoire existe
    final dir = Directory(dbPath);
    if (!await dir.exists()) {
      debugPrint('Creating database directory');
      await dir.create(recursive: true);
    }

    return await openDatabase(path, version: 1, onCreate: _createDB);
  }

  Future _createDB(Database db, int version) async {
    debugPrint('Creating calls table');
    await db.execute('''
      CREATE TABLE appels (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        userId TEXT NOT NULL,
        numeroAppele TEXT NOT NULL,
        heureDebut INTEGER NOT NULL,
        heureFin INTEGER NOT NULL,
        dureeMs INTEGER NOT NULL,
        dureeSec INTEGER NOT NULL,
        date INTEGER NOT NULL,
        audio TEXT,
        format TEXT,
        tailleOctets INTEGER,
        fileName TEXT,
        erreur TEXT,
        createdAt INTEGER NOT NULL,
        qualification TEXT NOT NULL,
        isSynced INTEGER NOT NULL DEFAULT 0
      )
    ''');
  }

  Future<int> insertAppel(Appel appel) async {
    try {
      final db = await instance.database;
      final id = await db.insert('appels', appel.toLocalMap());
      debugPrint('Inserted call with ID: $id');
      return id;
    } catch (e) {
      debugPrint('Error inserting call: $e');
      rethrow;
    }
  }

  Future<List<Appel>> getUnsyncedAppels() async {
    try {
      final db = await instance.database;
      final maps = await db.query(
        'appels',
        where: 'isSynced = ?',
        whereArgs: [0],
      );
      debugPrint('Found ${maps.length} unsynced calls');
      return maps.map((map) => Appel.fromLocalMap(map)).toList();
    } catch (e) {
      debugPrint('Error getting unsynced calls: $e');
      return [];
    }
  }

  Future<void> markAsSynced(int localId) async {
    try {
      final db = await instance.database;
      await db.update(
        'appels',
        {'isSynced': 1},
        where: 'id = ?',
        whereArgs: [localId],
      );
      debugPrint('Marked call $localId as synced');
    } catch (e) {
      debugPrint('Error marking as synced: $e');
    }
  }

  Future<List<Appel>> getAllAppels() async {
    try {
      final db = await instance.database;
      final maps = await db.query('appels');
      debugPrint('Total calls in DB: ${maps.length}');
      return maps.map((map) => Appel.fromLocalMap(map)).toList();
    } catch (e) {
      debugPrint('Error getting all calls: $e');
      return [];
    }
  }

  Future<String> exportDatabase() async {
    try {
      final dbPath = await getDatabasePath();
      final exportDir = Directory('/storage/emulated/0/Download');
      if (!await exportDir.exists()) {
        await exportDir.create(recursive: true);
      }

      final exportPath = join(exportDir.path, 'appels_export.db');
      await File(dbPath).copy(exportPath);

      debugPrint('Database exported to: $exportPath');
      return exportPath;
    } catch (e) {
      debugPrint('Export error: $e');
      rethrow;
    }
  }

  Future close() async {
    final db = await instance.database;
    db.close();
  }
}
