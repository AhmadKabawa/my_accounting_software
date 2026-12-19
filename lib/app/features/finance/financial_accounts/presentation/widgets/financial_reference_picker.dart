import 'dart:async';
import 'package:dartz/dartz.dart' show Either;
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/presentation/financial_account_keys.dart';

class FinancialReferencePicker<T extends Object> extends StatefulWidget {
  const FinancialReferencePicker({
    super.key,
    required this.label,
    required this.loadPage,
    required this.allowed,
    required this.selected,
    required this.id,
    required this.name,
    required this.subtitle,
    required this.onChanged,
    required this.enabled,
  });

  final AppKey label;
  final Future<Either<Failure, PaginatedResult<T>>> Function(String, int)
      loadPage;
  final bool Function() allowed;
  final T? selected;
  final int Function(T) id;
  final String Function(T) name;
  final String? Function(T) subtitle;
  final ValueChanged<T?> onChanged;
  final bool enabled;

  @override
  State<FinancialReferencePicker<T>> createState() =>
      _FinancialReferencePickerState<T>();
}

class _FinancialReferencePickerState<T extends Object>
    extends State<FinancialReferencePicker<T>> {
  final _rows = <int, T>{};
  int _version = 0;
  int _page = 1;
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
        _rows.clear();
        _more = false;
      }
    });
    if (!widget.allowed()) {
      setState(() {
        _loading = false;
        _failure = const PermissionFailure();
      });
      return;
    }
    final result = await widget.loadPage(_search, page);
    if (!mounted || version != _version) return;
    setState(() {
      _loading = false;
      if (!widget.allowed()) {
        _rows.clear();
        _failure = const PermissionFailure();
        _more = false;
        return;
      }
      result.fold(
        (failure) => _failure = failure,
        (rows) {
          _rows.addEntries(rows.items.map(
            (row) => MapEntry(widget.id(row), row),
          ));
          _page = page;
          _more = rows.hasNextPage;
        },
      );
    });
  }

  void _changed(String value) {
    _timer?.cancel();
    _version++;
    _search = value;
    setState(() {
      _loading = true;
      _rows.clear();
      _more = false;
    });
    _timer = Timer(const Duration(milliseconds: 300), _load);
  }

  @override
  Widget build(BuildContext context) {
    final selected = widget.selected;
    final rows = {
      if (selected != null) widget.id(selected): selected,
      ..._rows,
    };
    return CoreEntityPickerField<int>.fromSource(
      label: widget.label.tr(context: context),
      selected: [if (selected != null) widget.id(selected)],
      enabled: widget.enabled && widget.allowed(),
      source: EntityPickerSource<int>(
        options: [
          for (final entry in rows.entries)
            AppEntityOption(
              value: entry.key,
              label: widget.name(entry.value),
              subtitle: widget.subtitle(entry.value),
            ),
        ],
        canQuickAdd: false,
        isLoading: _loading,
        loadError: _failure?.messageKey.tr(context: context),
        unknownItemLabel: FinancialAccountKeys.unknown.tr(context: context),
        hasMore: _more,
        onLoadMore: () => _load(append: true),
        onRetry: _load,
        onSearchChanged: _changed,
      ),
      onChanged: (ids) => widget.onChanged(
        ids.isEmpty ? null : rows[ids.single],
      ),
    );
  }
}
