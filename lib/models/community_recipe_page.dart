import 'recipe.dart';

/// One cursor-based page from the Firestore community recipe collection.
///
/// The cursor is intentionally opaque to the domain layer. Firestore owns its
/// concrete DocumentSnapshot type; the provider only keeps it for the current
/// session.
class CommunityRecipePage {
  const CommunityRecipePage({
    required this.items,
    required this.hasMore,
    this.cursor,
  });

  final List<Recipe> items;
  final bool hasMore;
  final Object? cursor;
}
