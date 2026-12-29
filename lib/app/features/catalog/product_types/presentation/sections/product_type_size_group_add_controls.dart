import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/entity_editor/entity_editor.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_switch/app_switch.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_link_option.dart';
import 'package:accounting_software/app/features/catalog/size_systems/groups/domain/entity/gender_option.dart';
import 'package:accounting_software/app/features/catalog/size_systems/groups/presentation/dialogs/size_group_editor_launcher.dart';
import 'package:accounting_software/app/features/catalog/size_systems/presentation/routing/size_systems_routes.dart';

import '../cubit/product_type_details/product_type_details_cubit.dart';
import '../cubit/product_type_details/product_type_details_state.dart';
import '../dialogs/product_type_size_system_picker.dart';
import '../localization/product_types_keys.dart';
import 'product_type_link_option_picker.dart';

class ProductTypeSizeGroupAddControls extends StatelessWidget {
  const ProductTypeSizeGroupAddControls({
    super.key,
    required this.state,
    required this.cubit,
    required this.options,
  });

  final ProductTypeDetailsLoaded state;
  final ProductTypeDetailsCubit cubit;
  final List<ProductTypeLinkOption> options;

  Future<void> _add(BuildContext context, int id) async {
    int? genderId;
    var isDefault = false;
    final confirmed = await showTransactionDialog<bool>(
      context,
      (_) => StatefulBuilder(
        builder: (context, setState) => EntityEditor(
          config: EntityEditorConfig(
            titleKey: ProductTypesKeys.nextAddSettings,
            saveLabelKey: ProductTypesKeys.addSizeGroup,
            isDirty: () => genderId != null || isDefault,
            onSave: () async => const EntityEditorSuccess(true),
            builder: (context, scope) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: context.ui.spacing.sm,
              children: [
                if (state.genderOptions.isNotEmpty)
                  ProductTypeLinkOptionPicker(
                    options: state.genderOptions,
                    label: ProductTypesKeys.gender,
                    selected: [?genderId],
                    clearable: true,
                    enabled: !scope.busy,
                    onSelectionChanged: (ids) =>
                        setState(() => genderId = ids.firstOrNull),
                  ),
                AppSwitch(
                  value: isDefault,
                  labelKey: ProductTypesKeys.isDefault,
                  onChanged: scope.busy
                      ? null
                      : (value) => setState(() => isDefault = value),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (confirmed != true || !context.mounted || cubit.isClosed) return;
    await cubit.addSizeGroup(
      sizeGroupId: id,
      genderId: genderId,
      isDefault: isDefault,
    );
  }

  Future<int?> _create(BuildContext context, String name) async {
    final system = await pickProductTypeSizeSystem(context);
    if (system == null || !context.mounted) return null;
    int? id;
    final saved = await showSizeGroupEditor(
      context,
      sizeSystemId: system.id,
      initialName: name,
      genders: [
        for (final option in state.genderOptions)
          GenderOption(
            id: option.id,
            name: option.name,
            isActive: option.isActive,
          ),
      ],
      onCreated: (group) => id = group.id,
    );
    return saved == true ? id : null;
  }

  @override
  Widget build(BuildContext context) {
    final section = state.section(ProductTypeDetailsSection.sizeGroups);
    return ProductTypeLinkOptionPicker(
      options: options,
      label: ProductTypesKeys.addSizeGroup,
      detailLabel: ProductTypesKeys.sizeSystem,
      buttonTrigger: true,
      enabled:
          section.status == ProductTypeSectionStatus.loaded &&
          section.processingKeys.isEmpty,
      onSelected: (id) => _add(context, id),
      quickAdd: productTypeLinkQuickAdd(
        label: ProductTypesKeys.addSizeGroupFromSystem.tr(context: context),
        cubit: cubit,
        section: ProductTypeDetailsSection.sizeGroups,
        create: _create,
      ),
      manageAction: (
        label: ProductTypesKeys.manageSizeSystems,
        onPressed: () async {
          await context.push<void>(SizeSystemsRoutes.sizeSystems.path);
          if (context.mounted) {
            await cubit.loadOptions(
              ProductTypeDetailsSection.sizeGroups,
              force: true,
            );
          }
        },
      ),
    );
  }
}
