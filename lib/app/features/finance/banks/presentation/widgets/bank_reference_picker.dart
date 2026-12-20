import 'dart:async';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/features/finance/banks/domain/bank_models.dart';
import 'package:accounting_software/app/features/finance/banks/domain/banks_repository.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/bank_access.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/bank_keys.dart';

class BankReferencePicker extends StatefulWidget {
  const BankReferencePicker({
    super.key,
    required this.repository,
    required this.access,
    required this.kind,
    required this.selected,
    required this.onChanged,
    required this.enabled,
  });
  final BanksRepository repository;
  final BankAccess access;
  final BankReferenceKind kind;
  final BankReference? selected;
  final ValueChanged<BankReference?> onChanged;
  final bool enabled;

  @override
  State<BankReferencePicker> createState() => _BankReferencePickerState();
}

class _BankReferencePickerState extends State<BankReferencePicker> {
  final _items = <int, BankReference>{};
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

  bool get _canRead => widget.kind == BankReferenceKind.branch
      ? widget.access.manageAccounts
      : widget.access.readAccounts;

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
    if (!_canRead) {
      setState(() {
        _loading = false;
        _more = false;
        _failure = const PermissionFailure();
      });
      return;
    }
    if (widget.kind == BankReferenceKind.branch &&
        widget.access.operatingBranchIds.isEmpty) {
      setState(() {
        _items.clear();
        _loading = false;
        _more = false;
        _failure = null;
      });
      return;
    }
    final result = await widget.repository.references(
      widget.kind,
      _search,
      page,
      branchIds: widget.kind == BankReferenceKind.branch
          ? widget.access.operatingBranchIds
          : null,
    );
    if (!mounted || version != _version) return;
    setState(() {
      _loading = false;
      if (!_canRead) {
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
      label: (widget.kind == BankReferenceKind.branch
          ? BankKeys.branch : BankKeys.currency).tr(context: context),
      selected: [if (selected != null) selected.id],
      enabled: widget.enabled && _canRead,
      source: EntityPickerSource<int>(
        canRead: _canRead,
        options: [
          for (final row in rows.values)
            AppEntityOption(value: row.id, label: row.name, subtitle: row.code),
        ],
        canQuickAdd: false,
        isLoading: _loading,
        loadError: _failure?.messageKey.tr(context: context),
        unknownItemLabel: BankKeys.unknown.tr(context: context),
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

