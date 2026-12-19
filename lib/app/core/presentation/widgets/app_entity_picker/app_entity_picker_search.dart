part of 'app_entity_picker.dart';

class _MiniChip extends StatelessWidget {
  const _MiniChip({
    required this.label,
    this.leading,
    this.trailing,
    this.leadingSize,
  });

  final String label;
  final Widget? leading;
  final Widget? trailing;
  final double? leadingSize;

  @override
  Widget build(BuildContext context) {
    final scheme = context.ui.theme.colors;
    return Container(
      padding: context.ui.padding.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: scheme.secondaryContainer,
        borderRadius: context.ui.radius.sm,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (leading != null) ...[
            ExcludeSemantics(
              child: SizedBox.square(
                dimension: leadingSize ?? context.ui.icon.sm,
                child: leading,
              ),
            ),
            SizedBox(width: context.ui.spacing.xs),
          ],
          Flexible(
            child: Text(
              label,
              style: context.ui.text.of(AppTextType.labelMedium),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (trailing != null)
            ExcludeSemantics(
              child: SizedBox(
                width: context.ui.icon.sm,
                height: context.ui.icon.sm,
                child: trailing,
              ),
            ),
        ],
      ),
    );
  }
}

class _StatusView extends StatelessWidget {
  const _StatusView({required this.message, this.actionLabel, this.onAction});

  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final scheme = context.ui.theme.colors;
    // Scroll-safe: empty/error states used to overflow in a short body.
    return LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: box.maxHeight.isFinite ? box.maxHeight : 0.0,
          ),
          child: Center(child: _content(context, scheme)),
        ),
      ),
    );
  }

  Widget _content(BuildContext context, ColorScheme scheme) {
    return Padding(
      padding: context.ui.padding.all(AppSpacing.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: context.ui.text
                .of(AppTextType.bodyMedium)
                .copyWith(color: scheme.onSurfaceVariant),
          ),
          if (actionLabel != null && onAction != null) ...[
            SizedBox(height: context.ui.spacing.smMd),
            OutlinedButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ],
      ),
    );
  }
}

/// Tablet and desktop use a non-modal OverlayPortal anchored to the field.

List<AppEntityOption<V>> _mergeOptions<V>(
  List<AppEntityOption<V>> base,
  List<AppEntityOption<V>> extra,
) {
  final values = <V>{};
  final list = <AppEntityOption<V>>[];
  for (final option in base) {
    if (values.add(option.value)) list.add(option);
  }
  for (final option in extra) {
    if (values.add(option.value)) list.add(option);
  }
  return list;
}

AppEntityOption<V>? _findOption<V>(V value, List<AppEntityOption<V>> all) {
  for (final o in all) {
    if (o.value == value) return o;
  }
  return null;
}

bool _sameValues<V>(List<V> a, List<V> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

String _normalize(String input) => CatalogNameNormalizer.normalize(input);

/// 0 تطابق كامل، 1 بداية، 2 جزء من الاسم، 3 جزء من الكود، 4 لا تطابق في الحقول الأساسية.
int _matchScore<V>(AppEntityOption<V> o, String q) {
  final label = _normalize(o.label);
  final code = _normalize(o.code ?? '');
  if (label == q || code == q) return 0;
  if (label.startsWith(q) || code.startsWith(q)) return 1;
  if (label.contains(q)) return 2;
  if (code.contains(q)) return 3;
  return 4;
}

bool _matchesQuery<V>(AppEntityOption<V> o, String q) {
  if (_matchScore(o, q) < 4) return true;
  if (_normalize(o.subtitle ?? '').contains(q)) return true;
  return o.keywords.any((k) => _normalize(k).contains(q));
}
