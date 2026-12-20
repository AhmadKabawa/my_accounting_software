import 'dart:async';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/app_enums.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/features/finance/cashboxes/domain/cashbox_models.dart';
import 'package:accounting_software/app/features/finance/cashboxes/domain/cashboxes_repository.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/cashbox_access.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/cashbox_keys.dart';

class CashboxReferencePicker extends StatefulWidget {
  const CashboxReferencePicker({
    super.key,
    required this.repository,
    required this.access,
    required this.kind,
    required this.selected,
    required this.onChanged,
    required this.enabled,
    this.readOnlyScope = false,
    this.fieldWidth = AppFieldWidth.small,
  });
  final CashboxesRepository repository;
  final CashboxAccess access;
  final CashboxReferenceKind kind;
  final CashboxReference? selected;
  final ValueChanged<CashboxReference?> onChanged;
  final bool enabled;
  final bool readOnlyScope;
  final AppFieldWidth? fieldWidth;

  @override
  State<CashboxReferencePicker> createState() => _CashboxReferencePickerState();
}

class _CashboxReferencePickerState extends State<CashboxReferencePicker> {
  final _items = <int, CashboxReference>{};
  int _page = 1;
  int _version = 0;
  String _search = '';
  Timer? _timer;
  bool _loading = false;
  bool _more = false;
  Failure? _failure;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _version++;
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load({bool append = false}) async {
    if (append && (_loading || !_more)) return;
    final version = ++_version;
    final page = append ? _page + 1 : 1;
    setState(() {
      _loading = true;
      _failure = null;
      if (!append) {
        _items.clear();
        _more = false;
      }
    });
    if (!(widget.readOnlyScope
        ? widget.access.canRead
        : widget.access.canManage)) {
      setState(() {
        _loading = false;
        _more = false;
        _failure = const PermissionFailure();
      });
      return;
    }
    final result = await widget.repository.references(
      widget.kind,
      _search,
      page,
      branchIds: widget.kind == CashboxReferenceKind.branch
          ? (widget.readOnlyScope
              ? widget.access.access.state.snapshot?.viewableBranches
                  .map((branch) => branch.id).toList() ?? const []
              : widget.access.operatingBranchIds)
          : null,
    );
    if (!mounted || version != _version) return;
    setState(() {
      _loading = false;
      if (!(widget.readOnlyScope
          ? widget.access.canRead
          : widget.access.canManage)) {
        _failure = const PermissionFailure();
        _items.clear();
        _more = false;
        return;
      }
      result.fold(
        (failure) => _failure = failure,
        (rows) {
          _items.addEntries(rows.items.map((row) => MapEntry(row.id, row)));
          _page = page;
          _more = rows.hasNextPage;
        },
      );
    });
  }

  void _searchChanged(String value) {
    _timer?.cancel();
    _version++;
    _search = value;
    setState(() {
      _loading = true;
      _items.clear();
      _more = false;
    });
    _timer = Timer(const Duration(milliseconds: 300), _load);
  }

  @override
  Widget build(BuildContext context) {
    final selected = widget.selected;
    final rows = {
      if (selected != null) selected.id: selected,
      ..._items,
    };
    return CoreEntityPickerField<int>.fromSource(
      label: (widget.kind == CashboxReferenceKind.branch
          ? CashboxKeys.branch : CashboxKeys.currency).tr(context: context),
      selected: [if (selected != null) selected.id],
      fieldWidth: widget.fieldWidth,
      enabled: widget.enabled &&
          (widget.readOnlyScope ? widget.access.canRead : widget.access.canManage),
      source: EntityPickerSource<int>(
        canRead: widget.readOnlyScope
            ? widget.access.canRead
            : widget.access.canManage,
        options: [
          for (final row in rows.values)
            AppEntityOption(value: row.id, label: row.name, subtitle: row.code),
        ],
        canQuickAdd: false,
        isLoading: _loading,
        loadError: _failure?.messageKey.tr(context: context),
        unknownItemLabel: CashboxKeys.unknown.tr(context: context),
        hasMore: _more,
        onLoadMore: () => _load(append: true),
        onRetry: _load,
        onSearchChanged: _searchChanged,
      ),
      onChanged: (ids) => widget.onChanged(
        ids.isEmpty ? null : rows[ids.single],
      ),
    );
  }
}


