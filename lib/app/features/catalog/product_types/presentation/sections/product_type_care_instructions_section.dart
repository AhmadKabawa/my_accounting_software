import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/features/catalog/care_instructions/domain/entity/care_instruction.dart';
import 'package:accounting_software/app/features/catalog/care_instructions/presentation/dialogs/care_instruction_editor_launcher.dart';
import 'package:accounting_software/app/features/catalog/care_instructions/presentation/localization/care_instructions_keys.dart';
import 'package:accounting_software/app/features/catalog/care_instructions/presentation/routing/care_instructions_routes.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icons.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_switch/app_switch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/care_instructions/presentation/care_type_presentation.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_care_instruction_link.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/cubit/product_type_details/product_type_details_cubit.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/cubit/product_type_details/product_type_details_state.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/localization/product_types_keys.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/sections/product_type_link_option_picker.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/sections/product_type_detail_section_helpers.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/widgets/product_type_link_data_table.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/widgets/product_type_link_cards.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/widgets/product_type_link_section.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/widgets/product_type_care_instruction_card.dart';

class ProductTypeCareInstructionsSection extends StatelessWidget {
  const ProductTypeCareInstructionsSection({
    super.key,
    required this.state,
    required this.canManage,
  });
  final ProductTypeDetailsLoaded state;
  final bool canManage;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ProductTypeDetailsCubit>();
    String detailLabel(String value) => switch (CareType.tryParse(value)) {
      final type? => careTypeLabel(type).tr(context: context),
      null => value,
    };
    final links = [...state.careInstructions]
      ..sort((a, b) {
        final order = a.sortOrder.compareTo(b.sortOrder);
        return order != 0
            ? order
            : a.careInstruction.name.compareTo(b.careInstruction.name);
      });
    final linkedIds = links.map((item) => item.careInstruction.id).toSet();
    final options = state.careInstructionOptions
        .where((item) => !linkedIds.contains(item.id))
        .toList(growable: false);
    final section = state.section(ProductTypeDetailsSection.careInstructions);
    final optionState = state.optionState(
      ProductTypeDetailsSection.careInstructions,
    );

    Widget requiredControl(ProductTypeCareInstructionLink item) {
      final busy = section.processingKeys.isNotEmpty;
      if (!canManage) {
        return item.isRequired
            ? const AppBadge(
                label: ProductTypesKeys.isRequired,
                tone: AppBadgeTone.warning,
                size: AppBadgeSize.small,
              )
            : const AppText(ProductTypesKeys.optional);
      }
      return AppSwitch(
        value: item.isRequired,
        labelKey: ProductTypesKeys.isRequired,
        onChanged: busy
            ? null
            : (value) => cubit.updateCareInstruction(item, isRequired: value),
        loading: busy,
      );
    }

    final table = ProductTypeLinkDataTable<ProductTypeCareInstructionLink>(
      columns: [
        DataTableColumn(
          labelKey: ProductTypesKeys.careInstructions,
          sortKey: 'name',
          priority: DataTableColumnPriority.primary,
          flex: 2,
          cellBuilder: (_, item) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppText.raw(item.careInstruction.name),
              Directionality(
                textDirection: TextDirection.ltr,
                child: AppText.raw(
                  item.careInstruction.code,
                  type: AppTextType.labelSmall,
                ),
              ),
            ],
          ),
        ),
        DataTableColumn(
          labelKey: ProductTypesKeys.careType,
          sortKey: 'careType',
          cellBuilder: (_, item) =>
              AppText(careTypeLabel(item.careInstruction.careType)),
        ),
        DataTableColumn(
          labelKey: ProductTypesKeys.isRequired,
          cellBuilder: (_, item) => requiredControl(item),
        ),
        DataTableColumn(
          labelKey: ProductTypesKeys.sortOrder,
          sortKey: 'order',
          cellBuilder: (_, item) => AppText.raw(item.sortOrder.toString()),
        ),
      ],
      rows: links,
      rowId: (item) => item.careInstruction.id,
      searchText: (item) =>
          '${item.careInstruction.name} ${item.careInstruction.code} ${careTypeLabel(item.careInstruction.careType).tr(context: context)}',
      compare: (a, b, key) => switch (key) {
        'name' => a.careInstruction.name.compareTo(b.careInstruction.name),
        'careType' =>
          careTypeLabel(a.careInstruction.careType)
              .tr(context: context)
              .compareTo(
                careTypeLabel(b.careInstruction.careType).tr(context: context),
              ),
        'order' =>
          a.sortOrder.compareTo(b.sortOrder) != 0
              ? a.sortOrder.compareTo(b.sortOrder)
              : a.careInstruction.name.compareTo(b.careInstruction.name),
        _ => 0,
      },
      onBulkRemove: canManage && section.processingKeys.isEmpty
          ? (ids) => cubit.removeCareInstructions(ids.cast<int>().toSet())
          : null,
      rowActionsBuilder: canManage
          ? (rowContext, item) {
              final index = links.indexOf(item);
              final busy = section.processingKeys.isNotEmpty;
              return Wrap(
                spacing: context.ui.spacing.xs,
                children: [
                  AppIconButton(
                    AppIcons.moveSortUp,
                    tooltipKey: ProductTypesKeys.moveCareInstructionUp,
                    onPressed: busy || index <= 0
                        ? null
                        : () => cubit.moveCareInstruction(item, moveUp: true),
                  ),
                  AppIconButton(
                    AppIcons.moveSortDown,
                    tooltipKey: ProductTypesKeys.moveCareInstructionDown,
                    onPressed: busy || index == links.length - 1
                        ? null
                        : () => cubit.moveCareInstruction(item, moveUp: false),
                  ),
                  AppIconButton(
                    AppIcons.close,
                    tooltipKey: ProductTypesKeys.removeLink,
                    onPressed: busy
                        ? null
                        : () => confirmProductTypeLinkRemoval(
                            rowContext,
                            () => cubit.removeCareInstruction(item),
                          ),
                  ),
                ],
              );
            }
          : null,
    );

    final cards = ProductTypeLinkCards(
      rows: links,
      searchText: (item) =>
          '${item.careInstruction.name} ${item.careInstruction.code} ${careTypeLabel(item.careInstruction.careType).tr(context: context)}',
      rowId: (item) => item.careInstruction.id,
      onBulkRemove: canManage && section.processingKeys.isEmpty
          ? (ids) => cubit.removeCareInstructions(ids.cast<int>().toSet())
          : null,
      itemBuilder: (context, item) {
        final index = links.indexOf(item);
        final busy = section.processingKeys.isNotEmpty;
        return ProductTypeCareInstructionCard(
          link: item,
          canManage: canManage,
          processing: busy,
          canMoveUp: index > 0,
          canMoveDown: index < links.length - 1,
          onRequiredChanged: (value) =>
              cubit.updateCareInstruction(item, isRequired: value),
          onMoveUp: () => cubit.moveCareInstruction(item, moveUp: true),
          onMoveDown: () => cubit.moveCareInstruction(item, moveUp: false),
          onRemove: () => confirmProductTypeLinkRemoval(
            context,
            () => cubit.removeCareInstruction(item),
          ),
        );
      },
    );

    return ProductTypeLinkSection(
      sectionState: section,
      optionState: optionState,
      canManage: canManage,
      hasAvailableOptions: options.isNotEmpty,
      noOptionsTitleKey: ProductTypesKeys.noCareInstructionOptions,
      noOptionsDescriptionKey:
          ProductTypesKeys.noCareInstructionOptionsDescription,
      noLinksTitleKey: ProductTypesKeys.noCareInstructions,
      noLinksDescriptionKey: ProductTypesKeys.noCareInstructionsDescription,
      picker: ProductTypeLinkOptionPicker(
        options: options,
        label: ProductTypesKeys.addCareInstruction,
        enabled: section.processingKeys.isEmpty,
        selectionMode: AppEntitySelectionMode.multi,
        onSelectedMany: cubit.addCareInstructions,
        buttonTrigger: true,
        detailLabel: ProductTypesKeys.careType,
        formatDetail: detailLabel,
        quickAdd: productTypeLinkQuickAdd(
          label: CareInstructionsKeys.addTitle.tr(context: context),
          cubit: cubit,
          section: ProductTypeDetailsSection.careInstructions,
          create: (pickerContext, name) =>
              showCareInstructionEditor(pickerContext, initialName: name),
          formatDetail: detailLabel,
        ),
        manageAction: (
          label: ProductTypesKeys.manageCareInstructions,
          onPressed: () async {
            await context.push<void>(
              CareInstructionsRoutes.careInstructions.path,
            );
            if (context.mounted) {
              await cubit.loadOptions(
                ProductTypeDetailsSection.careInstructions,
                force: true,
              );
            }
          },
        ),
      ),
      rows: links,
      listBuilder: (_) => context.ui.grid.widget(
        mobile: (_) => cards,
        tablet: (_) => table,
        desktop: (_) => table,
      ),
    );
  }
}
