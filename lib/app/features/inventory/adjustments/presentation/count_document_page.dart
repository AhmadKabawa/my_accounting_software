import 'package:accounting_software/app/features/inventory/adjustments/domain/count_failures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:dartz/dartz.dart' hide State;
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/message_view_widgets.dart';
import '../../presentation/routing/inventory_routes.dart';
import '../data/count_catalog_repository.dart';
import '../data/count_repository.dart';
import '../domain/count_catalog.dart';
import '../domain/stock_adjustment.dart';
import 'count_detail_page.dart';
import 'count_editor_cubit.dart';
import 'count_editor_page.dart';
import 'count_keys.dart';
import 'count_list_page.dart';

typedef _Document = ({
  StockAdjustment? row,
  CountCatalog catalog,
  List<CountLine> lines,
  int? defaultWarehouse,
});

class CountDocumentPage extends StatelessWidget {
  const CountDocumentPage({
    super.key,
    required this.repository,
    required this.access,
    required this.messages,
    this.id,
    this.warehouse,
    this.variant,
    this.reason,
  });
  factory CountDocumentPage.fromCreateRoute(
    GoRouterState route, {
    required CountRepository repository,
    required AccessCubit access,
    required FlashMessages messages,
  }) {
    final query = route.uri.queryParameters;
    return CountDocumentPage(
      repository: repository,
      access: access,
      messages: messages,
      warehouse: int.tryParse(query['warehouse'] ?? ''),
      variant: int.tryParse(query['variant'] ?? ''),
      reason: CountReason.values
          .where((r) => r.code == query['reason'])
          .firstOrNull,
    );
  }

  final int? id, warehouse, variant;
  final CountReason? reason;
  final CountRepository repository;
  final AccessCubit access;
  final FlashMessages messages;
  @override
  Widget build(BuildContext context) => BlocBuilder<AccessCubit, AccessState>(
    bloc: access,
    builder: (_, state) {
      final scope = CountScope(state.isReady ? state.snapshot : null);
      if (!scope.canRead || (id == null && scope.writable.isEmpty))
        return DetailPageTemplate(
          titleKey: CountKeys.detail,
          breadcrumb: countBreadcrumb(context, detail: true),
          sections: const [],
          state: state.isReady ? AppPageState.error : AppPageState.loading,
          errorKey: ErrorKeys.permission,
          onRetry: access.retry,
        );
      return _DocumentBody(
        key: ValueKey((
          id,
          warehouse,
          variant,
          reason,
          state.snapshot,
          state.selectedBranchId,
        )),
        repository: repository,
        access: access,
        messages: messages,
        id: id,
        warehouse: warehouse,
        variant: variant,
        reason: reason,
      );
    },
  );
}

class _DocumentBody extends StatefulWidget {
  const _DocumentBody({
    super.key,
    required this.repository,
    required this.access,
    required this.messages,
    this.id,
    this.warehouse,
    this.variant,
    this.reason,
  });
  final CountRepository repository;
  final AccessCubit access;
  final FlashMessages messages;
  final int? id, warehouse, variant;
  final CountReason? reason;
  @override
  State<_DocumentBody> createState() => _DocumentBodyState();
}

class _DocumentBodyState extends State<_DocumentBody> {
  CountScope get _scope => CountScope(
    widget.access.state.isReady ? widget.access.state.snapshot : null,
  );
  late Future<Either<Failure, _Document>> _data = _load();
  CountEditorCubit? _editor;
  Future<Either<Failure, _Document>> _load() async {
    final s = _scope;
    StockAdjustment? row;
    List<CountLine> lines = [];
    if (widget.id != null) {
      final result = await widget.repository.detail(widget.id!, s);
      final failure = result.fold<Failure?>((f) => f, (_) => null);
      if (failure != null) return Left(failure);
      row = result.getOrElse(() => throw StateError('missing row'));
      final resultLines = await widget.repository.lines(row.id);
      final lineFailure = resultLines.fold<Failure?>((f) => f, (_) => null);
      if (lineFailure != null) return Left(lineFailure);
      lines = resultLines.getOrElse(() => []);
    }
    final preferred = row == null
        ? await widget.repository.defaultWarehouse(
            s,
            widget.access.state.selectedBranchId,
            widget.warehouse,
          )
        : row.warehouse;
    if (row == null &&
        widget.variant != null &&
        widget.warehouse != null &&
        preferred != widget.warehouse)
      return const Left(PermissionFailure());
    final catalog = await widget.repository.catalog(selected: {
      for (final line in lines) line.variantId,
      if (widget.variant case final variant?) variant,
    });
    if (s.snapshot != _scope.snapshot) return const Left(PermissionFailure());
    return catalog.map(
      (c) => (row: row, catalog: c, lines: lines, defaultWarehouse: preferred),
    );
  }

  void _reload() {
    _editor?.close();
    _editor = null;
    setState(() => _data = _load());
  }

  @override
  void dispose() {
    _editor?.close();
    super.dispose();
  }

  @override
  Widget build(
    BuildContext context,
  ) => FutureBuilder<Either<Failure, _Document>>(
    future: _data,
    builder: (context, snapshot) {
      final data = snapshot.data;
      if (data == null || snapshot.connectionState == ConnectionState.waiting)
        return DetailPageTemplate(
          titleKey: CountKeys.detail,
          breadcrumb: countBreadcrumb(context, detail: true),
          sections: const [],
          state: snapshot.hasError ? AppPageState.error : AppPageState.loading,
          onRetry: _reload,
        );
      return data.fold(
        (f) => DetailPageTemplate(
          titleKey: CountKeys.detail,
          breadcrumb: countBreadcrumb(context, detail: true),
          sections: const [],
          state: f is NotFoundFailure ? AppPageState.empty : AppPageState.error,
          errorKey: f.messageKey,
          onRetry: _reload,
        ),
        (doc) {
          final row = doc.row;
          if (row != null && (!row.draft || !_scope.operates(row.warehouse))) {
            return CountDetailPage(
              repository: widget.repository,
              access: widget.access,
              row: row,
              catalog: doc.catalog,
              lines: doc.lines,
              onChanged: _reload,
            );
          }
          final wh = doc.defaultWarehouse;
          _editor ??= CountEditorCubit(
            widget.repository,
            widget.access,
            doc.catalog,
            CountDraft(
              uuid: row?.uuid ?? CountDraft.newUuid(),
              warehouse: wh,
              date: row?.date ?? CountDates.today(),
              reason:
                  row?.reason ?? widget.reason ?? CountReason.countCorrection,
              notes: row?.notes ?? '',
              id: row?.id,
              version: row?.version,
              number: row?.number,
              initial: doc.lines,
            ),
          )..loadBalances(openingVariant: row == null ? widget.variant : null);
          return CountEditorPage(
            editor: _editor!,
            onSaved: (id, posted) {
              final warehouse = _editor?.draft.warehouse;
              if (warehouse != null)
                widget.repository.rememberWarehouse(
                  _scope,
                  widget.access.state.selectedBranchId,
                  warehouse,
                );
              widget.messages.post(
                posted ? CountKeys.postedSuccess : CountKeys.saved,
                MessageType.success,
              );
              if (widget.id == id)
                _reload();
              else
                context.replace(InventoryRoutes.adjustmentPath(id));
            },
            onDelete: (id) async {
              final current = await widget.repository.detail(id, _scope);
              final record = current.fold<StockAdjustment?>(
                (_) => null,
                (a) => a,
              );
              if (record == null)
                return current.fold(
                  (f) => f.messageKey,
                  (_) => ErrorKeys.notFound,
                );
              if (record.version != _editor!.draft.version)
                return CountFailureKeys.versionConflict;
              final deleted = await widget.repository.deleteDraft(
                record,
                _scope,
              );
              return deleted.fold((f) => f.messageKey, (_) => null);
            },
          );
        },
      );
    },
  );
}
