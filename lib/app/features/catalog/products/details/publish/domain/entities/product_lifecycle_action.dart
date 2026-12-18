enum ProductLifecycleAction { publish, archive, restore }

class ProductLifecycleTransition {
  const ProductLifecycleTransition._();
  static String? targetStatus(
    String currentStatus,
    ProductLifecycleAction action,
  ) => switch ((currentStatus, action)) {
    ('draft', ProductLifecycleAction.publish) => 'published',
    ('draft', ProductLifecycleAction.archive) => 'archived',
    ('published', ProductLifecycleAction.archive) => 'archived',
    ('archived', ProductLifecycleAction.restore) => 'draft',
    _ => null,
  };
}
