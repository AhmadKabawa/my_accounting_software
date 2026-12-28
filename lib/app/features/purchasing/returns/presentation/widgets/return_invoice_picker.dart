import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:flutter/widgets.dart';

import '../../domain/purchase_return.dart';
import '../localization/return_keys.dart';
import '../return_editor_cubit.dart';

class ReturnInvoicePicker extends StatefulWidget {
  const ReturnInvoicePicker(this.editor, {required this.enabled, super.key});
  final ReturnEditorCubit editor;
  final bool enabled;

  @override
  State<ReturnInvoicePicker> createState() => _ReturnInvoicePickerState();
}

class _ReturnInvoicePickerState extends State<ReturnInvoicePicker> {
  List<ReturnInvoiceOption> _items = [];
  String _search = '';
  int _page = 1;
  int _request = 0;
  bool _hasMore = false;
  bool _busy = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    if (widget.enabled) _load();
  }

  @override
  void didUpdateWidget(covariant ReturnInvoicePicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.enabled &&
        !oldWidget.enabled &&
        _items.isEmpty &&
        !_busy &&
        !_failed)
      _load();
  }

  Future<void> _load({String? search, bool more = false}) async {
    if (more && _busy) return;
    final request = ++_request;
    final page = more ? _page + 1 : 1;
    final editor = widget.editor;
    setState(() {
      _search = search ?? _search;
      _busy = true;
      _failed = false;
    });
    try {
      final result = await editor.repository.invoiceOptions(
        editor.access(),
        warehouse: editor.warehouse,
        variant: editor.variant,
        search: _search,
        page: page,
      );
      if (!mounted || request != _request) return;
      setState(() {
        _items = more ? [..._items, ...result.items] : result.items;
        _page = page;
        _hasMore = result.hasNextPage;
      });
    } catch (_) {
      if (mounted && request == _request) setState(() => _failed = true);
    } finally {
      if (mounted && request == _request) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final selected = widget.editor.invoice?.option;
    return CoreEntityPickerField<int>.fromSource(
      label: ReturnKeys.invoice.tr(context: context),
      hint: ReturnKeys.pickInvoice.tr(context: context),
      selected: [if (selected != null) selected.id],
      enabled: widget.enabled,
      clearable: false,
      isRequired: true,
      source: EntityPickerSource(
        canRead: widget.editor.access().canWrite,
        options: [
          if (selected != null && !_items.any((i) => i.id == selected.id))
            AppEntityOption(
              value: selected.id,
              label: selected.number,
              subtitle: selected.supplier,
            ),
          for (final i in _items)
            AppEntityOption(value: i.id, label: i.number, subtitle: i.supplier),
        ],
        isLoading: _busy,
        loadError: _failed ? ErrorKeys.server.tr(context: context) : null,
        onRetry: () => _load(),
        onSearchChanged: (search) => _load(search: search),
        hasMore: _hasMore,
        onLoadMore: () => _load(more: true),
        unknownItemLabel: CommonKeys.noValue.tr(context: context),
      ),
      onChanged: (values) {
        if (values.firstOrNull case final id?) widget.editor.selectInvoice(id);
      },
    );
  }
}
