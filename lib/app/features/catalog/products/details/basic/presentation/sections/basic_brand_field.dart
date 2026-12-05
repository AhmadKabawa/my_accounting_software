import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/keys/quick_create_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_quick_create_dialog/app_quick_create_dialog.dart';
import 'package:accounting_software/app/features/catalog/brands/presentation/localization/brands_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/cubit/basic_lookup_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/localization/basic_keys.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';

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

  final BasicLookupCubit cubit;
  final int? selectedId;
  final String? selectedName;
  final bool readOnly;
  final bool canQuickAdd;
  final ValueChanged<CatalogLookup?> onChanged;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<BasicLookupCubit, BasicLookupState>(
      bloc: cubit,
      builder: (context, state) {
        final quickAddEnabled =
            canQuickAdd && !readOnly && cubit.quickCreateContract != null;
        return AppEntityPicker<int>(
          options: _options(context, state.items),
          selectionMode: AppEntitySelectionMode.single,
          selected: selectedId == null ? null : <int>[selectedId!],
          label: ProductBasicKeys.brandLabel.tr(context: context),
          readOnly: readOnly,
          clearable: true,
          isLoading: state.status == BasicLookupStatus.loading,
          loadError: state.failure?.messageKey.tr(context: context),
          onRetry: readOnly ? null : cubit.load,
          onSearchChanged: readOnly ? null : cubit.search,
          canQuickAdd: quickAddEnabled,
          quickAdd: quickAddEnabled
              ? AppEntityQuickAdd<int>(
                  label:
                      '${ProductBasicKeys.brandLabel.tr(context: context)} +',
                  onAdd: _quickAdd,
                )
              : null,
          onChanged: (values) {
            final id = values.isEmpty ? null : values.first;
            onChanged(_lookupFor(context, id, state.items));
          },
        );
      },
    );
  }

  Future<AppEntityOption<int>?> _quickAdd(
    BuildContext context,
    String name,
  ) async {
    final contract = cubit.quickCreateContract;
    if (contract == null) return null;

    final created = await AppQuickCreateDialog.show(
      context,
      initialName: name,
      titleKey: BrandsKeys.add,
      nameLabelKey: BrandsKeys.brandName,
      codeLabelKey: QuickCreateDialogKeys.codeOptional,
      onSave: contract.create,
    );
    if (created == null) return null;

    final lookup = CatalogLookup(id: created.id, name: created.name);
    cubit.insertCreated(lookup);
    return AppEntityOption<int>(
      value: created.id,
      label: created.name,
      code: created.code,
    );
  }

  List<AppEntityOption<int>> _options(
    BuildContext context,
    List<CatalogLookup> items,
  ) {
    final options = <AppEntityOption<int>>[
      for (final item in items)
        AppEntityOption<int>(value: item.id, label: item.name, code: item.code),
    ];
    final id = selectedId;
    final inItems = id != null && items.any((item) => item.id == id);
    if (id != null && !inItems) {
      options.add(
        AppEntityOption<int>(
          value: id,
          label: selectedName ?? CommonKeys.noValue.tr(context: context),
        ),
      );
    }
    return options;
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
        name: selectedName ?? CommonKeys.noValue.tr(context: context),
      );
    }
    return null;
  }
}
