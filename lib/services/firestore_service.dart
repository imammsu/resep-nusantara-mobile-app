import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/favorite_item.dart';
import '../models/community_recipe_page.dart';
import '../models/note.dart';
import '../models/recipe.dart';
import '../models/user_profile.dart';
import '../repositories/data_sources.dart';

/// Firestore access layer for profiles, community recipes, favorites, and
/// personal notes.
///
/// This class does not notify UI state. Providers are responsible for loading,
/// error, and success state.
class FirestoreService
    implements CommunityDataSource, PersonalNotesDataSource {
  FirestoreService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection('pengguna');

  CollectionReference<Map<String, dynamic>> get _recipes =>
      _firestore.collection('resep');

  @override
  Future<UserProfile?> getProfile(String uid) async {
    final snapshot = await _users.doc(uid).get();
    final data = snapshot.data();
    if (!snapshot.exists || data == null) return null;
    return UserProfile.fromMap(<String, dynamic>{...data, 'uid': uid});
  }

  Stream<UserProfile?> profileStream(String uid) {
    return _users.doc(uid).snapshots().map((snapshot) {
      final data = snapshot.data();
      if (!snapshot.exists || data == null) return null;
      return UserProfile.fromMap(<String, dynamic>{...data, 'uid': uid});
    });
  }

  Future<void> updateProfile({
    required String uid,
    required String nama,
    required String telepon,
  }) {
    return _users.doc(uid).set(<String, dynamic>{
      'nama': nama,
      'telepon': telepon,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  @override
  Future<List<Recipe>> getCommunityRecipes({int limit = 20}) async {
    final snapshot = await _recipes
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .get();

    return snapshot.docs
        .map(
          (document) => Recipe.fromFirestoreMap(document.id, document.data()),
        )
        .toList(growable: false);
  }

  @override
  Future<CommunityRecipePage> getCommunityRecipesPage({
    int limit = 12,
    Object? startAfter,
  }) async {
    Query<Map<String, dynamic>> query = _recipes
        .orderBy('createdAt', descending: true)
        .limit(limit);
    if (startAfter is DocumentSnapshot<Map<String, dynamic>>) {
      query = query.startAfterDocument(startAfter);
    }

    final snapshot = await query.get();
    final items = snapshot.docs
        .map(
          (document) => Recipe.fromFirestoreMap(document.id, document.data()),
        )
        .toList(growable: false);
    return CommunityRecipePage(
      items: items,
      hasMore: items.length == limit,
      cursor: snapshot.docs.isEmpty ? startAfter : snapshot.docs.last,
    );
  }

  /// Fetches the current user's recipes without requiring a composite index.
  ///
  /// The query uses only ownerId and sorts the small result set in memory.
  @override
  Future<List<Recipe>> getMyRecipes(String uid) async {
    final snapshot = await _recipes.where('ownerId', isEqualTo: uid).get();
    final recipes = snapshot.docs
        .map(
          (document) => Recipe.fromFirestoreMap(document.id, document.data()),
        )
        .toList();

    recipes.sort((a, b) {
      final aDate = a.createdAt;
      final bDate = b.createdAt;
      if (aDate == null && bDate == null) return 0;
      if (aDate == null) return 1;
      if (bDate == null) return -1;
      return bDate.compareTo(aDate);
    });
    return List<Recipe>.unmodifiable(recipes);
  }

  @override
  Future<Recipe?> getCommunityRecipe(String id) async {
    final snapshot = await _recipes.doc(id).get();
    final data = snapshot.data();
    if (!snapshot.exists || data == null) return null;
    return Recipe.fromFirestoreMap(snapshot.id, data);
  }

  @override
  Future<String> createRecipe(Recipe recipe) async {
    _validateRecipeForWrite(recipe);
    final document = _recipes.doc();
    final data = recipe.toFirestoreMap()
      ..['ownerId'] = recipe.ownerId
      ..['createdAt'] = FieldValue.serverTimestamp()
      ..['updatedAt'] = FieldValue.serverTimestamp();

    await document.set(data);
    return document.id;
  }

  @override
  Future<void> updateRecipe(Recipe recipe) async {
    _validateRecipeForWrite(recipe);
    if (recipe.id.trim().isEmpty) {
      throw ArgumentError.value(recipe.id, 'recipe.id', 'ID wajib diisi.');
    }

    final data = recipe.toFirestoreMap()
      ..remove('createdAt')
      ..['updatedAt'] = FieldValue.serverTimestamp();
    await _recipes.doc(recipe.id).update(data);
  }

  @override
  Future<void> deleteRecipe(String recipeId) {
    if (recipeId.trim().isEmpty) {
      throw ArgumentError.value(recipeId, 'recipeId', 'ID wajib diisi.');
    }
    return _recipes.doc(recipeId).delete();
  }

  @override
  Future<List<FavoriteItem>> getFavorites(String uid) async {
    final snapshot = await _users
        .doc(uid)
        .collection('favorit')
        .orderBy('savedAt', descending: true)
        .get();

    return snapshot.docs
        .map(
          (document) => FavoriteItem.fromMap(<String, dynamic>{
            ...document.data(),
            'key': document.id,
          }),
        )
        .toList(growable: false);
  }

  @override
  Future<void> saveFavorite(String uid, FavoriteItem item) {
    return _users.doc(uid).collection('favorit').doc(item.key).set(
      <String, dynamic>{
        ...item.toMap(),
        'savedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }

  @override
  Future<void> removeFavorite(String uid, String key) {
    if (key.trim().isEmpty) {
      throw ArgumentError.value(key, 'key', 'Key wajib diisi.');
    }
    return _users.doc(uid).collection('favorit').doc(key).delete();
  }

  @override
  Future<Note?> getNote(String uid, String key) async {
    final snapshot = await _users.doc(uid).collection('catatan').doc(key).get();
    final data = snapshot.data();
    if (!snapshot.exists || data == null) return null;
    return Note.fromMap(<String, dynamic>{...data, 'key': key});
  }

  @override
  Future<List<Note>> getNotes(String uid) async {
    final snapshot = await _users
        .doc(uid)
        .collection('catatan')
        .orderBy('updatedAt', descending: true)
        .get();
    return snapshot.docs
        .map((document) => Note.fromMap({...document.data(), 'key': document.id}))
        .toList(growable: false);
  }

  @override
  Future<void> saveNote(String uid, String key, String text) {
    if (key.trim().isEmpty) {
      throw ArgumentError.value(key, 'key', 'Key wajib diisi.');
    }
    return _users.doc(uid).collection('catatan').doc(key).set(<String, dynamic>{
      'key': key,
      'text': text,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  @override
  Future<void> saveNoteEntry(String uid, Note note) {
    if (note.key.trim().isEmpty) {
      throw ArgumentError.value(note.key, 'key', 'Key wajib diisi.');
    }
    return _users
        .doc(uid)
        .collection('catatan')
        .doc(note.key)
        .set(<String, dynamic>{
          ...note.toMap(),
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
  }

  @override
  Future<void> deleteNote(String uid, String key) {
    if (key.trim().isEmpty) {
      throw ArgumentError.value(key, 'key', 'Key wajib diisi.');
    }
    return _users.doc(uid).collection('catatan').doc(key).delete();
  }

  void _validateRecipeForWrite(Recipe recipe) {
    if (recipe.source != RecipeSource.user) {
      throw ArgumentError('Hanya resep komunitas yang dapat disimpan.');
    }
    if (recipe.ownerId == null || recipe.ownerId!.trim().isEmpty) {
      throw ArgumentError('ownerId wajib diisi.');
    }
    if (recipe.name.trim().isEmpty) {
      throw ArgumentError('Nama resep wajib diisi.');
    }
    if (recipe.ingredientGroups.every((group) => group.ingredients.isEmpty)) {
      throw ArgumentError('Resep harus memiliki minimal satu bahan.');
    }
    if (recipe.steps.isEmpty) {
      throw ArgumentError('Resep harus memiliki minimal satu langkah.');
    }
  }
}
