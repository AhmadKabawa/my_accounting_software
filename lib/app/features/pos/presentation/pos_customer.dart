import 'dart:async';

import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/features/parties/presentation/widgets/party_create_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_empty_state/app_empty_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_loading/app_loading_indicator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import '../domain/pos_keys.dart';
import '../domain/pos_models.dart';
import 'pos_controller.dart';
import 'pos_widgets.dart';

part 'pos_quick_customer.dart';

Future<void> showPosCustomer(BuildContext context, PosController c) async {
  await showDialog<void>(
    context: context,
    builder: (_) => _CustomerDialog(controller: c),
  );
}

class _CustomerDialog extends StatefulWidget {
  const _CustomerDialog({required this.controller});

  final PosController controller;

  @override
  State<_CustomerDialog> createState() => _CustomerDialogState();
}

class _CustomerDialogState extends State<_CustomerDialog> {
  PosController get c => widget.controller;
  final search = TextEditingController();
  List<PosJson> rows = [];
  bool loading = true, more = false, failed = false, choosing = false;
  int revision = 0;
  Timer? debounce;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    debounce?.cancel();
    search.dispose();
    super.dispose();
  }

  Future<void> _load({bool append = false}) async {
    final req = ++revision;
    setState(() {
      loading = true;
      failed = false;
      if (!append) {
        rows = [];
        more = false;
      }
    });
    try {
      final result = await c.repo.customers(
        c.session!,
        search.text,
        offset: append ? rows.length : 0,
      );
      if (mounted && req == revision) {
        setState(() {
          rows = append ? [...rows, ...result] : result;
          more = result.length == 60;
        });
      }
    } catch (e) {
      if (mounted && req == revision) {
        c.report(e);
        setState(() => failed = true);
      }
    } finally {
      if (mounted && req == revision) setState(() => loading = false);
    }
  }

  void _searchChanged(String _) {
    debounce?.cancel();
    // Do not let an in-flight response display old search results.
    revision++;
    setState(() {
      loading = true;
      rows = [];
      more = false;
      failed = false;
    });
    debounce = Timer(const Duration(milliseconds: 250), _load);
  }

  Future<void> _choose(int? id, String? name) async {
    if (choosing || c.busy) return;
    setState(() => choosing = true);
    try {
      await c.perform(() => c.customer(id, name));
      if (!mounted || c.notice != null) return;
      final suggested = c.priceLists.where(
        (p) =>
            p['is_suggested'] == true && p['price_list_id'] != c.basket!.listId,
      );
      if (suggested.isNotEmpty &&
          await posConfirm(context, PosKeys.priceChanged)) {
        await c.changeList(suggested.first);
      }
      if (mounted && c.notice == null) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => choosing = false);
    }
  }

  Future<void> _quickAdd() async {
    try {
      final result = await _quick(context, c);
      if (!mounted || result == null) return;
      final id = result['customer_id'] as int?;
      if (id == null) {
        c.notice = PosKeys.error;
        c.changed();
        return;
      }
      final customer = await c.repo.customerContext(
        c.session!,
        id,
        c.basket!.currency,
      );
      if (mounted) await _choose(id, customer['name'].toString());
    } catch (e) {
      c.report(e);
    }
  }

  Widget _results(BuildContext context) {
    if (loading && rows.isEmpty) {
      return const Center(child: AppLoadingIndicator());
    }
    if (failed && rows.isEmpty) {
      return AppEmptyState(
        icon: AppIcons.error,
        titleKey: PosKeys.error,
        descriptionKey: PosKeys.customersLoadFailed,
        action: AppButton(
          PosKeys.retry,
          onPressed: _load,
          icon: AppIcons.refresh,
        ),
      );
    }
    if (rows.isEmpty) {
      return const AppEmptyState(
        icon: AppIcons.search,
        titleKey: PosKeys.noResults,
        descriptionKey: PosKeys.customerNoMatches,
        compact: true,
      );
    }
    return ListView(
      shrinkWrap: true,
      children: [
        for (final row in rows)
          Padding(
            padding: EdgeInsets.only(bottom: context.ui.spacing.xs),
            child: AppCard(
              selected: row['id'] == c.basket!.customerId,
              onTap: choosing
                  ? null
                  : () => _choose(row['id'] as int, row['name'].toString()),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText.raw(
                    row['name'].toString(),
                    type: AppTextType.titleMedium,
                  ),
                  if (row['phone'] != null)
                    AppText.raw(row['phone'].toString()),
                ],
              ),
            ),
          ),
        if (loading) const Center(child: AppLoadingIndicator()),
        if (failed)
          AppButton(
            PosKeys.retry,
            onPressed: () => _load(append: true),
            icon: AppIcons.refresh,
          )
        else if (more)
          AppButton(
            PosKeys.more,
            onPressed: loading ? null : () => _load(append: true),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => Dialog(
    child: SizedBox(
      width: AppComponentSize.transactionDialogWidth.of(context),
      child: Padding(
        padding: EdgeInsets.all(context.ui.spacing.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const AppText(PosKeys.customer, type: AppTextType.titleLarge),
            context.ui.spacing.gap(AppSpacing.sm),
            AppTextField(
              controller: search,
              labelKey: PosKeys.search,
              autofocus: true,
              enabled: !choosing,
              onChanged: _searchChanged,
              onSubmitted: () {
                debounce?.cancel();
                _load();
              },
              prefixIcon: AppIcons.search,
            ),
            context.ui.spacing.gap(AppSpacing.sm),
            Flexible(child: _results(context)),
            PosNotice(controller: c),
            Wrap(
              spacing: context.ui.spacing.sm,
              runSpacing: context.ui.spacing.xs,
              children: [
                if (c.basket!.customerId != null)
                  AppButton(
                    PosKeys.removeCustomer,
                    onPressed: choosing ? null : () => _choose(null, null),
                    variant: AppButtonVariant.outlined,
                    icon: AppIcons.delete,
                  ),
                if (c.can('parties.quick_add'))
                  AppButton(
                    PosKeys.quickCustomer,
                    onPressed: choosing ? null : _quickAdd,
                    icon: AppIcons.customers,
                  ),
                AppButton(
                  PosKeys.cancel,
                  onPressed: choosing
                      ? null
                      : () => Navigator.of(context).pop(),
                  variant: AppButtonVariant.outlined,
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

