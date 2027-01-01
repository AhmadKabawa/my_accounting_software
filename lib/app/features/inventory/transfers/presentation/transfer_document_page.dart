import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:dartz/dartz.dart' hide State;
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import '../../adjustments/data/count_catalog_repository.dart';
import '../../adjustments/domain/count_catalog.dart';
import '../../adjustments/domain/stock_adjustment.dart';
import '../../presentation/routing/inventory_routes.dart';
import '../data/transfer_repository.dart';
import '../domain/stock_transfer.dart';
import '../domain/transfer_draft.dart';
import 'transfer_detail_page.dart';
import 'transfer_editor_cubit.dart';
import 'transfer_editor_page.dart';
import 'transfer_keys.dart';
import 'transfer_list_page.dart';

typedef _Document = ({
  StockTransfer? row,
  CountCatalog catalog,
  List<TransferLine> lines,
});

class TransferDocumentPage extends StatelessWidget {
  const TransferDocumentPage({
    super.key,
    required this.repository,
    required this.access,
    this.id,
    this.from,
    this.variant,
    this.edit = false,
  });
  final TransferRepository repository;
  final AccessCubit access;
  final int? id, from, variant;
  final bool edit;
  @override
  Widget build(BuildContext context) => BlocBuilder<AccessCubit, AccessState>(
    bloc: access,
    builder: (_, state) {
      final scope = TransferScope(state.isReady ? state.snapshot : null);
      if (!scope.canRead || (id == null && !scope.can(TransferScope.write))) {
        return DetailPageTemplate(
          titleKey: TransferKeys.detail,
          sections: const [],
          state: state.isReady ? AppPageState.error : AppPageState.loading,
          errorKey: ErrorKeys.permission,
          onRetry: access.retry,
        );
      }
      return _DocumentBody(
        key: ValueKey((state.snapshot, id, edit, from, variant)),
        repository: repository,
        access: access,
        id: id,
        from: from,
        variant: variant,
        edit: edit,
      );
    },
  );
}

class _DocumentBody extends StatefulWidget {
  const _DocumentBody({
    super.key,
    required this.repository,
    required this.access,
    this.id,
    this.from,
    this.variant,
    required this.edit,
  });
  final TransferRepository repository;
  final AccessCubit access;
  final int? id, from, variant;
  final bool edit;
  @override
  State<_DocumentBody> createState() => _DocumentBodyState();
}

class _DocumentBodyState extends State<_DocumentBody> {
  TransferScope get scope => TransferScope(
    widget.access.state.isReady ? widget.access.state.snapshot : null,
  );
  late Future<Either<Failure, _Document>> _data = _load();
  TransferEditorCubit? _editor;

  Future<Either<Failure, _Document>> _load() async {
    final before = scope.snapshot;
    StockTransfer? row;
    List<TransferLine> lines = [];
    if (widget.id != null) {
      final res = await widget.repository.detail(widget.id!, scope);
      final failure = res.fold<Failure?>((f) => f, (_) => null);
      if (failure != null) return Left(failure);
      row = res.getOrElse(() => throw StateError('transfer missing'));
      final lineResult = await widget.repository.lines(row.id);
      final lineFailure = lineResult.fold<Failure?>((f) => f, (_) => null);
      if (lineFailure != null) return Left(lineFailure);
      lines = lineResult.getOrElse(() => []);
    }
    final catalog = await widget.repository.catalogSource.catalog(selected: {
      for (final line in lines) line.variantId,
      if (widget.variant case final variant?) variant,
    });
    if (before != scope.snapshot) return const Left(PermissionFailure());
    return catalog.map((c) => (row: row, catalog: c, lines: lines));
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

  TransferEditorCubit _createEditor(_Document doc) {
    final row = doc.row;
    final draft = TransferDraft(
      uuid: row?.uuid ?? CountDraft.newUuid(),
      id: row?.id,
      version: row?.version,
      from:
          row?.from ??
          (widget.from != null && scope.operates(widget.from!)
              ? widget.from
              : null),
      to: row?.to,
      notes: row?.notes ?? '',
      initial: doc.lines,
    );
    final variant = widget.variant;
    if (row == null &&
        variant != null &&
        doc.catalog.variants[variant]?.active == true) {
      draft.scan(variant);
    }
    final fromDamaged =
        row == null &&
        variant != null &&
        scope.warehouses.any((w) => w.id == draft.from && w.type == 'DAMAGED');
    return TransferEditorCubit(
      widget.repository,
      widget.access,
      doc.catalog,
      draft,
      sellableDestinationOnly: fromDamaged,
    )..loadBalances();
  }

  @override
  Widget build(
    BuildContext context,
  ) => FutureBuilder<Either<Failure, _Document>>(
    future: _data,
    builder: (context, snapshot) {
      final data = snapshot.data;
      if (data == null || snapshot.connectionState == ConnectionState.waiting) {
        return DetailPageTemplate(
          titleKey: TransferKeys.detail,
          sections: const [],
          state: snapshot.hasError ? AppPageState.error : AppPageState.loading,
          onRetry: _reload,
        );
      }
      return data.fold(
        (f) => DetailPageTemplate(
          titleKey: TransferKeys.detail,
          breadcrumb: transferBreadcrumb(context, detail: true),
          sections: const [],
          state: f is NotFoundFailure ? AppPageState.empty : AppPageState.error,
          errorKey: f.messageKey,
          onRetry: _reload,
        ),
        (doc) {
          final row = doc.row;
          if (row != null &&
              (!widget.edit ||
                  row.status != TransferStatus.draft ||
                  !scope.can(TransferScope.write) ||
                  !scope.operates(row.from))) {
            return TransferDetailPage(
              repository: widget.repository,
              access: widget.access,
              row: row,
              catalog: doc.catalog,
              lines: doc.lines,
              onChanged: _reload,
            );
          }
          _editor ??= _createEditor(doc);
          return TransferEditorPage(
            editor: _editor!,
            onSaved: (id) {
              context.replace(InventoryRoutes.transferPath(id));
            },
          );
        },
      );
    },
  );
}
