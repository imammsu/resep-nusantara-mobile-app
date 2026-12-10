enum RepositoryDataSource {
  remote,
  cache,
  seed,
}

class RepositoryResult<T> {
  const RepositoryResult({
    required this.data,
    required this.source,
    this.warning,
  });

  final T data;
  final RepositoryDataSource source;
  final String? warning;

  bool get isStale => source != RepositoryDataSource.remote;
}
