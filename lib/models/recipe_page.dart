import 'model_parsers.dart';

class RecipePage<T> {
  const RecipePage({
    required this.items,
    required this.currentPage,
    required this.totalItems,
    required this.totalPages,
    required this.hasNextPage,
    required this.hasPreviousPage,
  });

  final List<T> items;
  final int currentPage;
  final int? totalItems;
  final int? totalPages;
  final bool hasNextPage;
  final bool hasPreviousPage;

  factory RecipePage.fromApiResponse({
    required List<T> items,
    required Map<String, dynamic> response,
    required int requestedPage,
    required int requestedLimit,
  }) {
    final meta = mapOrEmpty(response['meta']);
    final currentPage = intOrNull(meta['page']) ?? requestedPage;
    final totalPages = intOrNull(meta['totalPages'] ?? meta['total_pages']);
    final hasNext = meta['hasNextPage'] ?? meta['has_next_page'];
    final hasPrevious = meta['hasPrevPage'] ?? meta['has_previous_page'];

    return RecipePage<T>(
      items: items,
      currentPage: currentPage,
      totalItems: intOrNull(meta['totalItems'] ?? meta['total_items']),
      totalPages: totalPages,
      hasNextPage:
          boolOrNull(hasNext) ??
          (totalPages != null
              ? currentPage < totalPages
              : items.length >= requestedLimit),
      hasPreviousPage: boolOrNull(hasPrevious) ?? currentPage > 1,
    );
  }
}
