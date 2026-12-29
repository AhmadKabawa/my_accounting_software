import 'package:flutter/widgets.dart';

import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/features/parties/presentation/routing/parties_routes.dart';
import 'package:accounting_software/app/features/sales/domain/sales_return.dart';
import 'package:accounting_software/app/features/sales/presentation/cubit/sales_return_cubit.dart';
import 'package:accounting_software/app/features/sales/presentation/localization/sales_keys.dart';
import 'sales_values.dart';

class SalesReturnCustomerPicker extends StatefulWidget {
  const SalesReturnCustomerPicker({
    super.key,
    required this.cubit,
    required this.selected,
    required this.enabled,
  });

  final SalesReturnCubit cubit;
  final ReturnCustomer? selected;
  final bool enabled;

  @override
  State<SalesReturnCustomerPicker> createState() =>
      _SalesReturnCustomerPickerState();
}

class _SalesReturnCustomerPickerState extends State<SalesReturnCustomerPicker> {
  final _options = <int, ReturnCustomer>{};
  String _search = '';
  int _revision = 0;
  int _page = 0;
  bool _hasMore = false;
  bool _loading = false;
  bool _replacingResults = false;
  AppKey? _failure;
  AppKey? _createFailure;

  ReturnCustomerAssignment get _assignment =>
      widget.cubit.context.customerAssignment!;

  @override
  void initState() {
    super.initState();
    if (_assignment.canSearch) _load();
  }

  Future<void> _load({bool append = false}) async {
    if (!_assignment.canSearch || (append && (_loading || !_hasMore))) return;
    final page = append ? _page + 1 : 1;
    final revision = ++_revision;
    setState(() {
      _loading = true;
      _replacingResults = !append;
      _failure = null;
    });
    final result = await widget.cubit.repository.returnCustomers(
      search: _search,
      page: page,
    );
    if (!mounted || revision != _revision) return;
    setState(() {
      _loading = false;
      _replacingResults = false;
      if (!append) _options.clear();
      result.fold((failure) => _failure = failure.messageKey, (result) {
        _options.addEntries(result.items.map((row) => MapEntry(row.id, row)));
        _page = result.currentPage;
        _hasMore = result.hasNextPage;
      });
    });
  }

  bool get _canQuickAdd =>
      widget.enabled &&
      !widget.cubit.state.locked &&
      widget.cubit.canAssignCustomer &&
      _assignment.canQuickAdd;

  Future<AppEntityOption<int>?> _quickAdd(
    BuildContext context,
    String _,
  ) async {
    if (!_canQuickAdd) return null;
    final draft = await PartiesRoutes.quickCreateCustomer(
      context,
      canQuickAdd: () => mounted && _canQuickAdd,
      title: SalesKeys.quickAddCustomer,
      nameLabel: SalesKeys.customerName,
      phoneLabel: SalesKeys.customerPhone,
      cancel: CommonKeys.cancel,
      confirm: CommonKeys.save,
    );
    if (!mounted || draft == null || !_canQuickAdd) return null;
    final result = await widget.cubit.repository.quickAddReturnCustomer(
      name: draft.name,
      phone: salesWesternDigits(draft.phone),
      canRead: _assignment.canSearch,
    );
    if (!mounted || !_canQuickAdd) return null;
    return result.fold(
      (failure) {
        setState(() => _createFailure = failure.messageKey);
        return null;
      },
      (customer) {
        setState(() {
          _createFailure = null;
          _options[customer.id] = customer;
        });
        return _option(customer);
      },
    );
  }

  AppEntityOption<int> _option(ReturnCustomer value) => AppEntityOption(
    value: value.id,
    label: value.label,
    subtitle: value.phone == value.label ? null : value.phone,
  );

  @override
  Widget build(BuildContext context) {
    final selected = widget.selected;
    // Closing the picker resets its server search before committing the chosen
    // ID. Keep the displayed results cached until that reset returns.
    final options = {
      if (!_replacingResults) ..._options,
      if (selected != null) selected.id: selected,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: context.ui.spacing.xs,
      children: [
        CoreEntityPickerField<int>.fromSource(
          label: SalesKeys.returnCustomer.tr(context: context),
          enabled: widget.enabled,
          selected: [if (selected != null) selected.id],
          source: EntityPickerSource<int>(
            options: options.values.map(_option).toList(),
            canRead: widget.cubit.canAssignCustomer,
            canQuickAdd: _canQuickAdd,
            quickAdd: AppEntityQuickAdd(
              label: SalesKeys.quickAddCustomer.tr(context: context),
              onAdd: _quickAdd,
            ),
            isLoading: _loading,
            loadError: _failure?.tr(context: context),
            onRetry: _assignment.canSearch ? _load : null,
            hasMore: _hasMore,
            onLoadMore: () => _load(append: true),
            onQueryChanged: _assignment.canSearch
                ? (value, _, _, _) {
                    _search = value;
                    _load();
                  }
                : null,
          ),
          onChanged: (ids) {
            final id = ids.firstOrNull;
            widget.cubit.selectCustomer(
              id == selected?.id ? selected : _options[id],
            );
          },
        ),
        if (_createFailure case final reason?)
          InlineBanner(messageKey: reason, variant: InlineBannerVariant.error),
      ],
    );
  }
}
