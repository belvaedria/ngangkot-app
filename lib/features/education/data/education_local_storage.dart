import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart' as sqflite;

import 'models/education_article.dart';

class EducationLocalStorage {
  EducationLocalStorage({
    Future<SharedPreferences> Function()? prefsProvider,
  }) : _prefsProvider = prefsProvider ?? SharedPreferences.getInstance;

  final Future<SharedPreferences> Function() _prefsProvider;

  static const String themeModeKey = 'ngangkot_theme_mode';
  static const String lastCategoryKey = 'education_last_category';
  static const String lastQueryKey = 'education_last_query';
  static const String lastSyncKey = 'education_last_sync';
  static const String cacheJsonKey = 'education_cache_json';

  static const String _dbName = 'ngangkot_education.db';
  static const String _tableName = 'education_articles';

  static Future<ThemeMode> loadInitialThemeMode() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final value = prefs.getString(themeModeKey);
      return value == 'dark' ? ThemeMode.dark : ThemeMode.light;
    } catch (_) {
      return ThemeMode.light;
    }
  }

  static Future<void> persistThemeMode(ThemeMode mode) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        themeModeKey,
        mode == ThemeMode.dark ? 'dark' : 'light',
      );
    } catch (_) {
      // Abaikan jika penyimpanan belum tersedia (mis. lingkungan test minimal).
    }
  }

  bool get _supportsSqlite =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS);

  Future<SharedPreferences?> _safePrefs() async {
    try {
      return await _prefsProvider();
    } catch (_) {
      return null;
    }
  }

  Future<EducationCategory> loadLastCategory() async {
    final prefs = await _safePrefs();
    final raw = prefs?.getString(lastCategoryKey);
    if (raw == null || raw.isEmpty) {
      return EducationCategory.tips;
    }
    return EducationCategory.fromString(raw);
  }

  Future<void> saveLastCategory(EducationCategory category) async {
    final prefs = await _safePrefs();
    await prefs?.setString(lastCategoryKey, category.apiValue);
  }

  Future<String> loadLastQuery() async {
    final prefs = await _safePrefs();
    return prefs?.getString(lastQueryKey) ?? '';
  }

  Future<void> saveLastQuery(String query) async {
    final prefs = await _safePrefs();
    await prefs?.setString(lastQueryKey, query);
  }

  Future<DateTime?> loadLastSync() async {
    final prefs = await _safePrefs();
    final raw = prefs?.getString(lastSyncKey);
    if (raw == null || raw.isEmpty) return null;
    return DateTime.tryParse(raw);
  }

  Future<void> saveLastSync(DateTime timestamp) async {
    final prefs = await _safePrefs();
    await prefs?.setString(lastSyncKey, timestamp.toIso8601String());
  }

  Future<sqflite.Database> _openDatabase() async {
    final dbPath = await sqflite.getDatabasesPath();
    final fullPath = p.join(dbPath, _dbName);
    return sqflite.openDatabase(
      fullPath,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $_tableName (
            id TEXT PRIMARY KEY,
            title TEXT NOT NULL,
            content TEXT NOT NULL,
            category TEXT NOT NULL,
            target_label TEXT,
            image_url TEXT,
            updated_at TEXT,
            sort_order INTEGER NOT NULL
          )
        ''');
      },
    );
  }

  Future<void> cacheArticles(List<EducationArticle> articles) async {
    if (_supportsSqlite) {
      sqflite.Database? db;
      try {
        db = await _openDatabase();
        await db.transaction((txn) async {
          await txn.delete(_tableName);
          for (var i = 0; i < articles.length; i++) {
            await txn.insert(
              _tableName,
              articles[i].toDbMap(i),
              conflictAlgorithm: sqflite.ConflictAlgorithm.replace,
            );
          }
        });
      } catch (_) {
        // Lanjut simpan cadangan ke SharedPreferences di bawah.
      } finally {
        await db?.close();
      }
    }

    final prefs = await _safePrefs();
    if (prefs != null) {
      final encoded = jsonEncode(articles.map((e) => e.toJson()).toList());
      await prefs.setString(cacheJsonKey, encoded);
    }
  }

  Future<List<EducationArticle>> getCachedArticles() async {
    if (_supportsSqlite) {
      sqflite.Database? db;
      try {
        db = await _openDatabase();
        final rows = await db.query(
          _tableName,
          orderBy: 'sort_order ASC',
        );
        if (rows.isNotEmpty) {
          return rows.map(EducationArticle.fromDbMap).toList();
        }
      } catch (_) {
        // Fallback ke SharedPreferences bila SQLite tidak tersedia.
      } finally {
        await db?.close();
      }
    }

    final prefs = await _safePrefs();
    final raw = prefs?.getString(cacheJsonKey);
    if (raw == null || raw.isEmpty) {
      return const [];
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded
            .whereType<Map>()
            .map(
              (item) => EducationArticle.fromJson(
                Map<String, dynamic>.from(item),
              ),
            )
            .toList();
      }
    } catch (_) {
      return const [];
    }

    return const [];
  }
}
