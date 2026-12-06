import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_state.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/localization/basic_keys.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_field_spec.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_picker_field.dart';

/// Brand quick-create is owned by this field; selection remains owned by the
/// product header section through [onChanged].
class BasicBrandField extends StatelessWidget {
  const BasicBrandField({
    super.key,
    required this.cubit,
    required this.selectedId,
    required this.selectedName,
    required this.readOnly,
    required this.canQuickAdd,
    required this.onChanged,
  });

  final LookupPickerCubit cubit;
  final int? selectedId;
  final String? selectedName;
  final bool readOnly;
  final bool canQuickAdd;
  final ValueChanged<CatalogLookup?> onChanged;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<LookupPickerCubit, LookupPickerState>(
      bloc: cubit,
      builder: (context, state) {
        final loading =
            state.status == LookupPickerStatus.loading ||
            state.status == LookupPickerStatus.loadingMore;
        return LookupPickerField(
          spec: LookupFieldSpec(
            kind: CatalogLookupKind.brands,
            labelKey: ProductBasicKeys.brandLabel,
            quickAddLabelKey: ProductBasicKeys.quickAddBrandLabel,
          ),
          cubit: cubit,
          value: selectedId == null ? const [] : [selectedId!],
          readOnly: readOnly,
          canManage: canQuickAdd,
          enabled: !loading,
          fallbackNames: selectedId == null
              ? const <int, String>{}
              : selectedName == null
              ? const <int, String>{}
              : <int, String>{selectedId!: selectedName!},
          onChanged: (values) {
            final id = values.isEmpty ? null : values.first;
            // The picker route may outlive the build that opened it. Resolve
            // against the Cubit's latest state, not a captured snapshot.
            onChanged(_lookupFor(context, id, cubit.state.items));
          },
        );
      },
    );
  }

  CatalogLookup? _lookupFor(
    BuildContext context,
    int? id,
    List<CatalogLookup> items,
  ) {
    if (id == null) return null;
    for (final item in items) {
      if (item.id == id) return item;
    }
    if (id == selectedId) {
      return CatalogLookup(
        id: id,
        name: selectedName ?? CommonKeys.noValue.tr() ,
      );
    }
    return null;
  }
}
