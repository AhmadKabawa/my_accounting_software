import 'dart:async';

import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/app_enums.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:dartz/dartz.dart' show Either;
import 'package:flutter/material.dart';

import '../../domain/org_pos_models.dart';

typedef OrgPosOptionLoader<T> =
    Future<Either<Failure, PaginatedResult<OrgPosReference<T>>>> Function(
      String search,
      int page,
    );

class OrgPosPicker<T> extends StatefulWidget {
  const OrgPosPicker({
    super.key,
    required this.label,
    required this.load,
    required this.selected,
    required this.onChanged,
    this.requiredField = false,
    this.enabled = true,
    this.error,
  });

  final AppKey label;
  final OrgPosOptionLoader<T> load;
  final OrgPosReference<T>? selected;
  final ValueChanged<OrgPosReference<T>?> onChanged;
  final bool requiredField;
  final bool enabled;
  final AppKey? error;

  @override
  State<OrgPosPicker<T>> createState() => _OrgPosPickerState<T>();
}

class _OrgPosPickerState<T> extends State<OrgPosPicker<T>> {
  final _options = <T, OrgPosReference<T>>{};
  bool _loading = true;
  bool _hasMore = false;
  Failure? _failure;
  int _page = 1;
  int _version = 0;
  String _search = '';

  @override
  void initState() {
    super.initState();
    if (widget.enabled) unawaited(_load());
  }

  void _searchFor(String search) {
    _search = search;
    _version++;
    setState(() {
      _loading = true;
      _options.clear();
      _hasMore = false;
    });
    unawaited(_load());
  }

  Future<void> _load({bool append = false}) async {
    if (append && (_loading || !_hasMore)) return;
    final version = ++_version;
    final page = append ? _page + 1 : 1;
    setState(() {
      _loading = true;
      _failure = null;
    });
    final result = await widget.load(_search, page);
    if (!mounted || version != _version) return;
    setState(() {
      _loading = false;
      result.fold((failure) => _failure = failure, (data) {
        if (!append) _options.clear();
        _options.addEntries(data.items.map((row) => MapEntry(row.id, row)));
        _page = page;
        _hasMore = data.hasNextPage;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final selected = widget.selected;
    final choices = Map<T, OrgPosReference<T>>.of(_options);
    if (selected != null) choices.putIfAbsent(selected.id, () => selected);
    return CoreEntityPickerField<T>.fromSource(
      label: widget.label.tr(context: context),
      isRequired: widget.requiredField,
      clearable: !widget.requiredField,
      fieldWidth: AppFieldWidth.medium,
      readOnly: !widget.enabled,
      enabled: widget.enabled,
      errorText: widget.error?.tr(context: context),
      selected: [?selected?.id],
      source: EntityPickerSource<T>(
        options: [
          for (final item in choices.values)
            AppEntityOption(
              value: item.id,
              label: item.name,
              subtitle: item.code,
            ),
        ],
        canRead: true,
        canQuickAdd: false,
        isLoading: widget.enabled && _loading,
        loadError: _failure?.messageKey.tr(context: context),
        onRetry: _load,
        hasMore: _hasMore,
        onLoadMore: () => _load(append: true),
        onQueryChanged: (search, _, _, _) => _searchFor(search),
      ),
      onChanged: (ids) =>
          widget.onChanged(ids.isEmpty ? null : choices[ids.single]),
    );
  }
}
