# Kontrak Data Backend — Resep Nusantara

Dokumen ini menjadi acuan bersama Backend, Provider, dan UI.

## Identitas resep

| Sumber | `Recipe.source` | `Recipe.id` | Favorite/note key |
|---|---|---|---|
| REST API | `api` | slug resep | `api:{slug}` |
| Firestore | `user` | ID dokumen | `user:{idDokumen}` |

## Model utama

`Recipe` memiliki field:

```text
source, id, name, description, categorySlug, categoryName,
cuisineName, origin, difficulty, spicinessLevel, prepTimeMinutes,
cookTimeMinutes, servings, imageUrl, ingredientGroups, steps,
nutrition, ownerId, ownerName, createdAt, updatedAt, sourceName, sourceUrl
```

Angka dari API diparse secara toleran. `amount`, `calories`, `protein`,
`fat`, dan `carbohydrates` menggunakan `double?`. Nilai yang tidak tersedia
menjadi `null`.

Resep komunitas memakai satu `IngredientGroup` dengan nama `Bahan`.

## Firestore

```text
pengguna/{uid}
pengguna/{uid}/favorit/{key}
pengguna/{uid}/catatan/{key}
resep/{idResep}
```

Dokumen `resep` menyimpan bahan dan langkah sebagai array dalam dokumen yang
sama. `ownerId` dan `createdAt` tidak boleh berubah saat update.

Model `Recipe` menggunakan `ingredientGroups` di memori. Saat disimpan ke
Firestore, `Recipe.toFirestoreMap()` meratakan bahan menjadi field
`ingredients`. Saat dibaca, `Recipe.fromFirestoreMap()` membungkusnya kembali
ke satu grup bernama `Bahan`.

## Kontrak repository

```dart
Future<List<Category>> getCategories();
Future<List<Recipe>> getAllApiRecipes({bool refresh = false});
Future<Recipe> getApiRecipeDetail(String slug, {bool refresh = false});
Future<List<Recipe>> getCommunityRecipes({
  int limit = 20,
  bool refresh = false,
});
Future<List<Recipe>> getMyRecipes(String uid, {bool refresh = false});
Future<List<Recipe>> getExploreRecipes({bool refresh = false});
Future<String> saveRecipe(Recipe recipe);
Future<void> updateRecipe(Recipe recipe);
Future<void> deleteRecipe(String id);
Future<List<FavoriteItem>> getFavorites(String uid);
Future<void> saveFavorite(String uid, FavoriteItem item);
Future<void> removeFavorite(String uid, String key);
Future<Note?> getNote(String uid, String key);
Future<void> saveNote(String uid, String key, String text);
```

UI tidak memanggil service atau repository secara langsung. Alurnya:

```text
UI → Provider → Repository → Service
```

## Cache dan fallback

SQLite menggunakan key-value cache melalui tabel `cache_entries`. Repository
membaca cache terlebih dahulu, menyegarkan dari API/Firestore saat diminta, dan
menggunakan seed JSON bila daftar resep API tidak memiliki cache serta API
sedang gagal.
