import 'dart:convert';

import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart' as sqflite;

import '../exceptions/local_db_exception.dart';
import '../repositories/data_sources.dart';

class LocalDbService implements CacheDataSource, CacheClearDataSource {
  LocalDbService({
    sqflite.DatabaseFactory? databaseFactory,
    this._databaseName = 'resep_nusantara.db',
    this._databasePath,
  }) : _databaseFactory = databaseFactory ?? sqflite.databaseFactory,
       assert(_databaseName != ''),
       assert(_databasePath == null || _databasePath != '');

  static const int _version = 1;
  static const String _tableName = 'cache_entries';

  final sqflite.DatabaseFactory _databaseFactory;
  final String _databaseName;
  final String? _databasePath;

  Future<sqflite.Database>? _databaseFuture;

  Future<void> init() async {
    await _database();
  }

  Future<void> put({
    required String key,
    required String type,
    required String payload,
  }) async {
    _validateKey(key);
    if (type.trim().isEmpty) {
      throw const LocalDbException('Jenis cache wajib diisi.');
    }

    try {
      final database = await _database();
      await database.insert(_tableName, <String, Object?>{
        'cache_key': key,
        'cache_type': type,
        'payload': payload,
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      }, conflictAlgorithm: sqflite.ConflictAlgorithm.replace);
    } catch (error) {
      throw _asLocalDbException('Gagal menyimpan cache.', error);
    }
  }

  @override
  Future<void> putJson({
    required String key,
    required String type,
    required Object? payload,
  }) async {
    try {
      await put(key: key, type: type, payload: jsonEncode(payload));
    } on JsonUnsupportedObjectError catch (error) {
      throw LocalDbException(
        'Data cache tidak dapat diubah menjadi JSON.',
        cause: error,
      );
    }
  }

  Future<String?> get(String key) async {
    _validateKey(key);
    try {
      final database = await _database();
      final rows = await database.query(
        _tableName,
        columns: <String>['payload'],
        where: 'cache_key = ?',
        whereArgs: <Object>[key],
        limit: 1,
      );
      if (rows.isEmpty) return null;
      return rows.first['payload']?.toString();
    } catch (error) {
      throw _asLocalDbException('Gagal membaca cache.', error);
    }
  }

  @override
  Future<Object?> getJson(String key) async {
    final payload = await get(key);
    if (payload == null) return null;
    try {
      return jsonDecode(payload);
    } on FormatException catch (error) {
      throw LocalDbException(
        'Data cache rusak dan bukan JSON yang valid.',
        cause: error,
      );
    }
  }

  @override
  Future<void> delete(String key) async {
    _validateKey(key);
    try {
      final database = await _database();
      await database.delete(
        _tableName,
        where: 'cache_key = ?',
        whereArgs: <Object>[key],
      );
    } catch (error) {
      throw _asLocalDbException('Gagal menghapus cache.', error);
    }
  }

  Future<void> clearCache() async {
    try {
      final database = await _database();
      await database.delete(_tableName);
    } catch (error) {
      throw _asLocalDbException('Gagal membersihkan cache.', error);
    }
  }

  @override
  Future<void> clearAll() => clearCache();

  Future<void> close() async {
    final future = _databaseFuture;
    _databaseFuture = null;
    if (future == null) return;
    try {
      final database = await future;
      await database.close();
    } catch (error) {
      throw _asLocalDbException('Gagal menutup database lokal.', error);
    }
  }

  Future<sqflite.Database> _database() async {
    final existing = _databaseFuture;
    if (existing != null) return existing;

    final future = _openDatabase();
    _databaseFuture = future;
    try {
      return await future;
    } catch (_) {
      _databaseFuture = null;
      rethrow;
    }
  }

  Future<sqflite.Database> _openDatabase() async {
    try {
      final databasePath =
          _databasePath ??
          path.join(await sqflite.getDatabasesPath(), _databaseName);

      return await _databaseFactory.openDatabase(
        databasePath,
        options: sqflite.OpenDatabaseOptions(
          version: _version,
          onCreate: (database, version) async {
            await database.execute('''
              CREATE TABLE $_tableName (
                cache_key TEXT PRIMARY KEY NOT NULL,
                cache_type TEXT NOT NULL,
                payload TEXT NOT NULL,
                updated_at INTEGER NOT NULL
              )
            ''');
          },
          onUpgrade: (database, oldVersion, newVersion) async {
            if (oldVersion < 1) {
              await database.execute('''
                CREATE TABLE IF NOT EXISTS $_tableName (
                  cache_key TEXT PRIMARY KEY NOT NULL,
                  cache_type TEXT NOT NULL,
                  payload TEXT NOT NULL,
                  updated_at INTEGER NOT NULL
                )
              ''');
            }
          },
        ),
      );
    } catch (error) {
      throw _asLocalDbException('Gagal membuka database lokal.', error);
    }
  }

  void _validateKey(String key) {
    if (key.trim().isEmpty) {
      throw const LocalDbException('Key cache wajib diisi.');
    }
  }

  LocalDbException _asLocalDbException(String message, Object error) {
    if (error is LocalDbException) return error;
    return LocalDbException(message, cause: error);
  }
}
