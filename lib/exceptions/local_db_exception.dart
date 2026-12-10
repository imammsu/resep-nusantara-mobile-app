class LocalDbException implements Exception {
  const LocalDbException(this.message, {this.cause});

  final String message;
  final Object? cause;

  @override
  String toString() => message;
}
