import 'package:flutter/foundation.dart';

import '../models/recipe.dart';
import '../repositories/recipe_repository.dart';
import '../utils/firestore_error_message.dart';

class RecipeProvider extends ChangeNotifier {
  RecipeProvider(this._repository);

  final RecipeRepository _repository;

  String? _uid;
  List<Recipe> _communityRecipes = const <Recipe>[];
  List<Recipe> _myRecipes = const <Recipe>[];
  bool _isLoading = false;
  String? _errorMessage;

  String? get uid => _uid;
  List<Recipe> get communityRecipes => _communityRecipes;
  List<Recipe> get myRecipes => _myRecipes;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  void setUid(String? uid) {
    if (_uid == uid) return;
    _uid = uid;
    _errorMessage = null;
    if (uid == null) {
      _communityRecipes = const <Recipe>[];
      _myRecipes = const <Recipe>[];
    }
    notifyListeners();
  }

  Future<bool> loadCommunityRecipes({int limit = 20}) async {
    return _run(() async {
      _communityRecipes = await _repository.getCommunityRecipes(limit: limit);
    });
  }

  Future<bool> loadMyRecipes() async {
    final uid = _uid;
    if (uid == null) return _fail('Anda belum masuk ke akun.');

    return _run(() async {
      _myRecipes = await _repository.getMyRecipes(uid);
    });
  }

  Future<bool> addRecipe(Recipe recipe) async {
    final uid = _uid;
    if (uid == null) return _fail('Anda belum masuk ke akun.');

    final prepared = recipe.copyWith(source: RecipeSource.user, ownerId: uid);
    return _run(() async {
      final id = await _repository.saveRecipe(prepared);
      final saved = prepared.copyWith(id: id);
      _myRecipes = <Recipe>[saved, ..._myRecipes];
      _communityRecipes = <Recipe>[saved, ..._communityRecipes];
    });
  }

  Future<bool> updateRecipe(Recipe recipe) async {
    final uid = _uid;
    if (uid == null) return _fail('Anda belum masuk ke akun.');
    if (recipe.ownerId != uid) {
      return _fail('Anda tidak memiliki izin mengubah resep ini.');
    }

    return _run(() async {
      await _repository.updateRecipe(recipe);
      _myRecipes = _replaceById(_myRecipes, recipe);
      _communityRecipes = _replaceById(_communityRecipes, recipe);
    });
  }

  Future<bool> deleteRecipe(String id) async {
    final uid = _uid;
    if (uid == null) return _fail('Anda belum masuk ke akun.');

    return _run(() async {
      await _repository.deleteRecipe(id);
      _myRecipes = _withoutId(_myRecipes, id);
      _communityRecipes = _withoutId(_communityRecipes, id);
    });
  }

  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }

  List<Recipe> _replaceById(List<Recipe> recipes, Recipe replacement) {
    return recipes
        .map((recipe) => recipe.id == replacement.id ? replacement : recipe)
        .toList(growable: false);
  }

  List<Recipe> _withoutId(List<Recipe> recipes, String id) {
    return recipes.where((recipe) => recipe.id != id).toList(growable: false);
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
