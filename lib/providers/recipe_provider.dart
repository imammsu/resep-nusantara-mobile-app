import 'package:flutter/foundation.dart' hide Category;

import '../models/category.dart';
import '../models/recipe.dart';
import '../models/recipe_filter.dart';
import '../repositories/recipe_repository.dart';
import '../utils/firestore_error_message.dart';

class RecipeProvider extends ChangeNotifier {
  RecipeProvider(this._repository);

  final RecipeRepository _repository;

  String? _uid;
  String? _ownerName;
  List<Category> _categories = const <Category>[];
  List<Recipe> _apiRecipes = const <Recipe>[];
  List<Recipe> _communityRecipes = const <Recipe>[];
  List<Recipe> _myRecipes = const <Recipe>[];
  List<Recipe> _filteredRecipes = const <Recipe>[];
  RecipeFilter _filter = const RecipeFilter();
  Recipe? _detailRecipe;

  bool _isLoading = false;
  bool _isLoadingCategories = false;
  bool _isLoadingDetail = false;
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
  bool get isInitializing => _isInitializing;
  bool get exploreInitialized => _exploreInitialized;
  bool get hasActiveFilter => !_filter.isEmpty;
  int get activeFilterCount => _filter.activeCount;
  String? get errorMessage => _errorMessage;
  String? get apiErrorMessage => _apiErrorMessage;
  String? get communityErrorMessage => _communityErrorMessage;
  String? get detailErrorMessage => _detailErrorMessage;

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
      _filteredRecipes = const <Recipe>[];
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
      final loaded = await loadRecipes(refresh: refresh);
      _exploreInitialized = loaded || _apiRecipes.isNotEmpty;
      return loaded;
    } finally {
      _isInitializing = false;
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
    _isLoading = true;
    _errorMessage = null;
    _apiErrorMessage = null;
    _communityErrorMessage = null;
    notifyListeners();

    var loadedAnySource = false;
    try {
      try {
        final apiResult = await _repository.getAllApiRecipesResult(
          refresh: refresh,
        );
        _apiRecipes = apiResult.data;
        _apiErrorMessage = apiResult.warning;
        loadedAnySource = true;
      } catch (error) {
        _apiErrorMessage = firestoreErrorMessage(error);
      }

      try {
        final communityResult = await _repository.getCommunityRecipesResult(
          refresh: refresh,
        );
        _communityRecipes = communityResult.data;
        _communityErrorMessage = communityResult.warning;
        loadedAnySource = true;
      } catch (error) {
        _communityErrorMessage = firestoreErrorMessage(error);
      }

      _recomputeFilteredRecipes();
      if (!loadedAnySource && allRecipes.isEmpty) {
        _errorMessage = 'Resep tidak dapat dimuat.';
      }
      return loadedAnySource;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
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

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _myRecipes = await _repository.getMyRecipes(uid, refresh: refresh);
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
