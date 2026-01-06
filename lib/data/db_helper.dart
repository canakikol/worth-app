import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'db_events.dart';

class DBHelper {
  static Database? _database;

  // ================= DB =================
  static Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB();
    return _database!;
  }

  static String _requireUid() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw Exception('Kullanıcı oturumu yok.');
    }
    return user.uid;
  }

  static Future<Database> _initDB() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'words.db');

    return await openDatabase(
      path,
      version: 2,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  // ================= CREATE =================
  static Future<void> _onCreate(Database db, int version) async {
    // WORDS
    await db.execute('''
      CREATE TABLE words (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id TEXT NOT NULL,
        word TEXT NOT NULL,
        meaning_tr TEXT NOT NULL,
        meaning_en TEXT,
        is_learned INTEGER DEFAULT 0,
        review_count INTEGER DEFAULT 0,
        learned_at INTEGER,
        UNIQUE(user_id, word)
      )
    ''');

    // USER STATS (KUPA)
    await db.execute('''
      CREATE TABLE user_stats (
        user_id TEXT PRIMARY KEY,
        trophy_count INTEGER NOT NULL DEFAULT 0
      )
    ''');
  }

  // ================= UPGRADE =================
  static Future<void> _onUpgrade(
      Database db,
      int oldVersion,
      int newVersion,
      ) async {
    if (oldVersion < 2) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS user_stats (
          user_id TEXT PRIMARY KEY,
          trophy_count INTEGER NOT NULL DEFAULT 0
        )
      ''');
    }
  }

  // ================= USER STATS =================
  static Future<void> _ensureUserStats(String uid) async {
    final db = await database;

    await db.insert(
      'user_stats',
      {
        'user_id': uid,
        'trophy_count': 0,
      },
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  static Future<int> getTrophyCount() async {
    final db = await database;
    final uid = _requireUid();

    await _ensureUserStats(uid);

    final res = await db.query(
      'user_stats',
      columns: ['trophy_count'],
      where: 'user_id = ?',
      whereArgs: [uid],
      limit: 1,
    );

    if (res.isEmpty) return 0;
    return res.first['trophy_count'] as int;
  }

  static Future<void> incrementTrophy() async {
    final db = await database;
    final uid = _requireUid();

    await _ensureUserStats(uid);

    await db.rawUpdate(
      '''
      UPDATE user_stats
      SET trophy_count = trophy_count + 1
      WHERE user_id = ?
      ''',
      [uid],
    );
  }

  // ================= INSERT WORD =================
  static Future<void> insertWord(Map<String, dynamic> wordData) async {
    final db = await database;
    final uid = _requireUid();

    final word = (wordData['word'] ?? '').toString().trim();
    final meaningTr = (wordData['meaning_tr'] ?? '').toString().trim();
    final meaningEn = (wordData['meaning_en'] ?? '').toString().trim();

    if (word.isEmpty || meaningTr.isEmpty) return;

    await db.insert(
      'words',
      {
        'user_id': uid,
        'word': word,
        'meaning_tr': meaningTr,
        'meaning_en': meaningEn.isEmpty ? null : meaningEn,
        'is_learned': 0,
        'review_count': 0,
        'learned_at': null,
      },
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );

    dbChangeNotifier.value++;
  }

  // ================= FLASHCARD =================
  static Future<void> markLearned(String word) async {
    final db = await database;
    final uid = _requireUid();

    await db.rawUpdate(
      '''
      UPDATE words
      SET is_learned = 1,
          learned_at = COALESCE(learned_at, ?)
      WHERE user_id = ?
        AND word = ? COLLATE NOCASE
      ''',
      [
        DateTime.now().millisecondsSinceEpoch,
        uid,
        word.trim(),
      ],
    );

    dbChangeNotifier.value++;
  }

  static Future<void> markForReview(String word) async {
    final db = await database;
    final uid = _requireUid();

    await db.rawUpdate(
      '''
      UPDATE words
      SET is_learned = 0,
          review_count = review_count + 1
      WHERE user_id = ?
        AND word = ? COLLATE NOCASE
      ''',
      [uid, word.trim()],
    );

    dbChangeNotifier.value++;
  }

  // ================= SELECT =================
  static Future<List<Map<String, dynamic>>> getAllWords() async {
    final db = await database;
    final uid = _requireUid();

    return db.query(
      'words',
      where: 'user_id = ?',
      whereArgs: [uid],
      orderBy: 'id DESC',
    );
  }

  static Future<int> getTotalWords() async {
    final db = await database;
    final uid = _requireUid();

    final res = await db.rawQuery(
      'SELECT COUNT(*) FROM words WHERE user_id = ?',
      [uid],
    );

    return Sqflite.firstIntValue(res) ?? 0;
  }

  static Future<int> getLearnedCount() async {
    final db = await database;
    final uid = _requireUid();

    final res = await db.rawQuery(
      'SELECT COUNT(*) FROM words WHERE user_id = ? AND is_learned = 1',
      [uid],
    );

    return Sqflite.firstIntValue(res) ?? 0;
  }

  static Future<int> getNeedsReviewCount() async {
    final db = await database;
    final uid = _requireUid();

    final res = await db.rawQuery(
      'SELECT COUNT(*) FROM words WHERE user_id = ? AND is_learned = 0',
      [uid],
    );

    return Sqflite.firstIntValue(res) ?? 0;
  }

  static Future<List<String>> getTodayLearnedWords() async {
    final db = await database;
    final uid = _requireUid();

    final now = DateTime.now();
    final startOfDay = DateTime(
      now.year,
      now.month,
      now.day,
    ).millisecondsSinceEpoch;

    final res = await db.query(
      'words',
      columns: ['word'],
      where: 'user_id = ? AND learned_at >= ?',
      whereArgs: [uid, startOfDay],
    );

    return res.map((e) => e['word'].toString()).toList();
  }

  static Future<List<Map<String, dynamic>>> getMostMistakenWords() async {
    final db = await database;
    final uid = _requireUid();

    return db.query(
      'words',
      columns: ['word'],
      where: 'user_id = ? AND review_count > 0',
      whereArgs: [uid],
      orderBy: 'review_count DESC',
      limit: 5,
    );
  }

  // ================= RESET =================
  static Future<void> resetAll() async {
    final db = await database;
    final uid = _requireUid();

    await db.rawUpdate(
      '''
      UPDATE words
      SET is_learned = 0,
          review_count = 0,
          learned_at = NULL
      WHERE user_id = ?
      ''',
      [uid],
    );

    await db.rawUpdate(
      '''
      UPDATE user_stats
      SET trophy_count = 0
      WHERE user_id = ?
      ''',
      [uid],
    );

    dbChangeNotifier.value++;
  }

  // ================= DELETE =================
  static Future<void> deleteWord(String word) async {
    final db = await database;
    final uid = _requireUid();

    await db.delete(
      'words',
      where: 'user_id = ? AND word = ?',
      whereArgs: [uid, word.trim()],
    );

    dbChangeNotifier.value++;
  }
}
