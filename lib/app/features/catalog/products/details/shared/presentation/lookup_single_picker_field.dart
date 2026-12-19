import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_field_spec.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_picker_field.dart';

/// Single-selection adapter over [LookupPickerField].
///
/// The selected entity is resolved from the Cubit's cache when available;
/// [selectedName] is used only for the currently selected ID as a final
/// fallback for persisted values not present in the cache.
class LookupSinglePickerField extends StatelessWidget {
  const LookupSinglePickerField({
    super.key,
    required this.spec,
    required this.cubit,
    required this.selectedId,
    required this.selectedName,
    this.readOnly = false,
    this.enabled = true,
    this.loadErrorFallbackKey,
    required this.onChanged,
  });

  final LookupFieldSpec spec;
  final LookupPickerCubit cubit;
  final int? selectedId;
  final String? selectedName;
  final bool readOnly;
  final bool enabled;
  final AppKey? loadErrorFallbackKey;
  final ValueChanged<CatalogLookup?> onChanged;

  @override
  Widget build(BuildContext context) {
    return LookupPickerField(
      spec: spec.copyWith(
        selectionMode: LookupFieldSelectionMode.single,
        clearMaxSelected: true,
        clearable: spec.clearable,
      ),
      cubit: cubit,
      value: selectedId == null ? const <int>[] : [selectedId!],
      readOnly: readOnly,
      enabled: enabled,
      loadErrorFallbackKey: loadErrorFallbackKey,
      fallbackNames: selectedId == null || selectedName == null
          ? const <int, String>{}
          : {selectedId!: selectedName!},
      onChanged: (ids) {
        if (ids.isEmpty) {
          onChanged(null);
          return;
        }
        final id = ids.first;
        onChanged(
          cubit.resolve(id) ??
              CatalogLookup(
                id: id,
                name: id == selectedId ? selectedName ?? '' : '',
              ),
        );
      },
    );
  }
}
