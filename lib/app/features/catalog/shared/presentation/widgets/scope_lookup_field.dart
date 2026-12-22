import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_color_swatch/app_color_swatch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_state.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'catalog_entity_picker_field.dart';

class ScopeOption<T> {
  const ScopeOption(this.value, this.label, {this.swatchHex});
  final T value;
  final String label;
  final String? swatchHex;
}

/// Local lookup indexes are internal to the picker; real values remain typed.
class ScopeLookupField<T> extends StatefulWidget {
  const ScopeLookupField({
    super.key,
    required this.kind,
    required this.label,
    required this.options,
    required this.selected,
    required this.onChanged,
    this.readOnly = false,
  });
  final CatalogLookupKind kind;
  final AppKey label;
  final List<ScopeOption<T>> options;
  final Set<T> selected;
  final ValueChanged<Set<T>> onChanged;
  final bool readOnly;
  @override
  State<ScopeLookupField<T>> createState() => _ScopeLookupFieldState<T>();
}

class _ScopeLookupFieldState<T> extends State<ScopeLookupField<T>> {
  late final LookupPickerCubit _cubit;
  List<CatalogLookup> get _items => [
    for (var i = 0; i < widget.options.length; i++)
      CatalogLookup(id: i + 1, name: widget.options[i].label),
  ];
  @override
  void initState() {
    super.initState();
    _cubit = LookupPickerCubit.fromItems(kind: widget.kind, items: _items);
  }

  @override
  void didUpdateWidget(covariant ScopeLookupField<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.options, widget.options)) {
      _cubit.replaceLocalItems(_items);
    }
  }

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<LookupPickerCubit, LookupPickerState>(
        bloc: _cubit,
        builder: (context, state) => CatalogEntityPickerField<int>(
          options: [
            for (final item in state.items)
              if (item.id > 0 && item.id <= widget.options.length)
                AppEntityOption<int>(
                  value: item.id,
                  label: item.name,
                  leading: widget.kind == CatalogLookupKind.colors
                      ? AppColorSwatch(
                          hex: widget.options[item.id - 1].swatchHex,
                        )
                      : null,
                ),
          ],
          selectionMode: AppEntitySelectionMode.multi,
          label: widget.label.tr(context: context),
          selected: [
            for (var i = 0; i < widget.options.length; i++)
              if (widget.selected.contains(widget.options[i].value)) i + 1,
          ],
          showSelectAll: true,
          clearable: true,
          readOnly: widget.readOnly,
          onChanged: (ids) => widget.onChanged({
            for (final id in ids)
              if (id > 0 && id <= widget.options.length)
                widget.options[id - 1].value,
          }),
        ),
      );
}
