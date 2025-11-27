import 'package:sign_docs/models/document.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseService {
  static final DatabaseService instance = DatabaseService._init();
  static Database? _database;

  DatabaseService._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('documents.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 1,
      onCreate: _createDB,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE documents (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        path TEXT NOT NULL,
        thumbnailPath TEXT,
        createdAt TEXT NOT NULL,
        tags TEXT
      )
    ''');
  }

  Future<int> insertDocument(Document document) async {
    final db = await instance.database;
    return await db.insert('documents', document.toMap());
  }

  Future<List<Document>> getAllDocuments() async {
    final db = await instance.database;
    final maps = await db.query('documents', orderBy: 'createdAt DESC');

    return List.generate(maps.length, (i) {
      return Document(
        id: maps[i]['id'] as int?,
        title: maps[i]['title'] as String,
        path: maps[i]['path'] as String,
        thumbnailPath: maps[i]['thumbnailPath'] as String?,
        createdAt: DateTime.parse(maps[i]['createdAt'] as String),
        tags: maps[i]['tags'] as String?,
      );
    });
  }

  Future<int> updateDocument(Document document) async {
    final db = await database;
    return await db.update(
      'documents',
      document.toMap(),
      where: 'id = ?',
      whereArgs: [document.id],
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<int> deleteDocument(int id) async {
    final db = await instance.database;
    return await db.delete(
      'documents',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> close() async {
    final db = await instance.database;
    db.close();
  }
}
