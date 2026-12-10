class RepositoryException implements Exception {
  const RepositoryException(
    this.message, {
    this.cause,
  });

  final String message;
  final Object? cause;

  @override
  String toString() => message;
}
