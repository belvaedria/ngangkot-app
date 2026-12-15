import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart' as sqflite;

import 'models/laporan_item.dart';

class LaporanLocalStorage {
  LaporanLocalStorage({
    Future<SharedPreferences> Function()? prefsProvider,
  }) : _prefsProvider = prefsProvider ?? SharedPreferences.getInstance;

  final Future<SharedPreferences> Function() _prefsProvider;

  static const String lastTabKey = 'laporan_last_tab';
  static const String ownCacheKey = 'laporan_own_cache_json';
  static const String publicCacheKey = 'laporan_public_cache_json';
  static const String publicCategoriesKey = 'laporan_public_categories_json';
  static const String summaryCacheKey = 'laporan_summary_cache_json';

  static const String _dbName = 'ngangkot_laporan.db';
  static const String _ownTable = 'own_laporans';
  static const String _publicTable = 'public_laporans';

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

  Future<String> loadLastTab() async {
    final prefs = await _safePrefs();
    final value = prefs?.getString(lastTabKey);
    return value == 'publik' ? 'publik' : 'saya';
  }

  Future<void> saveLastTab(String tab) async {
    final prefs = await _safePrefs();
    await prefs?.setString(lastTabKey, tab == 'publik' ? 'publik' : 'saya');
  }

  Future<sqflite.Database> _openDatabase() async {
    final dbPath = await sqflite.getDatabasesPath();
    final fullPath = p.join(dbPath, _dbName);
    return sqflite.openDatabase(
      fullPath,
      version: 1,
      onCreate: (db, version) async {
        const schema = '''
          id INTEGER PRIMARY KEY,
          judul TEXT NOT NULL,
          isi TEXT NOT NULL,
          status TEXT NOT NULL,
          status_label TEXT NOT NULL,
          kategori_keluhan TEXT,
          kategori_label TEXT,
          tanggapan_admin TEXT,
          bukti_foto_url TEXT,
          can_edit INTEGER NOT NULL,
          pelapor TEXT NOT NULL,
          created_at TEXT,
          updated_at TEXT,
          sort_order INTEGER NOT NULL
        ''';
        await db.execute('CREATE TABLE $_ownTable ($schema)');
        await db.execute('CREATE TABLE $_publicTable ($schema)');
      },
    );
  }

  Future<void> cacheOwnReports(
    List<LaporanItem> items,
    LaporanSummary summary,
  ) async {
    await _cacheItems(table: _ownTable, prefsKey: ownCacheKey, items: items);
    final prefs = await _safePrefs();
    await prefs?.setString(summaryCacheKey, jsonEncode(summary.toJson()));
  }

  Future<({List<LaporanItem> items, LaporanSummary summary})>
  getCachedOwnReports() async {
    final items = await _getCachedItems(table: _ownTable, prefsKey: ownCacheKey);
    LaporanSummary summary = const LaporanSummary();
    final prefs = await _safePrefs();
    final rawSummary = prefs?.getString(summaryCacheKey);
    if (rawSummary != null && rawSummary.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawSummary);
        if (decoded is Map) {
          summary = LaporanSummary.fromJson(Map<String, dynamic>.from(decoded));
        }
      } catch (_) {}
    }
    return (items: items, summary: summary);
  }

  Future<void> clearOwnCache() async {
    if (_supportsSqlite) {
      sqflite.Database? db;
      try {
        db = await _openDatabase();
        await db.delete(_ownTable);
      } catch (_) {
      } finally {
        await db?.close();
      }
    }
    final prefs = await _safePrefs();
    await prefs?.remove(ownCacheKey);
    await prefs?.remove(summaryCacheKey);
  }

  Future<void> cachePublicReports(
    List<LaporanItem> items,
    List<LaporanCategoryInfo> categories,
  ) async {
    await _cacheItems(
      table: _publicTable,
      prefsKey: publicCacheKey,
      items: items,
    );
    final prefs = await _safePrefs();
    await prefs?.setString(
      publicCategoriesKey,
      jsonEncode(categories.map((e) => e.toJson()).toList()),
    );
  }

  Future<({List<LaporanItem> items, List<LaporanCategoryInfo> categories})>
  getCachedPublicReports() async {
    final items = await _getCachedItems(
      table: _publicTable,
      prefsKey: publicCacheKey,
    );
    final categories = <LaporanCategoryInfo>[];
    final prefs = await _safePrefs();
    final rawCategories = prefs?.getString(publicCategoriesKey);
    if (rawCategories != null && rawCategories.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawCategories);
        if (decoded is List) {
          for (final entry in decoded.whereType<Map>()) {
            categories.add(
              LaporanCategoryInfo.fromJson(Map<String, dynamic>.from(entry)),
            );
          }
        }
      } catch (_) {}
    }
    return (items: items, categories: categories);
  }

  Future<void> _cacheItems({
    required String table,
    required String prefsKey,
    required List<LaporanItem> items,
  }) async {
    if (_supportsSqlite) {
      sqflite.Database? db;
      try {
        db = await _openDatabase();
        await db.transaction((txn) async {
          await txn.delete(table);
          for (var i = 0; i < items.length; i++) {
            await txn.insert(
              table,
              items[i].toDbMap(i),
              conflictAlgorithm: sqflite.ConflictAlgorithm.replace,
            );
          }
        });
      } catch (_) {
      } finally {
        await db?.close();
      }
    }

    final prefs = await _safePrefs();
    if (prefs != null) {
      await prefs.setString(
        prefsKey,
        jsonEncode(items.map((e) => e.toJson()).toList()),
      );
    }
  }

  Future<List<LaporanItem>> _getCachedItems({
    required String table,
    required String prefsKey,
  }) async {
    if (_supportsSqlite) {
      sqflite.Database? db;
      try {
        db = await _openDatabase();
        final rows = await db.query(table, orderBy: 'sort_order ASC');
        if (rows.isNotEmpty) {
          return rows.map(LaporanItem.fromDbMap).toList();
        }
      } catch (_) {
      } finally {
        await db?.close();
      }
    }

    final prefs = await _safePrefs();
    final raw = prefs?.getString(prefsKey);
    if (raw == null || raw.isEmpty) return const [];

    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded
            .whereType<Map>()
            .map(
              (item) => LaporanItem.fromJson(Map<String, dynamic>.from(item)),
            )
            .toList();
      }
    } catch (_) {}

    return const [];
  }
}
