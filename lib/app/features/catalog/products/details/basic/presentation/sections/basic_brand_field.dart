import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/contracts/quick_create/quick_create_specs.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/quick_create/product_quick_create_key_resolver.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_quick_create_dialog/app_quick_create_dialog.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_state.dart';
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
        final quickAddEnabled =
            canQuickAdd && !readOnly && cubit.quickCreateContract != null;
        return AppEntityPicker<int>(
          options: _options(context, state.items),
          selectionMode: AppEntitySelectionMode.single,
          selected: selectedId == null ? null : <int>[selectedId!],
          label: ProductBasicKeys.brandLabel.tr(context: context),
          readOnly: readOnly,
          clearable: true,
          isLoading:
              state.status == LookupPickerStatus.loading ||
              state.status == LookupPickerStatus.loadingMore,
          loadError: state.failure?.messageKey.tr(context: context),
          onRetry: readOnly ? null : cubit.retry,
          hasMore: state.hasMore,
          onLoadMore: cubit.loadMore,
          onSearchChanged: readOnly ? null : cubit.searchImmediately,
          canQuickAdd: quickAddEnabled,
          quickAdd: quickAddEnabled
              ? AppEntityQuickAdd<int>(
                  label:
                      '${ProductBasicKeys.brandLabel.tr(context: context)} +',
                  onAdd: _quickAdd,
                )
              : null,
          filters: state.hasMore
              ? null
              : <AppEntityFilter<int>>[
                  AppEntityFilter<int>(
                    id: 'brand_code',
                    label: ProductBasicKeys.brandCodeFilter.tr(
                      context: context,
                    ),
                    values: <AppEntityFilterValue<int>>[
                      AppEntityFilterValue<int>(
                        id: 'with_code',
                        label: ProductBasicKeys.brandHasCode.tr(
                          context: context,
                        ),
                        matches: (option) =>
                            option.code?.trim().isNotEmpty ?? false,
                      ),
                      AppEntityFilterValue<int>(
                        id: 'without_code',
                        label: ProductBasicKeys.brandWithoutCode.tr(
                          context: context,
                        ),
                        matches: (option) =>
                            option.code?.trim().isNotEmpty != true,
                      ),
                    ],
                  ),
                ],
          sorts: state.hasMore
              ? null
              : <AppEntitySort<int>>[
                  AppEntitySort<int>(
                    id: 'brand_name',
                    label: ProductBasicKeys.brandSortName.tr(context: context),
                    compare: (a, b) =>
                        a.label.toLowerCase().compareTo(b.label.toLowerCase()),
                  ),
                  AppEntitySort<int>(
                    id: 'brand_code',
                    label: ProductBasicKeys.brandSortCode.tr(context: context),
                    compare: (a, b) {
                      final byCode = (a.code ?? '').toLowerCase().compareTo(
                        (b.code ?? '').toLowerCase(),
                      );
                      return byCode != 0
                          ? byCode
                          : a.label.toLowerCase().compareTo(
                              b.label.toLowerCase(),
                            );
                    },
                  ),
                ],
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

  Future<AppEntityOption<int>?> _quickAdd(
    BuildContext context,
    String name,
  ) async {
    final contract = cubit.quickCreateContract;
    if (contract == null) return null;

    final created = await AppQuickCreateDialog.show(
      context,
      initialName: name,
      titleKey: ProductQuickCreateKeyResolver.title(QuickCreateSpecs.brand),
      nameLabelKey: ProductQuickCreateKeyResolver.nameLabel(
        QuickCreateSpecs.brand,
      ),
      codeLabelKey: ProductQuickCreateKeyResolver.codeLabel(
        QuickCreateSpecs.brand,
      ),
      onSave: contract.create,
    );
    if (created == null) return null;

    final lookup = CatalogLookup(
      id: created.id,
      name: created.name,
      code: created.code,
    );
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
