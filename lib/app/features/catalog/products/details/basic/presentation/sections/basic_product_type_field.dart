import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/contracts/quick_create/quick_create_specs.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_quick_create_dialog/app_quick_create_dialog.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/quick_create/product_quick_create_key_resolver.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_state.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/localization/basic_keys.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';

class BasicProductTypeField extends StatelessWidget {
  const BasicProductTypeField({
    super.key,
    required this.cubit,
    required this.selectedId,
    required this.selectedName,
    required this.enabled,
    required this.readOnly,
    required this.canQuickAdd,
    required this.onChanged,
  });

  final LookupPickerCubit cubit;
  final int selectedId;
  final String? selectedName;
  final bool enabled;
  final bool readOnly;
  final bool canQuickAdd;
  final ValueChanged<CatalogLookup> onChanged;

  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<LookupPickerCubit, LookupPickerState>(
    bloc: cubit,
    builder: (context, state) => AppEntityPicker<int>(
      options: [
        for (final item in state.items)
          AppEntityOption<int>(
            value: item.id,
            label: item.name,
            code: item.code,
          ),
        if (selectedId > 0 && !state.items.any((item) => item.id == selectedId))
          AppEntityOption<int>(value: selectedId, label: selectedName ?? ''),
      ],
      selectionMode: AppEntitySelectionMode.single,
      selected: selectedId > 0 ? [selectedId] : null,
      label: ProductBasicKeys.productTypeLabel.tr(context: context),
      enabled: enabled,
      readOnly: readOnly,
      clearable: false,
      isLoading:
          state.status == LookupPickerStatus.loading ||
          state.status == LookupPickerStatus.loadingMore,
      loadError: state.failure?.messageKey.tr(context: context),
      onRetry: readOnly ? null : cubit.retry,
      hasMore: state.hasMore,
      onLoadMore: cubit.loadMore,
      onSearchChanged: readOnly ? null : cubit.searchImmediately,
      canQuickAdd:
          canQuickAdd &&
          enabled &&
          !readOnly &&
          cubit.quickCreateContract != null,
      quickAdd:
          canQuickAdd &&
              enabled &&
              !readOnly &&
              cubit.quickCreateContract != null
          ? AppEntityQuickAdd<int>(
              label: ProductQuickCreateKeyResolver.nameLabel(
                QuickCreateSpecs.productType,
              ).tr(context: context),
              onAdd: (dialogContext, name) async {
                final contract = cubit.quickCreateContract;
                if (contract == null) return null;
                final created = await AppQuickCreateDialog.show(
                  dialogContext,
                  initialName: name,
                  titleKey: ProductQuickCreateKeyResolver.title(
                    QuickCreateSpecs.productType,
                  ),
                  nameLabelKey: ProductQuickCreateKeyResolver.nameLabel(
                    QuickCreateSpecs.productType,
                  ),
                  codeLabelKey: ProductQuickCreateKeyResolver.codeLabel(
                    QuickCreateSpecs.productType,
                  ),
                  onSave: contract.create,
                );
                if (created == null) return null;
                final item = CatalogLookup(
                  id: created.id,
                  name: created.name,
                  code: created.code,
                );
                cubit.insertCreated(item);
                return AppEntityOption<int>(
                  value: item.id,
                  label: item.name,
                  code: item.code,
                );
              },
            )
          : null,
      filters: state.hasMore
          ? null
          : [
              AppEntityFilter<int>(
                id: 'product_type_code',
                label: ProductBasicKeys.productTypeCodeFilter.tr(
                  context: context,
                ),
                values: [
                  AppEntityFilterValue<int>(
                    id: 'with_code',
                    label: ProductBasicKeys.lookupHasCode.tr(context: context),
                    matches: (option) =>
                        option.code?.trim().isNotEmpty ?? false,
                  ),
                  AppEntityFilterValue<int>(
                    id: 'without_code',
                    label: ProductBasicKeys.lookupWithoutCode.tr(
                      context: context,
                    ),
                    matches: (option) => option.code?.trim().isNotEmpty != true,
                  ),
                ],
              ),
            ],
      sorts: state.hasMore
          ? null
          : [
              AppEntitySort<int>(
                id: 'product_type_name',
                label: ProductBasicKeys.productTypeSortName.tr(
                  context: context,
                ),
                compare: (a, b) =>
                    a.label.toLowerCase().compareTo(b.label.toLowerCase()),
              ),
              AppEntitySort<int>(
                id: 'product_type_code',
                label: ProductBasicKeys.productTypeSortCode.tr(
                  context: context,
                ),
                compare: (a, b) => (a.code ?? '').toLowerCase().compareTo(
                  (b.code ?? '').toLowerCase(),
                ),
              ),
            ],
      onChanged: (values) {
        if (values.isEmpty) return;
        final id = values.first;
        for (final item in cubit.state.items) {
          if (item.id == id) {
            onChanged(item);
            return;
          }
        }
        onChanged(CatalogLookup(id: id, name: selectedName ?? ''));
      },
    ),
  );
}
