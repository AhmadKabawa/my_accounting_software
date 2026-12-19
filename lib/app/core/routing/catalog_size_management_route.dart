/// Result returned by the central size-management flow to its caller.
class CatalogSizeManagementResult {
  const CatalogSizeManagementResult({this.groupId, this.sizeId});

  final int? groupId;
  final int? sizeId;
}

/// In-memory session carried through the CAT-07 size routes while the product
/// details page remains mounted underneath the route stack.
class CatalogSizeManagementSession {
  const CatalogSizeManagementSession({required this.onResult});

  final void Function(CatalogSizeManagementResult result) onResult;
}
