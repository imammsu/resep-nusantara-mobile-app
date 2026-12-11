import 'package:flutter/foundation.dart' hide Category;

import '../models/category.dart';
import '../models/recipe.dart';
import '../models/recipe_filter.dart';
import '../repositories/recipe_repository.dart';
import '../utils/firestore_error_message.dart';

class RecipeProvider extends ChangeNotifier {
  RecipeProvider(this._repository);

  static const int pageSize = 12;

  final RecipeRepository _repository;

  String? _uid;
  String? _ownerName;
  List<Category> _categories = const <Category>[];
  List<Recipe> _apiRecipes = const <Recipe>[];
  List<Recipe> _communityRecipes = const <Recipe>[];
  List<Recipe> _myRecipes = const <Recipe>[];
  bool _myRecipesLoaded = false;
  bool _isLoadingMyRecipes = false;
  List<Recipe> _filteredRecipes = const <Recipe>[];
  List<Recipe> _allCommunityExploreRecipes = const <Recipe>[];
  List<Recipe> _allApiExploreRecipes = const <Recipe>[];
  bool _communityHasMore = true;
  Object? _communityCursor;
  bool _apiHasMore = true;
  int _nextApiPage = 1;
  int? _apiTotalItems;
  int _currentPage = 1;
  int? _totalPages;
  bool _hasNextPage = false;
  bool _hasPreviousPage = false;
  RecipeFilter _filter = const RecipeFilter();
  Recipe? _detailRecipe;

  bool _isLoading = false;
  bool _isLoadingCategories = false;
  bool _isLoadingDetail = false;
  bool _isLoadingPage = false;
  bool _isInitializing = false;
  bool _exploreInitialized = false;
  String? _errorMessage;
  String? _apiErrorMessage;
  String? _communityErrorMessage;
  String? _detailErrorMessage;

  String? get uid => _uid;
  String? get ownerName => _ownerName;
  List<Category> get categories => _categories;
  List<Recipe> get apiRecipes => _apiRecipes;
  List<Recipe> get communityRecipes => _communityRecipes;
  List<Recipe> get myRecipes => _myRecipes;
  List<Recipe> get allRecipes => <Recipe>[..._communityRecipes, ..._apiRecipes];
  List<Recipe> get filteredRecipes => _filteredRecipes;
  RecipeFilter get filter => _filter;
  Recipe? get detailRecipe => _detailRecipe;
  bool get isLoading => _isLoading;
  bool get isLoadingCategories => _isLoadingCategories;
  bool get isLoadingDetail => _isLoadingDetail;
  bool get isLoadingPage => _isLoadingPage;
  bool get isInitializing => _isInitializing;
  bool get exploreInitialized => _exploreInitialized;
  bool get hasActiveFilter => !_filter.isEmpty;
  int get activeFilterCount => _filter.activeCount;
  String? get errorMessage => _errorMessage;
  String? get apiErrorMessage => _apiErrorMessage;
  String? get communityErrorMessage => _communityErrorMessage;
  String? get detailErrorMessage => _detailErrorMessage;
  int get currentPage => _currentPage;
  int? get totalPages => _totalPages;
  bool get hasNextPage => _hasNextPage;
  bool get hasPreviousPage => _hasPreviousPage;

  void setUser({required String? uid, String? ownerName}) {
    final userChanged = _uid != uid;
    final nameChanged = _ownerName != ownerName;
    if (!userChanged && !nameChanged) return;

    _uid = uid;
    _ownerName = ownerName;
    _errorMessage = null;
    if (userChanged) {
      _categories = const <Category>[];
      _apiRecipes = const <Recipe>[];
      _communityRecipes = const <Recipe>[];
      _myRecipes = const <Recipe>[];
      _myRecipesLoaded = false;
      _filteredRecipes = const <Recipe>[];
      _resetExplorePagination();
      _filter = const RecipeFilter();
      _detailRecipe = null;
      _exploreInitialized = false;
    }
    notifyListeners();
  }

  /// Kept as a compatibility adapter for callers that only have a UID.
  void setUid(String? uid) {
    setUser(uid: uid, ownerName: _ownerName);
  }

  Future<bool> initializeExplore({bool refresh = false}) async {
    if (_isInitializing) return false;
    if (_exploreInitialized && !refresh) return true;

    _isInitializing = true;
    notifyListeners();
    try {
      await loadCategories(refresh: refresh);
      final loaded = await loadExplorePage(page: 1, refresh: refresh);
      return loaded;
    } finally {
      _isInitializing = false;
      notifyListeners();
    }
  }

  Future<bool> loadExplorePage({int page = 1, bool refresh = false}) async {
    if (page < 1 || _isLoadingPage) return false;

    _isLoadingPage = true;
    _isLoading = true;
    if (refresh) {
      _resetExplorePagination();
      _apiErrorMessage = null;
      _communityErrorMessage = null;
      _errorMessage = null;
    }
    notifyListeners();

    var loadedAnySource = false;
    try {
      try {
        final beforeCount = _allCommunityExploreRecipes.length;
        await _ensureCommunityItems(page * pageSize);
        loadedAnySource =
            loadedAnySource || _allCommunityExploreRecipes.length > beforeCount;
      } catch (error) {
        _communityErrorMessage = firestoreErrorMessage(error);
        _communityHasMore = false;
      }

      final requiredItems = page * pageSize;
      await _ensureApiItems(
        requiredItems - _allCommunityExploreRecipes.length,
        refresh: refresh,
      );
      loadedAnySource = loadedAnySource || _allApiExploreRecipes.isNotEmpty;

      final combined = <Recipe>[
        ..._allCommunityExploreRecipes,
        ..._allApiExploreRecipes,
      ];
      final start = (page - 1) * pageSize;
      if (start >= combined.length && combined.isNotEmpty) {
        _errorMessage = 'Halaman resep berikutnya belum tersedia.';
        return false;
      }

      final end = (start + pageSize).clamp(0, combined.length);
      final current = combined.sublist(start, end);
      _currentPage = page;
      _hasPreviousPage = page > 1;
      _hasNextPage = end < combined.length || _communityHasMore || _apiHasMore;
      final totalItems = _communityHasMore || _apiTotalItems == null
          ? null
          : _apiTotalItems! + _allCommunityExploreRecipes.length;
      _totalPages = totalItems == null ? null : (totalItems / pageSize).ceil();
      _setCurrentPageRecipes(current);
      _exploreInitialized = true;

      if (!loadedAnySource && current.isEmpty) {
        _errorMessage = 'Resep tidak dapat dimuat.';
      }
      return current.isNotEmpty || loadedAnySource;
    } catch (error) {
      _apiErrorMessage ??= firestoreErrorMessage(error);
      if (_apiRecipes.isEmpty && _communityRecipes.isEmpty) {
        _errorMessage = 'Resep tidak dapat dimuat.';
      }
      return false;
    } finally {
      _isLoadingPage = false;
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> loadCategories({bool refresh = false}) async {
    _isLoadingCategories = true;
    _apiErrorMessage = null;
    notifyListeners();
    try {
      final result = await _repository.getCategoriesResult(refresh: refresh);
      _categories = result.data;
      if (result.warning != null) _apiErrorMessage = result.warning;
      return true;
    } catch (error) {
      _apiErrorMessage = firestoreErrorMessage(error);
      return false;
    } finally {
      _isLoadingCategories = false;
      notifyListeners();
    }
  }

  Future<bool> loadRecipes({bool refresh = false}) async {
    return loadExplorePage(page: 1, refresh: refresh);
  }

  Future<bool> loadCommunityRecipes({
    int limit = 20,
    bool refresh = false,
  }) async {
    _isLoading = true;
    _communityErrorMessage = null;
    notifyListeners();
    try {
      final result = await _repository.getCommunityRecipesResult(
        limit: limit,
        refresh: refresh,
      );
      _communityRecipes = result.data;
      _allCommunityExploreRecipes = result.data;
      _communityHasMore = false;
      _communityCursor = null;
      _communityErrorMessage = result.warning;
      _recomputeFilteredRecipes();
      return true;
    } catch (error) {
      _communityErrorMessage = firestoreErrorMessage(error);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> loadMyRecipes({bool refresh = false}) async {
    final uid = _uid;
    if (uid == null) return _fail('Anda belum masuk ke akun.');
    if (_myRecipesLoaded && !refresh) return true;
    if (_isLoadingMyRecipes) return false;

    _isLoadingMyRecipes = true;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _myRecipes = await _repository.getMyRecipes(uid, refresh: refresh);
      _myRecipesLoaded = true;
      return true;
    } catch (error) {
      _errorMessage = firestoreErrorMessage(error);
      return false;
    } finally {
      _isLoadingMyRecipes = false;
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> clearLocalCache() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await _repository.clearLocalCache();
      return true;
    } catch (error) {
      _errorMessage = firestoreErrorMessage(error);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<Recipe?> loadDetail({
    required RecipeSource source,
    required String id,
    bool refresh = false,
  }) async {
    _isLoadingDetail = true;
    _detailErrorMessage = null;
    _detailRecipe = null;
    notifyListeners();
    try {
      _detailRecipe = await _repository.getRecipeDetail(
        source: source,
        id: id,
        refresh: refresh,
      );
      return _detailRecipe;
    } catch (error) {
      _detailErrorMessage = firestoreErrorMessage(error);
      return null;
    } finally {
      _isLoadingDetail = false;
      notifyListeners();
    }
  }

  void applyFilter(RecipeFilter filter) {
    _filter = filter;
    _recomputeFilteredRecipes();
    notifyListeners();
  }

  void resetFilter() {
    applyFilter(const RecipeFilter());
  }

  Future<bool> addRecipe(Recipe recipe) async {
    final uid = _uid;
    if (uid == null) return _fail('Anda belum masuk ke akun.');

    final prepared = recipe.copyWith(
      source: RecipeSource.user,
      ownerId: uid,
      ownerName: recipe.ownerName ?? _ownerName,
    );
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final id = await _repository.saveRecipe(prepared);
      final saved = prepared.copyWith(id: id);
      _myRecipes = <Recipe>[saved, ..._myRecipes];
      _myRecipesLoaded = true;
      _communityRecipes = <Recipe>[saved, ..._communityRecipes];
      _recomputeFilteredRecipes();
      return true;
    } catch (error) {
      _errorMessage = firestoreErrorMessage(error);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> updateRecipe(Recipe recipe) async {
    final uid = _uid;
    if (uid == null) return _fail('Anda belum masuk ke akun.');
    if (recipe.ownerId != uid) {
      return _fail('Anda tidak memiliki izin mengubah resep ini.');
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await _repository.updateRecipe(recipe);
      _myRecipes = _replaceById(_myRecipes, recipe);
      _communityRecipes = _replaceById(_communityRecipes, recipe);
      _recomputeFilteredRecipes();
      return true;
    } catch (error) {
      _errorMessage = firestoreErrorMessage(error);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> deleteRecipe(String id) async {
    final uid = _uid;
    if (uid == null) return _fail('Anda belum masuk ke akun.');

    final target = <Recipe>[
      ..._myRecipes,
      ..._communityRecipes,
    ].where((recipe) => recipe.id == id).firstOrNull;
    if (target != null && target.ownerId != uid) {
      return _fail('Anda tidak memiliki izin menghapus resep ini.');
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await _repository.deleteRecipe(id);
      _myRecipes = _withoutId(_myRecipes, id);
      _communityRecipes = _withoutId(_communityRecipes, id);
      _recomputeFilteredRecipes();
      return true;
    } catch (error) {
      _errorMessage = firestoreErrorMessage(error);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void clearError() {
    _errorMessage = null;
    _apiErrorMessage = null;
    _communityErrorMessage = null;
    _detailErrorMessage = null;
    notifyListeners();
  }

  Future<void> _ensureApiItems(
    int requiredItems, {
    bool refresh = false,
  }) async {
    if (requiredItems <= _allApiExploreRecipes.length) return;

    while (_allApiExploreRecipes.length < requiredItems && _apiHasMore) {
      final result = await _repository.getApiRecipesPageResult(
        page: _nextApiPage,
        limit: pageSize,
        refresh: refresh,
      );
      final existingIds = _allApiExploreRecipes
          .map((recipe) => recipe.id)
          .toSet();
      final newItems = result.data.items
          .where((recipe) => existingIds.add(recipe.id))
          .toList(growable: false);
      _allApiExploreRecipes = <Recipe>[..._allApiExploreRecipes, ...newItems];
      _apiTotalItems = result.data.totalItems ?? _apiTotalItems;
      _apiHasMore = result.data.hasNextPage;
      _nextApiPage = result.data.currentPage + 1;
      _apiErrorMessage = result.warning;

      if (result.data.items.isEmpty) break;
    }
  }

  Future<void> _ensureCommunityItems(int requiredItems) async {
    while (_allCommunityExploreRecipes.length < requiredItems &&
        _communityHasMore) {
      final result = await _repository.getCommunityRecipesPageResult(
        limit: pageSize,
        startAfter: _communityCursor,
      );
      final existingIds = _allCommunityExploreRecipes
          .map((recipe) => recipe.id)
          .toSet();
      final newItems = result.data.items
          .where((recipe) => existingIds.add(recipe.id))
          .toList(growable: false);
      _allCommunityExploreRecipes = <Recipe>[
        ..._allCommunityExploreRecipes,
        ...newItems,
      ];
      _communityCursor = result.data.cursor;
      _communityHasMore = result.data.hasMore;
      _communityErrorMessage = result.warning;

      if (result.data.items.isEmpty) break;
    }
  }

  void _setCurrentPageRecipes(List<Recipe> recipes) {
    _communityRecipes = recipes
        .where((recipe) => recipe.source == RecipeSource.user)
        .toList(growable: false);
    _apiRecipes = recipes
        .where((recipe) => recipe.source == RecipeSource.api)
        .toList(growable: false);
    _recomputeFilteredRecipes();
  }

  void _resetExplorePagination() {
    _allCommunityExploreRecipes = const <Recipe>[];
    _allApiExploreRecipes = const <Recipe>[];
    _communityHasMore = true;
    _communityCursor = null;
    _apiHasMore = true;
    _nextApiPage = 1;
    _apiTotalItems = null;
    _currentPage = 1;
    _totalPages = null;
    _hasNextPage = false;
    _hasPreviousPage = false;
    _communityRecipes = const <Recipe>[];
    _apiRecipes = const <Recipe>[];
  }

  void _recomputeFilteredRecipes() {
    _filteredRecipes = allRecipes
        .where(_filter.matches)
        .toList(growable: false);
  }

  List<Recipe> _replaceById(List<Recipe> recipes, Recipe replacement) {
    return recipes
        .map((recipe) => recipe.id == replacement.id ? replacement : recipe)
        .toList(growable: false);
  }

  List<Recipe> _withoutId(List<Recipe> recipes, String id) {
    return recipes.where((recipe) => recipe.id != id).toList(growable: false);
  }

  bool _fail(String message) {
    _errorMessage = message;
    notifyListeners();
    return false;
  }
}
