import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite_common_ffi/sqflite_ffi.dart' as ffi;
import 'package:resep_nusantara/exceptions/local_db_exception.dart';
import 'package:resep_nusantara/services/local_db_service.dart';

void main() {
  late Directory tempDirectory;
  late LocalDbService service;

  setUpAll(() {
    ffi.sqfliteFfiInit();
  });

  setUp(() async {
    tempDirectory = await Directory.systemTemp.createTemp('resep-nusantara-');
    service = LocalDbService(
      databaseFactory: ffi.databaseFactoryFfi,
      databasePath: path.join(tempDirectory.path, 'test.db'),
    );
  });

  tearDown(() async {
    await service.close();
    await tempDirectory.delete(recursive: true);
  });

  test('initializes idempotently and stores raw payload', () async {
    await service.init();
    await service.init();
    await service.put(
      key: 'categories',
      type: 'categories',
      payload: '[{"slug":"sup-soto"}]',
    );

    expect(await service.get('categories'), '[{"slug":"sup-soto"}]');
  });

  test('stores and reads JSON payload', () async {
    await service.putJson(
      key: 'api_recipes',
      type: 'api_recipes',
      payload: <Map<String, dynamic>>[
        <String, dynamic>{'id': 'rendang', 'servings': 4},
      ],
    );

    final result = await service.getJson('api_recipes');
    expect(result, isA<List<dynamic>>());
    expect((result! as List<dynamic>).single['id'], 'rendang');
    expect((result as List<dynamic>).single['servings'], 4);
  });

  test('replaces, deletes, and clears cache entries', () async {
    await service.put(
      key: 'api_recipe:rendang',
      type: 'api_recipe_detail',
      payload: '{"name":"Rendang"}',
    );
    await service.put(
      key: 'api_recipe:rendang',
      type: 'api_recipe_detail',
      payload: '{"name":"Rendang Baru"}',
    );

    expect(await service.get('api_recipe:rendang'), '{"name":"Rendang Baru"}');

    await service.delete('api_recipe:rendang');
    expect(await service.get('api_recipe:rendang'), isNull);

    await service.put(key: 'categories', type: 'categories', payload: '[]');
    await service.clearCache();
    expect(await service.get('categories'), isNull);
  });

  test('persists entries after closing and reopening', () async {
    final databasePath = path.join(tempDirectory.path, 'persistent.db');
    final first = LocalDbService(
      databaseFactory: ffi.databaseFactoryFfi,
      databasePath: databasePath,
    );
    await first.put(key: 'favorites:user-1', type: 'favorites', payload: '[]');
    await first.close();

    final second = LocalDbService(
      databaseFactory: ffi.databaseFactoryFfi,
      databasePath: databasePath,
    );
    expect(await second.get('favorites:user-1'), '[]');
    await second.close();
  });

  test('reports invalid JSON and invalid keys', () async {
    await service.put(key: 'broken', type: 'test', payload: '{invalid');

    expect(() => service.getJson('broken'), throwsA(isA<LocalDbException>()));
    expect(() => service.get(''), throwsA(isA<LocalDbException>()));
  });
}
