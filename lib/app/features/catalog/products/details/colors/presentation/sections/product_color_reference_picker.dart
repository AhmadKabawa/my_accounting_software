import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/foundation/quick_create/quick_create_launcher.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_field_spec.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_field_specs.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/quick_create_permissions.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/local_lookup_picker_field.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/domain/repositories/product_color_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/cubit/product_colors_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/localization/colors_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/quick_add/product_color_quick_add_coordinator.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/sections/product_color_editor_drafts.dart';

class ProductColorReferencePicker extends StatelessWidget {
  const ProductColorReferencePicker({
    super.key,
    required this.draft,
    required this.selected,
    required this.preserveInactive,
    required this.references,
    required this.cubit,
    required this.canManage,
    required this.busy,
    required this.onMutate,
    required this.onSuggestName,
    required this.onError,
  });

  final ProductColorComponentDraft draft;
  final CatalogLookup? selected;
  final bool preserveInactive;
  final List<ProductColorReference> references;
  final ProductColorsCubit cubit;
  final bool canManage;
  final bool busy;
  final ValueChanged<VoidCallback> onMutate;
  final VoidCallback onSuggestName;
  final ValueChanged<AppKey> onError;

  @override
  Widget build(BuildContext context) {
    final launcher = sl.isRegistered<QuickCreateLauncher>()
        ? sl<QuickCreateLauncher>()
        : null;
    final canCreateColorReference = QuickCreatePermissions.canQuickCreate(
      QuickCreateKind.color,
    );
    final quickAddEnabled =
        canManage && !busy && launcher != null && canCreateColorReference;
    final items = [
      for (final reference in references)
        CatalogLookup(
          id: reference.id,
          name: reference.name,
          code: reference.code,
        ),
    ];
    final fallbackItems = selected == null
        ? const <int, CatalogLookup>{}
        : {selected!.id: selected!};
    final spec = LookupFieldSpecs.color.copyWith(
      labelKey: ProductColorsKeys.referenceColorLabel,
      showCode: false,
      showSort: false,
      optionBuilder: (item) {
        ProductColorReference? reference;
        for (final candidate in references) {
          if (candidate.id == item.id) {
            reference = candidate;
            break;
          }
        }
        return AppEntityOption<int>(
          value: item.id,
          label: item.name,
          code: item.code,
          isActive: reference?.isActive ?? preserveInactive,
        );
      },
      filters: [
        AppEntityFilter<int>(
          id: 'color_code',
          label: ProductColorsKeys.codeFilter.tr(context: context),
          values: [
            AppEntityFilterValue<int>(
              id: 'with_code',
              label: ProductColorsKeys.withCode.tr(context: context),
              matches: (option) => option.code?.trim().isNotEmpty ?? false,
            ),
            AppEntityFilterValue<int>(
              id: 'without_code',
              label: ProductColorsKeys.withoutCode.tr(context: context),
              matches: (option) => option.code?.trim().isNotEmpty != true,
            ),
          ],
        ),
        AppEntityFilter<int>(
          id: 'color_status',
          label: ProductColorsKeys.statusFilter.tr(context: context),
          values: [
            AppEntityFilterValue<int>(
              id: 'active',
              label: ProductColorsKeys.active.tr(context: context),
              matches: (option) => option.isActive,
            ),
            AppEntityFilterValue<int>(
              id: 'inactive',
              label: ProductColorsKeys.inactive.tr(context: context),
              matches: (option) => !option.isActive,
            ),
          ],
        ),
      ],
      sorts: [
        AppEntitySort<int>(
          id: 'color_name',
          label: ProductColorsKeys.sortName.tr(context: context),
          compare: (a, b) =>
              a.label.toLowerCase().compareTo(b.label.toLowerCase()),
        ),
        AppEntitySort<int>(
          id: 'color_code',
          label: ProductColorsKeys.sortCode.tr(context: context),
          compare: (a, b) => (a.code ?? '').toLowerCase().compareTo(
            (b.code ?? '').toLowerCase(),
          ),
        ),
      ],
    );
    final quickAdd = quickAddEnabled
        ? AppEntityQuickAdd<int>(
            label: ProductColorsKeys.addReferenceColor.tr(context: context),
            onAdd: (dialogContext, name) async {
              final coordinator = ProductColorQuickAddCoordinator(
                canManage: quickAddEnabled,
                launcher: launcher,
                refreshAfterReturn: cubit.refreshReferences,
              );
              final id = await coordinator.add();
              final failure = cubit.state.failure;
              if (failure != null) {
                onError(
                  failure.statusCode == 403
                      ? ProductColorsKeys.permissionDenied
                      : failure.messageKey,
                );
                return null;
              }
              if (id == null) return null;
              for (final reference in cubit.state.references) {
                if (reference.id == id) {
                  return AppEntityOption<int>(
                    value: reference.id,
                    label: reference.name,
                    code: reference.code,
                    isActive: reference.isActive,
                  );
                }
              }
              return null;
            },
          )
        : null;

    return LocalLookupPickerField(
      spec: spec.copyWith(
        selectionMode: LookupFieldSelectionMode.single,
      ),
      items: items,
      value: selected == null ? const <int>[] : [selected!.id],
      readOnly: !canManage,
      enabled: !busy,
      quickAdd: quickAdd,
      fallbackItems: fallbackItems,
      onChanged: (values) => onMutate(() {
        if (values.isEmpty) {
          draft.reference = null;
          draft.original = null;
        } else {
          for (final reference in cubit.state.references) {
            if (reference.id == values.first) {
              draft.reference = reference;
              break;
            }
          }
        }
        onSuggestName();
      }),
    );
  }
}
