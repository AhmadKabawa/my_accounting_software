import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_details_panel/app_details_panel.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_actions.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_control_panel.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_panel_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_row_key.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_selection_scope.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_side_panel_host.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_view_controller.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_labels_task.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/cubit/variants_section_cubit.dart';

void openVariantsControlPanel({
  required ProductDetailsScope scope,
  required SalesUnitsViewController controller,
  required VariantsSectionCubit cubit,
  SalesUnitsAction? action,
}) {
  final state = cubit.state;
  final visibleRowKeys =
      scope.salesUnitsTableController?.visibleRowKeysFor(SalesUnitsTab.variants) ??
      const <String>{};
  scope.desktopSidePanelMode.value = SalesUnitsSidePanelMode.bulkEdit;
  var confirmClose = false;
  scope.desktopSidePanel.value = (context) => StatefulBuilder(
    builder: (context, setPanelState) {
      void closePanel() {
        scope.desktopSidePanel.value = null;
        if (ModalRoute.of(context) is PopupRoute) Navigator.of(context).pop();
      }

      return AppDetailsPanel(
        titleKey: confirmClose
            ? SalesUnitsPanelKeys.unsavedPanelCloseTitle
            : SalesUnitsKeys.panelTitle,
        closeLabelKey: SalesUnitsKeys.panelClose,
        onClose: () {
          switch (salesUnitsPanelCloseIntent(
            hasUnsavedChanges: cubit.isDirty,
            confirmationVisible: confirmClose,
          )) {
            case SalesUnitsPanelCloseIntent.confirm:
              setPanelState(() => confirmClose = true);
              break;
            case SalesUnitsPanelCloseIntent.cancelConfirmation:
              setPanelState(() => confirmClose = false);
              break;
            case SalesUnitsPanelCloseIntent.close:
              closePanel();
              break;
          }
        },
        child: confirmClose
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const AppText(SalesUnitsPanelKeys.unsavedPanelCloseMessage),
                  const AppText(SalesUnitsKeys.draftSaveNotice),
                  AppButton(
                    SalesUnitsKeys.keepEditing,
                    onPressed: () => setPanelState(() => confirmClose = false),
                  ),
                  AppButton(
                    SalesUnitsPanelKeys.closePanelKeepDraft,
                    onPressed: closePanel,
                  ),
                ],
              )
            : SalesUnitsControlPanel(
              controller: controller,
              initialAction: action,
              items: [
        for (final row in state.rows)
          SalesUnitsPanelItem(
            row: SalesUnitsSelectionRow(
              key: SalesUnitsRowKey.tryParse(row.key)!,
              colorKey: row.productColorId == null
                  ? row.productColorTempId
                  : 'id:${row.productColorId}',
              sizeId: row.sizeId,
              unitId: row.unitId,
            ),
            label: [
              state.colors.where((item) => item.key == (row.productColorId == null
                  ? row.productColorTempId
                  : 'id:${row.productColorId}')).firstOrNull?.name,
              state.sizes.where((item) => item.id == row.sizeId).firstOrNull?.name,
            ].nonNulls.join(' · '),
            color: state.colors.where((item) => item.key == (row.productColorId == null
                ? row.productColorTempId
                : 'id:${row.productColorId}')).firstOrNull?.name,
            size: state.sizes.where((item) => item.id == row.sizeId).firstOrNull?.name,
            isVisible: visibleRowKeys.contains(row.key),
            isMissing: row.productColorId == null && row.productColorTempId == null || row.sizeId == null,
          ),
      ],
      tasks: [
        SalesUnitsPanelTask(
          action: SalesUnitsAction.addVariant,
          labelKey: SalesUnitsKeys.addNewVariant,
          body: (_) => _AddVariantBody(cubit: cubit),
        ),
        SalesUnitsPanelTask(
          action: SalesUnitsAction.color,
          labelKey: SalesUnitsKeys.bulkSetColor,
          body: (plan) => _VariantChoiceBody<String>(
            options: [
              for (final color in state.colors)
                AppChipOption(value: color.key, label: color.name),
            ],
            onApply: plan.canRun
                ? (value) => cubit.setColorRows(
                    {for (final row in plan.targets) row.key.value},
                    value,
                  )
                : null,
          ),
        ),
        SalesUnitsPanelTask(
          action: SalesUnitsAction.size,
          labelKey: SalesUnitsKeys.bulkSetSize,
          body: (plan) => _VariantChoiceBody<int>(
            options: [
              for (final size in state.sizes)
                AppChipOption(value: size.id, label: size.name),
            ],
            onApply: plan.canRun
                ? (value) => cubit.setSizeRows(
                    {for (final row in plan.targets) row.key.value},
                    value,
                  )
                : null,
          ),
        ),
        SalesUnitsPanelTask(
          action: SalesUnitsAction.unit,
          labelKey: SalesUnitsKeys.bulkSetUnit,
          body: (plan) => _VariantChoiceBody<int>(
            options: [
              for (final unit in state.units)
                AppChipOption(value: unit.id, label: unit.name),
            ],
            onApply: plan.canRun
                ? (value) => cubit.setUnitRows(
                    {for (final row in plan.targets) row.key.value},
                    value,
                  )
                : null,
          ),
        ),
        SalesUnitsPanelTask(
          action: SalesUnitsAction.status,
          labelKey: SalesUnitsKeys.filterStatus,
          body: (plan) => _VariantStatusBody(
            count: plan.targets.length,
            onActivate: plan.canRun
                ? () => cubit.setActiveRows(
                    {for (final row in plan.targets) row.key.value},
                    true,
                  )
                : null,
            onDeactivate: plan.canRun
                ? () => cubit.setActiveRows(
                    {for (final row in plan.targets) row.key.value},
                    false,
                  )
                : null,
          ),
        ),
        buildVariantLabelsTask(scope),
              ],
            ),
      );
    },
  );
}

class _VariantChoiceBody<T> extends StatefulWidget {
  const _VariantChoiceBody({required this.options, required this.onApply});
  final List<AppChipOption<T>> options;
  final void Function(T value)? onApply;

  @override
  State<_VariantChoiceBody<T>> createState() => _VariantChoiceBodyState<T>();
}

class _VariantChoiceBodyState<T> extends State<_VariantChoiceBody<T>> {
  T? _selected;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AppChipSelect<T>(
        multiple: false,
        options: widget.options,
        selected: _selected == null ? const {} : {_selected as T},
        onChanged: (next) => setState(() => _selected = next.firstOrNull),
      ),
      AppText(SalesUnitsKeys.draftSaveNotice),
      AppButton(
        SalesUnitsKeys.panelRun,
        onPressed: _selected == null || widget.onApply == null
            ? null
            : () => widget.onApply!(_selected as T),
      ),
    ],
  );
}

class _VariantStatusBody extends StatefulWidget {
  const _VariantStatusBody({
    required this.count,
    required this.onActivate,
    required this.onDeactivate,
  });

  final int count;
  final VoidCallback? onActivate;
  final VoidCallback? onDeactivate;

  @override
  State<_VariantStatusBody> createState() => _VariantStatusBodyState();
}

class _VariantStatusBodyState extends State<_VariantStatusBody> {
  bool? _nextActive;

  @override
  Widget build(BuildContext context) {
    final action = _nextActive == true
        ? widget.onActivate
        : _nextActive == false
            ? widget.onDeactivate
            : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_nextActive == null) ...[
          AppButton(
            SalesUnitsKeys.bulkActivate,
            onPressed: widget.onActivate == null
                ? null
                : () => setState(() => _nextActive = true),
          ),
          AppButton(
            SalesUnitsKeys.bulkDeactivate,
            onPressed: widget.onDeactivate == null
                ? null
                : () => setState(() => _nextActive = false),
          ),
        ] else ...[
          AppText.raw(
            SalesUnitsPanelKeys.statusChangeImpact.tr(
              context: context,
              namedArgs: {
                'count': widget.count.toString(),
                'status': (_nextActive!
                    ? SalesUnitsKeys.bulkActivate
                    : SalesUnitsKeys.bulkDeactivate).tr(context: context),
              },
            ),
          ),
          const AppText(SalesUnitsKeys.draftSaveNotice),
          Wrap(
            spacing: context.ui.spacing.sm,
            children: [
              AppButton(
                SalesUnitsPanelKeys.back,
                variant: AppButtonVariant.outlined,
                onPressed: () => setState(() => _nextActive = null),
              ),
              AppButton(
                SalesUnitsKeys.panelRun,
                onPressed: action,
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _AddVariantBody extends StatefulWidget {
  const _AddVariantBody({required this.cubit});
  final VariantsSectionCubit cubit;

  @override
  State<_AddVariantBody> createState() => _AddVariantBodyState();
}

class _AddVariantBodyState extends State<_AddVariantBody> {
  String? _colorKey;
  int? _sizeId;

  @override
  Widget build(BuildContext context) {
    final state = widget.cubit.state;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppText(SalesUnitsKeys.colorColumn),
        AppChipSelect<String>(
          multiple: false,
          options: [
            for (final color in state.colors)
              AppChipOption(value: color.key, label: color.name),
          ],
          selected: _colorKey == null ? const {} : {_colorKey!},
          onChanged: (next) {
            setState(() => _colorKey = next.firstOrNull);
            widget.cubit.selectColorForNew(_colorKey);
          },
        ),
        AppText(SalesUnitsKeys.sizeColumn),
        AppChipSelect<int>(
          multiple: false,
          options: [
            for (final size in state.sizes)
              AppChipOption(value: size.id, label: size.name),
          ],
          selected: _sizeId == null ? const {} : {_sizeId!},
          onChanged: (next) {
            setState(() => _sizeId = next.firstOrNull);
            widget.cubit.selectSizeForNew(_sizeId);
          },
        ),
        const AppText(SalesUnitsKeys.draftSaveNotice),
        AppButton(
          SalesUnitsKeys.addNewVariant,
          onPressed: _colorKey == null || _sizeId == null
              ? null
              : () => widget.cubit.addSelectedVariant(),
        ),
      ],
    );
  }
}
