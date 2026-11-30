/// Feature-independent contract for launching a quick-create flow.
/// Implementations live in the application composition layer.
enum QuickCreateKind { brand, category, color }

abstract interface class QuickCreateLauncher {
  Future<int?> launch(QuickCreateKind kind);
}
