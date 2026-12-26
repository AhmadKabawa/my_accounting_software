import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:dartz/dartz.dart' hide State;
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_display_batch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_skeleton/app_skeleton.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/entity_editor/entity_editor.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_section.dart';
import '../../presentation/routing/inventory_routes.dart';
import '../data/count_repository.dart';
import '../data/count_movement_costs.dart';
import '../domain/count_catalog.dart';
import '../domain/stock_adjustment.dart';
import 'count_keys.dart';
import 'count_lines.dart';
import 'count_summary_bar.dart';
import 'count_list_page.dart';

typedef _Movements = ({
  List<CountRow> rows,
  Map<int, CountMovementCost> costs,
  List<CountRow> related,
});

class CountDetailPage extends StatefulWidget {
  const CountDetailPage({
    super.key,
    required this.repository,
    required this.access,
    required this.row,
    required this.catalog,
    required this.lines,
    required this.onChanged,
  });
  final CountRepository repository;
  final AccessCubit access;
  final StockAdjustment row;
  final CountCatalog catalog;
  final List<CountLine> lines;
  final VoidCallback onChanged;
  @override
  State<CountDetailPage> createState() => _CountDetailPageState();
}

class _CountDetailPageState extends State<CountDetailPage> {
  CountScope get scope => CountScope(
    widget.access.state.isReady ? widget.access.state.snapshot : null,
  );
  late Future<Either<Failure, _Movements>> _data = _load();
  bool _busy = false;
  Future<Either<Failure, _Movements>> _load() async {
    final before = scope;
    final movement = await widget.repository.movements(widget.row.id);
    final failure = movement.fold<Failure?>((f) => f, (_) => null);
    if (failure != null) return Left(failure);
    final rows = movement.getOrElse(() => []);
    final costs = await widget.repository.movementCosts(
      rows,
      before,
      widget.row.warehouse,
      () => mounted && before.snapshot == scope.snapshot,
    );
    final related = await widget.repository.related(widget.row.id);
    if (!mounted || before.snapshot != scope.snapshot)
      return const Left(PermissionFailure());
    final costFailure = costs.fold<Failure?>((f) => f, (_) => null);
    final relationFailure = related.fold<Failure?>((f) => f, (_) => null);
    if (costFailure != null) return Left(costFailure);
    if (relationFailure != null) return Left(relationFailure);
    return Right((
      rows: rows,
      costs: costs.getOrElse(() => <int, CountMovementCost>{}),
      related: related.getOrElse(() => []),
    ));
  }

  Future<void> _reverse() async {
    if (_busy || !scope.operates(widget.row.warehouse)) return;
    setState(() => _busy = true);
    final result = await showTransactionDialog<int>(
      context,
      (_) => _ReverseDialog(
        row: widget.row,
        repository: widget.repository,
        access: widget.access,
        lines: widget.lines,
        catalog: widget.catalog,
      ),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (result != null) {
      widget.onChanged();
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.row;
    final draft = CountDraft(
      uuid: r.uuid,
      warehouse: r.warehouse,
      date: r.date,
      initial: widget.lines,
    );
    return DetailPageTemplate(
      titleKey: CountKeys.detail,
      breadcrumb: countBreadcrumb(context, detail: true),
      detailHeader: AppDetailHeader(
        titleKey: CountKeys.detail,
        identity: AppText.raw(r.number),
        status: countStatus(r),
        actions: [
          if (r.canReverse && scope.operates(r.warehouse))
            AppButton(
              CountKeys.reverse,
              variant: AppButtonVariant.danger,
              onPressed: _busy ? null : _reverse,
            ),
        ],
      ),
      sections: [
        AppPageSection(
          children: [
            AppDetailFields(
              fields: [
                AppDetailField(
                  CountKeys.warehouse,
                  AppText.raw(scope.warehouseName(r.warehouse)),
                ),
                AppDetailField(
                  CountKeys.date,
                  AppDateText(value: r.date, dateOnly: true),
                ),
                AppDetailField(
                  CountKeys.reason,
                  AppText(CountKeys.reasonKey(r.reason)),
                ),
                AppDetailField(
                  CountKeys.notes,
                  r.notes == null
                      ? const AppText(CommonKeys.noValue)
                      : AppText.raw(r.notes!),
                ),
                AppDetailField(
                  CountKeys.creator,
                  r.creator == null
                      ? const AppText(CommonKeys.noValue)
                      : AppText.raw(r.creator!),
                ),
                if (r.postedAt != null)
                  AppDetailField(
                    CountKeys.postedAt,
                    AppDateText(value: r.postedAt!),
                  ),
              ],
            ),
            if (r.reversalOf != null)
              AppButton(
                CountKeys.original,
                onPressed: () =>
                    context.push(InventoryRoutes.adjustmentPath(r.reversalOf!)),
              ),
            CountSummaryBar(draft: draft, catalog: widget.catalog),
          ],
        ),
        AppPageSection(
          children: [CountLines(draft: draft, catalog: widget.catalog)],
        ),
        AppPageSection(
          children: [
            const AppText(CountKeys.movements),
            FutureBuilder<Either<Failure, _Movements>>(
              future: _data,
              builder: (context, snapshot) {
                final data = snapshot.data;
                if (snapshot.connectionState == ConnectionState.waiting)
                  return const AppSkeleton.block();
                if (data == null)
                  return Column(
                    children: [
                      const AppText(ErrorKeys.unknown),
                      AppButton(
                        CountKeys.refresh,
                        onPressed: () => setState(() => _data = _load()),
                      ),
                    ],
                  );
                return data.fold(
                  (f) => Column(
                    children: [
                      AppText(f.messageKey),
                      AppButton(
                        CountKeys.refresh,
                        onPressed: () => setState(() => _data = _load()),
                      ),
                    ],
                  ),
                  (m) => AppMoneyDisplayBatch(
                    kind: AppMoneyBatchKind.book,
                    amounts: const [],
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (m.rows.isEmpty) const AppText(CountKeys.noResults),
                        for (final link in m.related)
                          AppButton(
                            CountKeys.reversal,
                            onPressed: () => context.push(
                              InventoryRoutes.adjustmentPath(link['id'] as int),
                            ),
                          ),
                        for (final movement in m.rows) ...[
                          AppButton.raw(
                            widget
                                    .catalog
                                    .variants[movement['variant_id']]
                                    ?.label ??
                                movement['variant_id'].toString(),
                            variant: AppButtonVariant.text,
                            onPressed: () => context.push(
                              InventoryRoutes.historyPath(
                                movement['variant_id'] as int,
                              ),
                            ),
                          ),
                          AppText(
                            movement['direction'] == 'IN'
                                ? CountKeys.gain
                                : CountKeys.shortage,
                          ),
                          AppText.raw(movement['quantity'].toString()),
                          if (scope.canCosts)
                            if (m.costs[movement['id']] case final cost?) ...[
                              const AppText(CountKeys.unitCost),
                              AppBatchedMoneyText.resolved(
                                money: cost.unitCost,
                                currency: cost.currency,
                              ),
                              AppBatchedMoneyText.resolved(
                                money: cost.value,
                                currency: cost.currency,
                              ),
                            ],
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ],
    );
  }
}

class _ReverseDialog extends StatefulWidget {
  const _ReverseDialog({
    required this.row,
    required this.repository,
    required this.access,
    required this.lines,
    required this.catalog,
  });
  final StockAdjustment row;
  final CountRepository repository;
  final AccessCubit access;
  final List<CountLine> lines;
  final CountCatalog catalog;
  @override
  State<_ReverseDialog> createState() => _ReverseDialogState();
}

class _ReverseDialogState extends State<_ReverseDialog> {
  final _reason = TextEditingController();
  CountScope get scope => CountScope(widget.access.state.snapshot);
  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => EntityEditor(
    config: EntityEditorConfig(
      titleKey: CountKeys.reverse,
      saveLabelKey: CountKeys.reverse,
      changes: _reason,
      isDirty: () => _reason.text.trim().isNotEmpty,
      builder: (_, s) => FormSection(
        children: [
          CountSummaryBar(
            draft: CountDraft(
              uuid: widget.row.uuid,
              warehouse: widget.row.warehouse,
              date: widget.row.date,
              initial: widget.lines,
            ),
            catalog: widget.catalog,
          ),
          AppTextField(
            controller: _reason,
            labelKey: CountKeys.reverseReason,
            isRequired: true,
            maxLines: 3,
            enabled: !s.busy,
          ),
        ],
      ),
      onSave: () async {
        if (_reason.text.trim().isEmpty)
          return const EntityEditorFailure(CountKeys.reverseReason);
        if (!await showConfirmDialog(
          context,
          titleKey: CountKeys.reverse,
          messageKey: CountKeys.confirmReverse,
          severity: ConfirmDialogSeverity.warning,
        ))
          return null;
        if (!mounted || !scope.operates(widget.row.warehouse))
          return const EntityEditorFailure(CountKeys.reverse);
        final result = await widget.repository.reverse(
          widget.row,
          _reason.text,
          scope,
        );
        return result.fold(
          (f) => EntityEditorFailure(f.messageKey),
          (r) => EntityEditorSuccess(r['reversal_adjustment_id'] as int),
        );
      },
    ),
  );
}
