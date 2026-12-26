import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:accounting_software/app/core/localization/keys/catalog_ui_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_menu/app_menu.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_row_actions/app_row_actions.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_bulk_config.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/message_view_widgets.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'editor/print_template_json_transfer.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/localization/keys/print_template_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_flows_config.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/features/print_templates/domain/print_template_query.dart';
import 'package:accounting_software/app/features/print_templates/presentation/cubit/print_templates_list_cubit.dart';
import 'package:accounting_software/app/features/print_templates/presentation/routing/print_templates_routes.dart';
import 'package:accounting_software/app/features/print_templates/presentation/print_template_json_import_dialog.dart';
import 'package:accounting_software/app/features/print_templates/presentation/localization/print_template_transfer_keys.dart';

import 'print_template_counts.dart';

part 'print_templates_list_options.part.dart';

typedef _K = PrintTemplateKeys;

CrudListConfig<
  StoredPrintTemplate,
  PrintTemplateQuery,
  PrintTemplatesListCubit,
  PagedMutationKind
>
printTemplatesListConfig(PrintTemplatesListCubit Function() create) =>
    CrudListConfig(
      screenId: 'settings.printing.templates',
      titleKey: _K.templates,
      manageAccess: Permissions.printTemplates.manage,
      searchHintKey: _K.search,
      addLabelKey: _K.create,
      createCubit: create,
      rowId: (row) => row.template.id,
      itemLabel: (row) => row.template.name,
      sort: CrudSortConfig<PrintTemplateQuery, PrintTemplatesListCubit>(
        options: const [
          FilterBarSortOption(key: 'name', label: _K.templateName),
          FilterBarSortOption(key: 'kind', label: _K.kind),
        ],
        maxSorts: 1,
        current: (query) => [FilterBarSort(query.sortBy.name, query.ascending)],
        tableKey: (query) => query.sortBy.name,
        tableAscending: (query) => query.ascending,
        apply: (cubit, sorts) {
          final first = sorts.isEmpty ? null : sorts.first;
          cubit.setQuery(
            cubit.state.query.copyWith(
              page: 1,
              sortBy: first == null
                  ? PrintTemplateSort.name
                  : PrintTemplateSort.values.byName(first.key),
              ascending: first?.ascending ?? true,
            ),
          );
        },
        applyTable: (cubit, sort) => cubit.setQuery(
          cubit.state.query.copyWith(
            page: 1,
            sortBy: PrintTemplateSort.values.byName(sort.key),
            ascending: sort.ascending,
          ),
        ),
      ),
      statsBuilder: printTemplateCounts,
      filterControls: _filterControls,
      activeFilters: _activeFilters,
      breadcrumb: (context) => AppBreadcrumb(
        items: [
          const AppBreadcrumbItem(label: _K.settingsRoot),
          AppBreadcrumbItem(
            label: _K.tab,
            onTap: () => context.goNamed(PrintRoutes.settings.name),
          ),
          const AppBreadcrumbItem(label: _K.templatesShort),
        ],
      ),
      viewModes: const [AppViewMode.table, AppViewMode.cards],
      capabilities: const CrudCapabilities(bulkSelection: true),
      bulk: CrudBulkConfig(
        activateLabelKey: _K.activate,
        deactivateLabelKey: _K.archive,
        deactivateTitleKey: _K.archive,
        deactivateMessageKey: _K.archiveConfirmation,
        activate: (cubit, rows) => cubit.setActiveBulk(rows, true),
        deactivate: (cubit, rows) => cubit.setActiveBulk(rows, false),
      ),
      onPageSizeChanged: (cubit, size) =>
          cubit.setQuery(cubit.state.query.copyWith(page: 1, pageSize: size)),
      headerExtras: (slot) => [
        if (slot.cubit.isStale) const AppBadge(label: _K.stale),
      ],
      addEnabled: (slot) => slot.cubit.canManage,
      addMenuEntries: _addMenu,
      addMenuTooltipKey: CatalogUiKeys.moreActions,
      flows: CrudFlowsConfig<StoredPrintTemplate, PrintTemplatesListCubit>(
        showEditor: (context, {item, duplicate = false}) {
          final cubit = context.read<PrintTemplatesListCubit>();
          if (!cubit.canManage || (item?.isBuiltIn == true && !duplicate)) {
            return Future.value(false);
          }
          final id = item?.template.id ?? 'new';
          final suffix = duplicate ? '?duplicate=1' : '';
          return context
              .push<bool>('${PrintRoutes.templates.path}/$id$suffix')
              .then((saved) => saved == true);
        },
        onSaved: (cubit, {required isNew}) => cubit.refreshAfterMutation(
          isNew ? PagedMutationKind.created : PagedMutationKind.updated,
        ),
        itemLabel: (item) => item.template.name,
        labels: const CrudLabels(
          edit: _K.rename,
          duplicate: _K.duplicate,
          activate: _K.activate,
          deactivate: _K.archive,
          deactivateConfirmationTitle: _K.archive,
          deactivateConfirmationMessage: _K.archiveConfirmation,
        ),
        canEdit: (item) => !item.isBuiltIn,
        isActive: (item) => item.remote?.isActive ?? true,
        activate: (cubit, item) => cubit.setActive(item, true),
        deactivate: (cubit, item) => cubit.setActive(item, false),
      ),
      dataSection: (data) =>
          CrudDataSection<
            StoredPrintTemplate,
            PrintTemplateQuery,
            PrintTemplatesListCubit
          >(
            data: data,
            extraRowActions: (context, item) =>
                _rowActions(context, data.cubit, item),
            labels: const CrudLabels(
              edit: _K.rename,
              duplicate: _K.duplicate,
              activate: _K.activate,
              deactivate: _K.archive,
              deactivateConfirmationTitle: _K.archive,
              deactivateConfirmationMessage: _K.archiveConfirmation,
            ),
            statusColumn: CrudStatusColumnConfig(
              labelKey: _K.status,
              isActive: (item) => item.remote?.isActive ?? true,
              canToggleStatus: (item) => !item.isBuiltIn,
              badgeBuilder: (_, item) => AppBadge(
                label: item.remote?.isActive == false ? _K.archived : _K.active,
                tone: item.remote?.isActive == false
                    ? AppBadgeTone.neutral
                    : AppBadgeTone.success,
              ),
            ),
            icon: AppIcons.attributes,
            emptyTitleKey: _K.noTemplates,
            emptyDescriptionKey: _K.emptyTemplates,
            noResultsTitleKey: _K.noResults,
            noResultsDescriptionKey: _K.emptyTemplates,
            columns: [
              DataTableColumn<StoredPrintTemplate>(
                labelKey: _K.templateName,
                sortKey: PrintTemplateSort.name.name,
                priority: DataTableColumnPriority.primary,
                cellBuilder: (context, item) => _nameWithDefault(context, item),
              ),
              DataTableColumn<StoredPrintTemplate>(
                labelKey: _K.kind,
                sortKey: PrintTemplateSort.kind.name,
                cellBuilder: (_, item) => AppText(_kindKey(item.template.kind)),
              ),
              DataTableColumn<StoredPrintTemplate>(
                labelKey: _K.dimensions,
                cellBuilder: (_, item) => AppText.raw(_dimensions(item)),
              ),
              DataTableColumn<StoredPrintTemplate>(
                labelKey: _K.source,
                cellBuilder: (_, item) =>
                    AppBadge(label: item.isBuiltIn ? _K.builtIn : _K.custom),
              ),
            ],
            cardBuilder: (context, item) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _nameWithDefault(context, item),
                AppText(_kindKey(item.template.kind)),
                AppText.raw(_dimensions(item)),
                AppBadge(
                  label: item.remote?.isActive == false
                      ? _K.archived
                      : _K.active,
                  tone: item.remote?.isActive == false
                      ? AppBadgeTone.neutral
                      : AppBadgeTone.success,
                ),
                AppBadge(label: item.isBuiltIn ? _K.builtIn : _K.custom),
              ],
            ),
          ),
    );

AppKey _kindKey(PrintTemplateKind kind) => switch (kind) {
  PrintTemplateKind.label => _K.label,
  PrintTemplateKind.priceTag => _K.priceTag,
  PrintTemplateKind.sheet => _K.sheet,
};

String _dimensions(StoredPrintTemplate item) {
  final height = item.template.resolvedHeightMm;
  if (height == null) {
    return '${item.template.widthMm} mm · ${_K.notSet.tr()}';
  }
  return '${item.template.widthMm} × $height mm';
}
