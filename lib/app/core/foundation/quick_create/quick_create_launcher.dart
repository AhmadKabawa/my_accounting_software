/// Feature-independent contract for launching an in-screen quick-create flow.
/// Implementations live in the application composition layer.
enum QuickCreateKind {
  productType,
  brand,
  category,
  color,
  country,
  gender,
  unit,
  ageGroup,
  season,
  collection,
  sport,
  tag,
  material,
  fabricType,
  careInstruction,
}

abstract interface class QuickCreateLauncher {
  /// Opens the Core quick-create dialog for [kind] and returns its created ID.
  /// Returns null when the dialog is cancelled or the creation is unavailable.
  Future<int?> launch(QuickCreateKind kind);
}
