import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import 'api_service.dart';
import 'auth_service.dart';

class OfflineCacheService {
  OfflineCacheService._();

  static Database? _database;

  static Future<Database?> get _db async {
    if (_database != null) return _database;

    try {
      _database = await openDatabase(
        'debugtik_cache.db',
        version: 1,
        onCreate: (db, version) async {
          await db.execute(
            'CREATE TABLE cached_materi (id INTEGER PRIMARY KEY, payload TEXT NOT NULL, cached_at TEXT NOT NULL)',
          );
          await db.execute(
            'CREATE TABLE cached_quiz (id TEXT PRIMARY KEY, payload TEXT NOT NULL, cached_at TEXT NOT NULL)',
          );
          await db.execute(
            'CREATE TABLE reading_progress (user_id TEXT NOT NULL, materi_id INTEGER NOT NULL, attachment_id INTEGER NOT NULL, halaman_terakhir INTEGER NOT NULL, total_halaman INTEGER NOT NULL, selesai INTEGER NOT NULL, updated_at TEXT NOT NULL, PRIMARY KEY (user_id, materi_id, attachment_id))',
          );
          await db.execute(
            'CREATE TABLE progress_pending (id INTEGER PRIMARY KEY AUTOINCREMENT, user_id TEXT NOT NULL, materi_id INTEGER NOT NULL, attachment_id INTEGER NOT NULL, halaman_terakhir INTEGER NOT NULL, total_halaman INTEGER NOT NULL, created_at TEXT NOT NULL)',
          );
          await db.execute(
            'CREATE TABLE quiz_pending (id INTEGER PRIMARY KEY AUTOINCREMENT, user_id TEXT NOT NULL, materi_id TEXT NOT NULL, jawaban TEXT NOT NULL, created_at TEXT NOT NULL)',
          );
          await db.execute(
            'CREATE TABLE learning_progress (user_id TEXT PRIMARY KEY, payload TEXT NOT NULL, cached_at TEXT NOT NULL)',
          );
        },
      );
      return _database;
    } catch (_) {
      return null;
    }
  }

  static Future<String> get _userId async =>
      await AuthService.getStudentId() ?? 'anonymous';

  static Future<void> cacheMateriList(List<dynamic> modules) async {
    final db = await _db;
    if (db == null) return;
    await db.delete('cached_materi');
    final now = DateTime.now().toIso8601String();
    await db.transaction((txn) async {
      for (final module in modules) {
        if (module is Map) {
          final map = Map<String, dynamic>.from(module);
          await txn.insert(
            'cached_materi',
            {'id': map['id'], 'payload': jsonEncode(map), 'cached_at': now},
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      }
    });
  }

  static Future<List<Map<String, dynamic>>?> getCachedMateri() async {
    final db = await _db;
    if (db == null) return null;
    final rows = await db.query(
      'cached_materi',
      orderBy: 'id ASC',
    );
    if (rows.isEmpty) return null;
    return rows
        .map((row) => jsonDecode(row['payload'] as String) as Map<String, dynamic>)
        .toList();
  }

  static Future<void> cacheQuizList(List<dynamic> quizzes) async {
    final db = await _db;
    if (db == null) return;
    await db.delete(
      'cached_quiz',
      where: "id NOT LIKE 'module:%'",
    );
    final now = DateTime.now().toIso8601String();
    await db.transaction((txn) async {
      for (final quiz in quizzes) {
        if (quiz is Map) {
          final map = Map<String, dynamic>.from(quiz);
          await txn.insert(
            'cached_quiz',
            {'id': map['id'].toString(), 'payload': jsonEncode(map), 'cached_at': now},
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      }
    });
  }

  static Future<List<Map<String, dynamic>>?> getCachedQuiz() async {
    final db = await _db;
    if (db == null) return null;
    final rows = await db.query(
      'cached_quiz',
      where: "id NOT LIKE 'module:%'",
      orderBy: 'rowid ASC',
    );
    if (rows.isEmpty) return null;
    return rows
        .map((row) => jsonDecode(row['payload'] as String) as Map<String, dynamic>)
        .toList();
  }

  static Future<void> cacheQuizModule(
    String materiId,
    Map<String, dynamic> moduleJson,
  ) async {
    final db = await _db;
    if (db == null) return;
    await db.insert(
      'cached_quiz',
      {
        'id': 'module:$materiId',
        'payload': jsonEncode(moduleJson),
        'cached_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  static Future<Map<String, dynamic>?> getCachedQuizModule(
    String materiId,
  ) async {
    final db = await _db;
    if (db == null) return null;
    final rows = await db.query(
      'cached_quiz',
      where: 'id = ?',
      whereArgs: ['module:$materiId'],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return jsonDecode(rows.first['payload'] as String) as Map<String, dynamic>;
  }

  static Future<void> saveReadingProgress({
    required int materiId,
    required int attachmentId,
    required int halamanTerakhir,
    required int totalHalaman,
  }) async {
    final db = await _db;
    if (db == null) return;
    final userId = await _userId;
    final now = DateTime.now().toIso8601String();
    await db.insert(
      'reading_progress',
      {
        'user_id': userId,
        'materi_id': materiId,
        'attachment_id': attachmentId,
        'halaman_terakhir': halamanTerakhir,
        'total_halaman': totalHalaman,
        'selesai': halamanTerakhir >= totalHalaman && totalHalaman > 0 ? 1 : 0,
        'updated_at': now,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  static Future<Map<String, dynamic>?> getReadingProgress({
    required int materiId,
    required int attachmentId,
  }) async {
    final db = await _db;
    if (db == null) return null;
    final userId = await _userId;
    final rows = await db.query(
      'reading_progress',
      where: 'user_id = ? AND materi_id = ? AND attachment_id = ?',
      whereArgs: [userId, materiId, attachmentId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return {
      'halaman_terakhir': rows.first['halaman_terakhir'],
      'total_halaman': rows.first['total_halaman'],
      'selesai': rows.first['selesai'] == 1,
    };
  }

  static Future<void> queueReadingProgress({
    required int materiId,
    required int attachmentId,
    required int halamanTerakhir,
    required int totalHalaman,
  }) async {
    final db = await _db;
    if (db == null) return;
    await saveReadingProgress(
      materiId: materiId,
      attachmentId: attachmentId,
      halamanTerakhir: halamanTerakhir,
      totalHalaman: totalHalaman,
    );
    await db.insert(
      'progress_pending',
      {
        'user_id': await _userId,
        'materi_id': materiId,
        'attachment_id': attachmentId,
        'halaman_terakhir': halamanTerakhir,
        'total_halaman': totalHalaman,
        'created_at': DateTime.now().toIso8601String(),
      },
    );
  }

  static Future<void> queueQuizSubmission({
    required String materiId,
    required List<Map<String, dynamic>> jawaban,
  }) async {
    final db = await _db;
    if (db == null) return;
    await db.insert(
      'quiz_pending',
      {
        'user_id': await _userId,
        'materi_id': materiId,
        'jawaban': jsonEncode(jawaban),
        'created_at': DateTime.now().toIso8601String(),
      },
    );
  }

  static Future<void> syncPendingProgress() async {
    final db = await _db;
    if (db == null) return;
    final token = await AuthService.getToken();
    if (token == null) return;

    final progressRows = await db.query('progress_pending');
    for (final row in progressRows) {
      try {
        await ApiService.put(
          '/materi/${row['materi_id']}/pdf/${row['attachment_id']}/progres',
          token: token,
          body: {
            'halaman_terakhir': row['halaman_terakhir'],
            'total_halaman': row['total_halaman'],
          },
        );
        await db.delete(
          'progress_pending',
          where: 'id = ?',
          whereArgs: [row['id']],
        );
      } on ApiException {
        break;
      }
    }

    final quizRows = await db.query('quiz_pending');
    for (final row in quizRows) {
      try {
        await ApiService.post(
          '/kuis/${row['materi_id']}/submit',
          token: token,
          body: {
            'jawaban':
                (jsonDecode(row['jawaban'] as String) as List<dynamic>)
                    .cast<Map<String, dynamic>>(),
          },
        );
        await db.delete(
          'quiz_pending',
          where: 'id = ?',
          whereArgs: [row['id']],
        );
      } on ApiException {
        break;
      }
    }
  }

  static Future<void> cacheLearningProgress(Map<String, dynamic> payload) async {
    final db = await _db;
    if (db == null) return;
    await db.insert(
      'learning_progress',
      {
        'user_id': await _userId,
        'payload': jsonEncode(payload),
        'cached_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  static Future<Map<String, dynamic>?> getCachedLearningProgress() async {
    final db = await _db;
    if (db == null) return null;
    final rows = await db.query(
      'learning_progress',
      where: 'user_id = ?',
      whereArgs: [await _userId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return jsonDecode(rows.first['payload'] as String) as Map<String, dynamic>;
  }
}
