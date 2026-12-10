import '../exceptions/repository_exception.dart';
import '../models/favorite_item.dart';
import '../models/repository_result.dart';
import '../services/firestore_service.dart';
import '../services/local_db_service.dart';
import 'data_sources.dart';

class FavoriteRepository {
  FavoriteRepository({CommunityDataSource? firestore, CacheDataSource? cache})
    : _firestore = firestore ?? FirestoreService(),
      _cache = cache ?? LocalDbService();

  final CommunityDataSource _firestore;
  final CacheDataSource _cache;

  Future<List<FavoriteItem>> getFavorites(
    String uid, {
    bool refresh = false,
  }) async {
    return (await getFavoritesResult(uid, refresh: refresh)).data;
  }

  Future<RepositoryResult<List<FavoriteItem>>> getFavoritesResult(
    String uid, {
    bool refresh = false,
  }) async {
    final key = 'favorites:$uid';
    final cached = await _readCache(key);
    if (!refresh && cached != null) {
      return RepositoryResult(data: cached, source: RepositoryDataSource.cache);
    }

    try {
      final favorites = await _firestore.getFavorites(uid);
      await _writeCache(key, favorites);
      return RepositoryResult(
        data: favorites,
        source: RepositoryDataSource.remote,
      );
    } catch (error) {
      if (cached != null) {
        return RepositoryResult(
          data: cached,
          source: RepositoryDataSource.cache,
          warning: error.toString(),
        );
      }
      throw RepositoryException(
        'Favorit tidak tersedia dari Firestore atau cache.',
        cause: error,
      );
    }
  }

  Future<void> saveFavorite(String uid, FavoriteItem item) async {
    try {
      await _firestore.saveFavorite(uid, item);
      final current = await _readCache('favorites:$uid') ?? <FavoriteItem>[];
      final updated = <FavoriteItem>[
        item,
        ...current.where((favorite) => favorite.key != item.key),
      ];
      await _writeCache('favorites:$uid', updated);
    } catch (error) {
      throw RepositoryException('Favorit gagal disimpan.', cause: error);
    }
  }

  Future<void> removeFavorite(String uid, String key) async {
    try {
      await _firestore.removeFavorite(uid, key);
      final current = await _readCache('favorites:$uid');
      if (current != null) {
        await _writeCache(
          'favorites:$uid',
          current.where((item) => item.key != key).toList(growable: false),
        );
      }
    } catch (error) {
      throw RepositoryException('Favorit gagal dihapus.', cause: error);
    }
  }

  Future<List<FavoriteItem>?> _readCache(String key) async {
    try {
      final data = await _cache.getJson(key);
      if (data is! List) return null;
      return data
          .whereType<Map>()
          .map((item) => FavoriteItem.fromJson(Map<String, dynamic>.from(item)))
          .toList(growable: false);
    } catch (_) {
      return null;
    }
  }

  Future<void> _writeCache(String key, List<FavoriteItem> favorites) async {
    try {
      await _cache.putJson(
        key: key,
        type: 'favorites',
        payload: favorites.map((item) => item.toJson()).toList(),
      );
    } catch (_) {
      // Firestore remains the source of truth if local cache fails.
    }
  }
}
