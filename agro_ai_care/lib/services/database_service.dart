import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/models.dart';

class DatabaseService {
  // ── Singleton ─────────────────────────────────────────────────────────────
  static final DatabaseService _instance = DatabaseService._internal();
  factory DatabaseService() => _instance;
  DatabaseService._internal();

  static Database? _db;

  // ── Accès à la base de données ──────────────────────────────────────
  Future<Database> get database async {
    _db ??= await _initDb();
    return _db!;
  }

  // ── Initialisation de la base ─────────────────────────────────────────────
  Future<Database> _initDb() async {
    final dbPath = await getDatabasesPath();
    final path   = join(dbPath, 'agro_ai_care.db');
    return openDatabase(
      path,
      version: 2,                          // ✅ VERSION 2
      onCreate:  _onCreate,
      onUpgrade: _onUpgrade,               // ✅ AJOUTÉ
    );
  }

  // ── Création du schéma ─────────────────────────────────────────────────────
  Future<void> _onCreate(Database db, int version) async {

    await db.execute('''
      CREATE TABLE users (
        id            TEXT PRIMARY KEY,
        name          TEXT NOT NULL,
        email         TEXT NOT NULL UNIQUE,
        password_hash TEXT NOT NULL,
        avatar_path   TEXT,
        created_at    TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE history (
        id          TEXT PRIMARY KEY,
        user_id     TEXT NOT NULL,         -- ✅ AJOUTÉ
        result_json TEXT NOT NULL,
        created_at  TEXT NOT NULL
      )
    ''');
  }

  // ✅ MIGRATION pour appareils qui ont déjà la version 1
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute(
        "ALTER TABLE history ADD COLUMN user_id TEXT NOT NULL DEFAULT ''",
      );
    }
  }

  // ══════════════════════════════════════════════════════════════
  //  OPÉRATIONS SUR LES UTILISATEURS
  // ══════════════════════════════════════════════════════════════

  Future<void> insertUser(AppUser user, String passwordHash) async {
    final db  = await database;
    final map = user.toMap();
    map['password_hash'] = passwordHash;
    await db.insert('users', map,
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<Map<String, dynamic>?> getUserByEmail(String email) async {
    final db   = await database;
    final rows = await db.query(
        'users', where: 'email = ?', whereArgs: [email]);
    return rows.isNotEmpty ? rows.first : null;
  }

  Future<AppUser?> getUserById(String id) async {
    final db   = await database;
    final rows = await db.query(
        'users', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    return AppUser.fromMap(rows.first);
  }

  Future<void> updateUser(AppUser user) async {
    final db = await database;
    await db.update('users', user.toMap(),
        where: 'id = ?', whereArgs: [user.id]);
  }

  // ══════════════════════════════════════════════════════════════
  //  OPÉRATIONS SUR L'HISTORIQUE
  // ══════════════════════════════════════════════════════════════

  // ✅ userId obligatoire
  Future<void> insertHistory(HistoryItem item, {required String userId}) async {
    final db  = await database;
    final map = item.toMap();
    map['user_id'] = userId;               // ✅ Associe à l'utilisateur
    await db.insert('history', map,
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  // ✅ Filtre par userId
  Future<List<HistoryItem>> getHistory(
      {required String userId, int limit = 50, int offset = 0}) async {
    final db   = await database;
    final rows = await db.query(
      'history',
      where:     'user_id = ?',            // ✅ FILTRE
      whereArgs: [userId],
      orderBy:   'created_at DESC',
      limit:     limit,
      offset:    offset,
    );
    return rows.map((r) => HistoryItem.fromMap(r)).toList();
  }

  // ✅ Vérifie aussi le userId pour ne pas supprimer les données d'autrui
  Future<void> deleteHistory(String id, {required String userId}) async {
    final db = await database;
    await db.delete('history',
        where: 'id = ? AND user_id = ?', whereArgs: [id, userId]);
  }

  // ✅ Vide uniquement l'historique de cet utilisateur
  Future<void> clearAllHistory({required String userId}) async {
    final db = await database;
    await db.delete('history',
        where: 'user_id = ?', whereArgs: [userId]);
  }

  // ✅ Compte uniquement les entrées de cet utilisateur
  Future<int> getHistoryCount({required String userId}) async {
    final db     = await database;
    final result = await db.rawQuery(
        'SELECT COUNT(*) FROM history WHERE user_id = ?', [userId]);
    return Sqflite.firstIntValue(result) ?? 0;
  }
}