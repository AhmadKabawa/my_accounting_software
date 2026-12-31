import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/platform/scan/scan.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/features/parties/presentation/routing/parties_routes.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/portal_cart_models.dart';
import '../cart/portal_cart_cubit.dart';
import '../localization/portal_cart_keys.dart';
import '../routing/portal_cart_routes.dart';

class PortalCustomerPicker extends StatefulWidget {
  const PortalCustomerPicker({super.key, required this.cart});
  final PortalCartCubit cart;
  @override
  State<PortalCustomerPicker> createState() => _PickerState();
}

class _PickerState extends State<PortalCustomerPicker> {
  final _options = <int, PortalCustomer>{};
  String _query = '';
  int _revision = 0, _offset = 0;
  bool _loading = false, _more = false;
  AppKey? _failure, _creationError;
  PortalCustomer? _created;

  bool get _enabled =>
      mounted &&
      !widget.cart.isClosed &&
      widget.cart.state.editable &&
      PortalCartRoutes.allowed(context.read<AccessCubit>().state) &&
      context.read<AccessCubit>().state.selectedBranchId ==
          widget.cart.branchId;
  bool get _canAdd =>
      _enabled &&
      context.read<AccessCubit>().can(const Permission('parties.quick_add'));

  Future<void> _search({bool append = false}) async {
    if (!_enabled || (append && (_loading || !_more))) return;
    final revision = ++_revision;
    setState(() {
      if (!append) _offset = 0;
      _loading = _query.length >= 2;
      _failure = null;
      _more = false;
    });
    if (!_loading) return;
    final result = await widget.cart.repository.searchCustomers(
      widget.cart.branchId,
      _query,
      offset: _offset,
    );
    if (!mounted || revision != _revision || widget.cart.isClosed) return;
    setState(() {
      _loading = false;
      if (!append) _options.clear();
      result.fold((e) => _failure = e.messageKey, (page) {
        for (final customer in page.items) {
          _options[customer.customerId] = customer;
        }
        _offset += page.items.length;
        _more = page.hasMore && page.items.isNotEmpty;
      });
    });
  }

  AppEntityOption<int> _option(PortalCustomer customer) => AppEntityOption(
    value: customer.customerId,
    label: customer.name,
    subtitle: customer.phone == null ? null : '\u2066${customer.phone}\u2069',
  );

  Future<AppEntityOption<int>?> _quick(BuildContext context, String _) async {
    if (!_canAdd) return null;
    final draft = await PartiesRoutes.quickCreateCustomer(
      context,
      canQuickAdd: () => _canAdd,
      title: PortalCartKeys.newCustomer,
      nameLabel: PortalCartKeys.customerName,
      phoneLabel: PortalCartKeys.phone,
      cancel: CommonKeys.cancel,
      confirm: CommonKeys.save,
    );
    if (draft == null || !_canAdd) return null;
    final phone = ScanInputNormalizer.normalize(draft.phone);
    final repo = widget.cart.repository;
    final result = await repo.quickAddCustomer(name: draft.name, phone: phone);
    if (!_canAdd) return null;
    final added = result.fold((_) => null, (v) => v);
    PortalCustomer? customer;
    if (added == null || added.existing) {
      // A duplicate may have a different name. Never label it with draft data.
      final lookup = await repo.searchCustomers(widget.cart.branchId, phone);
      if (!_canAdd) return null;
      final rows = lookup.fold((_) => <PortalCustomer>[], (page) => page.items);
      if (added != null) {
        customer = rows
            .where((r) => r.customerId == added.customerId)
            .firstOrNull;
      } else {
        setState(() {
          _query = phone;
          _revision++;
          _loading = false;
          _more = false;
          _options
            ..clear()
            ..addEntries(rows.map((r) => MapEntry(r.customerId, r)));
        });
      }
    } else {
      customer = PortalCustomer(
        customerId: added.customerId,
        name: draft.name,
        phone: phone,
      );
    }
    setState(() {
      _creationError = customer == null ? PortalCartKeys.checkPhone : null;
      _created = customer;
    });
    return customer == null ? null : _option(customer);
  }

  @override
  Widget build(BuildContext context) {
    context.watch<AccessCubit>();
    final selected = widget.cart.state.customer;
    final rows = {
      if (_query.length >= 2 && (!_loading || _offset > 0)) ..._options,
      if (selected != null) selected.customerId: selected,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CoreEntityPickerField<int>.fromSource(
          label: PortalCartKeys.customer.tr(context: context),
          helperText: PortalCartKeys.customerHint.tr(context: context),
          selected: [if (selected != null) selected.customerId],
          source: EntityPickerSource(
            options: rows.values.map(_option).toList(),
            canRead: _enabled,
            canQuickAdd: _canAdd,
            quickAdd: AppEntityQuickAdd(
              label: PortalCartKeys.newCustomer.tr(context: context),
              onAdd: _quick,
            ),
            isLoading: _loading,
            loadError: _failure?.tr(context: context),
            onRetry: _search,
            hasMore: _more,
            onLoadMore: () => _search(append: true),
            onQueryChanged: (value, _, _, _) {
              _query = value.trim();
              _search();
            },
          ),
          onChanged: (ids) {
            if (!_enabled) return;
            final id = ids.firstOrNull;
            final customer = id == _created?.customerId
                ? _created
                : _options[id];
            if (id == null || customer != null) widget.cart.select(customer);
          },
        ),
        if (_creationError case final error?)
          InlineBanner(messageKey: error, variant: InlineBannerVariant.warning),
      ],
    );
  }
}
