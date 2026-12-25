import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';

/// The one-tap value chooser used by quick edit and by the product page.
/// It only reports the choice; each caller keeps its own save behaviour.
class VariantChoiceField<T> extends StatelessWidget {
  const VariantChoiceField({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
    this.enabled = true,
  });

  final List<AppChipOption<T>> options;
  final T? selected;
  final ValueChanged<T?> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    ignoring: !enabled,
    child: AppChipSelect<T>(
      small: true,
      multiple: false,
      options: options,
      selected: selected == null ? const {} : {selected as T},
      onChanged: (next) => onChanged(next.firstOrNull),
    ),
  );
}
