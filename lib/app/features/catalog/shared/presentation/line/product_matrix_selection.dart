import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import '../tasks/product_task_keys.dart';

/// A single source of truth for cell, colour and size selections.
class ProductMatrixSelection {
  final _ids = <int>{};

  Set<int> get ids => Set.unmodifiable(_ids);

  bool containsAll(Set<int> ids) => ids.isNotEmpty && _ids.containsAll(ids);

  void toggle(Set<int> ids) {
    if (containsAll(ids)) {
      _ids.removeAll(ids);
    } else {
      _ids.addAll(ids);
    }
  }

  void retain(Iterable<int> ids) => _ids.retainAll(ids);

  void clear() => _ids.clear();
}

class ProductMatrixSelectButton extends StatelessWidget {
  const ProductMatrixSelectButton({
    super.key,
    required this.label,
    required this.selected,
    required this.onPressed,
  });

  final String label;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    child: AppButton.raw(
      label,
      variant: selected ? AppButtonVariant.secondary : AppButtonVariant.text,
      icon: selected ? AppIcons.check : null,
      onPressed: onPressed,
    ),
  );
}

class ProductMatrixActionBar extends StatelessWidget {
  const ProductMatrixActionBar({
    super.key,
    required this.selection,
    required this.onEditPrice,
    required this.onEditCost,
    required this.onClear,
  });

  final Set<int> selection;
  final ValueChanged<Set<int>>? onEditPrice;
  final ValueChanged<Set<int>>? onEditCost;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) => Wrap(
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: context.ui.spacing.sm,
    runSpacing: context.ui.spacing.xs,
    children: [
      AppText.raw(
        ProductTaskKeys.selectedVariants.tr(
          context: context,
          namedArgs: {'count': '${selection.length}'},
        ),
      ),
      if (onEditPrice case final edit?)
        AppButton(ProductTaskKeys.editPrice, onPressed: () => edit(selection)),
      if (onEditCost case final edit?)
        AppButton(
          ProductTaskKeys.editCost,
          variant: onEditPrice == null
              ? AppButtonVariant.primary
              : AppButtonVariant.secondary,
          onPressed: () => edit(selection),
        ),
      AppButton(
        CommonKeys.cancel,
        variant: AppButtonVariant.text,
        onPressed: onClear,
      ),
    ],
  );
}
