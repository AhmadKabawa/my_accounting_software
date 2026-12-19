/// Deletes unreferenced product-image objects after a successful B-57 RPC.
abstract interface class ProductStorageCleanup {
  Future<void> deletePaths(List<String> paths);
}

class ProductStorageCleanupException implements Exception {
  const ProductStorageCleanupException(this.failedPaths);

  final List<String> failedPaths;

  @override
  String toString() =>
      'Product image cleanup failed for ${failedPaths.length} path(s).';
}
