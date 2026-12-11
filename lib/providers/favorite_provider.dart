import 'package:flutter/foundation.dart';

import '../models/favorite_item.dart';
import '../models/recipe.dart';
import '../repositories/favorite_repository.dart';
import '../utils/firestore_error_message.dart';

class FavoriteProvider extends ChangeNotifier {
  FavoriteProvider(this._repository);

  final FavoriteRepository _repository;

  String? _uid;
  List<FavoriteItem> _favorites = const <FavoriteItem>[];
  bool _isLoading = false;
  bool _isLoadingFavorites = false;
  bool _favoritesLoaded = false;
  String? _errorMessage;

  List<FavoriteItem> get favorites => _favorites;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  void setUid(String? uid) {
    if (_uid == uid) return;
    _uid = uid;
    _favorites = const <FavoriteItem>[];
    _favoritesLoaded = false;
    _errorMessage = null;
    notifyListeners();
  }

  bool isFavorite(String key) {
    return _favorites.any((item) => item.key == key);
  }

  Future<bool> loadFavorites({bool forceRefresh = false}) async {
    final uid = _uid;
    if (uid == null) return _fail('Anda belum masuk ke akun.');
    if (_favoritesLoaded && !forceRefresh) return true;
    if (_isLoadingFavorites) return false;

    _isLoadingFavorites = true;
    final loaded = await _run(() async {
      _favorites = await _repository.getFavorites(uid);
      _favoritesLoaded = true;
    });
    _isLoadingFavorites = false;
    return loaded;
  }

  Future<bool> toggleFavorite(Recipe recipe) async {
    final uid = _uid;
    if (uid == null) return _fail('Anda belum masuk ke akun.');

    final key = recipe.favoriteKey;
    final existing = _favorites.any((item) => item.key == key);
    return _run(() async {
      if (existing) {
        await _repository.removeFavorite(uid, key);
        _favorites = _favorites
            .where((item) => item.key != key)
            .toList(growable: false);
      } else {
        final item = FavoriteItem.fromRecipe(recipe);
        await _repository.saveFavorite(uid, item);
        _favorites = <FavoriteItem>[item, ..._favorites];
      }
    });
  }

  Future<bool> removeFavorite(String key) async {
    final uid = _uid;
    if (uid == null) return _fail('Anda belum masuk ke akun.');

    return _run(() async {
      await _repository.removeFavorite(uid, key);
      _favorites = _favorites
          .where((item) => item.key != key)
          .toList(growable: false);
    });
  }

  Future<bool> _run(Future<void> Function() action) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await action();
      return true;
    } catch (error) {
      _errorMessage = firestoreErrorMessage(error);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  bool _fail(String message) {
    _errorMessage = message;
    notifyListeners();
    return false;
  }
}
