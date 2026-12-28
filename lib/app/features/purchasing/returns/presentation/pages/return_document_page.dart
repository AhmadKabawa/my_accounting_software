import 'dart:async';

import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/purchase_return_repository.dart';
import '../../domain/return_access.dart';
import '../localization/return_keys.dart';
import '../return_editor_cubit.dart';
import '../routing/returns_routes.dart';
import '../widgets/return_document_view.dart';

export '../widgets/return_document_view.dart';

class ReturnDocumentPage extends StatefulWidget {
  const ReturnDocumentPage({
    super.key,
    required this.repository,
    required this.access,
    this.id,
    this.invoice,
    this.warehouse,
    this.variant,
  });
  final PurchaseReturnRepository repository;
  final AccessCubit access;
  final int? id, invoice, warehouse, variant;

  @override
  State<ReturnDocumentPage> createState() => _ReturnDocumentPageState();
}

class _ReturnDocumentPageState extends State<ReturnDocumentPage> {
  ReturnEditorCubit? _editor;
  ReturnScopeKey? _scope;

  void _releaseEditor() {
    final old = _editor;
    _editor = null;
    _scope = null;
    if (old != null) unawaited(old.close());
  }

  @override
  void didUpdateWidget(covariant ReturnDocumentPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.access != widget.access ||
        oldWidget.repository != widget.repository ||
        (oldWidget.id, oldWidget.invoice, oldWidget.warehouse, oldWidget.variant) !=
            (widget.id, widget.invoice, widget.warehouse, widget.variant)) {
      _releaseEditor();
    }
  }

  @override
  void dispose() {
    _releaseEditor();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<AccessCubit, AccessState>(
    bloc: widget.access,
    builder: (context, state) {
      final scope = ReturnAccess(state.isReady ? state.snapshot : null);
      if (!state.isReady ||
          !scope.can(ReturnAccess.read) ||
          (widget.id == null && !scope.canWrite)) {
        // Access refresh is fail-closed in the UI. Retain the local draft in
        // memory until Ready proves the same authorized scope (or revokes it).
        // Sign-out/clear or an actual ready denial releases it immediately.
        if (state.status == AccessStatus.initial || state.isReady) {
          _releaseEditor();
        }
        return DetailPageTemplate(
          titleKey: ReturnKeys.details,
          breadcrumb: ReturnsRoutes.breadcrumb(context, document: true),
          sections: const [],
          state: state.isReady || state.status == AccessStatus.failure
              ? AppPageState.error
              : AppPageState.loading,
          errorKey: state.isReady ? ErrorKeys.permission : null,
          onRetry: state.status == AccessStatus.failure ? widget.access.retry : null,
        );
      }

      final nextScope = scope.scopeKey(state.selectedBranchId)!;
      if (_editor == null || _scope != nextScope) {
        _releaseEditor();
        _scope = nextScope;
        final access = widget.access;
        late final ReturnEditorCubit editor;
        editor = ReturnEditorCubit(
          widget.repository,
          () {
            if (!identical(_editor, editor) || editor.isClosed) {
              return const ReturnAccess(null);
            }
            final current = access.state;
            final currentScope = ReturnAccess(
              current.isReady ? current.snapshot : null,
            );
            return currentScope.scopeKey(current.selectedBranchId) == nextScope
                ? currentScope
                : const ReturnAccess(null);
          },
          id: widget.id,
          invoiceId: widget.invoice,
          warehouse: widget.warehouse,
          variant: widget.variant,
        );
        _editor = editor;
        unawaited(editor.load());
      }
      return BlocProvider.value(
        key: ValueKey(_editor),
        value: _editor!,
        child: ReturnDocumentView(routeId: widget.id),
      );
    },
  );
}

