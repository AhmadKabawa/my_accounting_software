import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_loading/app_loading_indicator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import '../domain/pos_keys.dart';
import '../domain/pos_models.dart';
import 'pos_controller.dart';
import 'pos_widgets.dart';

class PosHeld extends StatefulWidget {
  const PosHeld({super.key, required this.controller});
  final PosController controller;
  @override
  State<PosHeld> createState() => _PosHeldState();
}

class _PosHeldState extends State<PosHeld> {
  PosController get c => widget.controller;
  List<PosJson> rows = [];
  bool busy = true;
  bool failed = false;
  bool newestFirst = true;
  final search = TextEditingController();
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      busy = true;
      failed = false;
    });
    try {
      final result = await c.repo.rows('pos_held_drafts', {
        'p_session': c.session,
      });
      if (mounted) setState(() => rows = result);
    } catch (e) {
      c.report(e);
      if (mounted) setState(() => failed = true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _resume(PosJson row) async {
    if (c.basket!.lines.isNotEmpty) {
      c.notice = PosKeys.basketMustBeHeldOrCleared;
      c.changed();
      return;
    }
    setState(() => busy = true);
    try {
      final draft = await c.repo.rpc('pos_read_draft', {
        'p_session': c.session,
        'p_uuid': row['uuid'],
      });
      final warnings = await c.repo.rows('get_draft_price_warnings', {
        'p_sale_id': draft['id'],
      });
      if (!mounted) return;
      bool refresh = false;
      if (warnings.isNotEmpty) {
        final choice = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const AppText(PosKeys.priceChanged),
            content: SingleChildScrollView(
              child: Column(
                children: [
                  for (final w in warnings) ...[
                    AppText.raw(_warningName(w, draft)),
                    const AppText(PosKeys.oldPrice),
                    posMoney(
                      c,
                      Money.fromRaw(
                        w['locked_price'],
                        w['price_currency_id'] as int,
                      ),
                    ),
                    const AppText(PosKeys.newPrice),
                    if (w['current_price'] != null)
                      posMoney(
                        c,
                        Money.fromRaw(
                          w['current_price'],
                          w['price_currency_id'] as int,
                        ),
                      )
                    else
                      const AppText(PosKeys.noPrice),
                  ],
                ],
              ),
            ),
            actions: [
              AppButton(
                PosKeys.cancel,
                onPressed: () => Navigator.pop(context),
              ),
              AppButton(
                PosKeys.resume,
                onPressed: () => Navigator.pop(context, false),
                variant: AppButtonVariant.outlined,
              ),
              AppButton(
                PosKeys.refreshPrices,
                onPressed: () => Navigator.pop(context, true),
              ),
            ],
          ),
        );
        if (choice == null) return;
        refresh = choice;
      }
      await c.resumeHeld(row['uuid'] as String, refresh: refresh);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      c.report(e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  String _warningName(PosJson warning, PosJson draft) {
    final match = posRows(
      draft['items'],
    ).where((item) => item['variant_id'] == warning['variant_id']);
    if (match.isEmpty) return PosKeys.unknownProduct.tr(context: context);
    return (match.first['product_name'] ??
            match.first['sku'] ??
            PosKeys.unknownProduct.tr(context: context))
        .toString();
  }

  List<PosJson> get visibleRows {
    final filtered = rows
        .where(
          (row) =>
              '${row['customer_name'] ?? ''} ${row['invoice_number'] ?? ''}'
                  .toLowerCase()
                  .contains(search.text.toLowerCase()),
        )
        .toList();
    filtered.sort((a, b) {
      final first = DateTime.tryParse(a['updated_at'].toString());
      final second = DateTime.tryParse(b['updated_at'].toString());
      if (first == null || second == null) return 0;
      return newestFirst ? second.compareTo(first) : first.compareTo(second);
    });
    return filtered;
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const AppText(PosKeys.held),
    content: SizedBox(
      width: AppComponentSize.transactionDialogWidth.of(context),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const AppText(PosKeys.heldNotice),
          AppTextField(
            controller: search,
            labelKey: PosKeys.search,
            onChanged: (_) => setState(() {}),
          ),
          AppButton(
            newestFirst ? PosKeys.newerFirst : PosKeys.olderFirst,
            onPressed: () => setState(() => newestFirst = !newestFirst),
            variant: AppButtonVariant.outlined,
          ),
          if (busy) const Center(child: AppLoadingIndicator()),
          if (failed)
            Wrap(
              children: [
                const AppText(PosKeys.heldLoadFailed),
                AppButton(
                  PosKeys.retry,
                  onPressed: _load,
                  icon: AppIcons.refresh,
                ),
              ],
            ),
          if (!busy && !failed && visibleRows.isEmpty)
            const AppText(PosKeys.heldEmpty),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final row in visibleRows)
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppText.raw(
                          '${row['invoice_number'] ?? ''} · ${row['customer_name'] ?? ''}',
                          type: AppTextType.titleMedium,
                        ),
                        AppDateText(
                          value: DateTime.tryParse(
                            row['updated_at'].toString(),
                          ),
                        ),
                        AppText.raw(
                          '${PosKeys.quantity.tr(context: context)}: ${row['piece_count']}',
                        ),
                        posMoney(
                          c,
                          Money.fromRaw(
                            row['total_amount'],
                            row['currency_id'] as int,
                          ),
                        ),
                        Wrap(
                          children: [
                            AppButton(
                              PosKeys.resume,
                              onPressed: busy ? null : () => _resume(row),
                            ),
                            AppButton(
                              PosKeys.delete,
                              onPressed: busy
                                  ? null
                                  : () async {
                                      if (!await posConfirm(
                                        context,
                                        PosKeys.deleteHeld,
                                      ))
                                        return;
                                      setState(() => busy = true);
                                      try {
                                        await c.repo.discard(
                                          c.session!,
                                          row['uuid'] as String,
                                        );
                                        await _load();
                                      } catch (e) {
                                        c.report(e);
                                        if (mounted)
                                          setState(() => busy = false);
                                      }
                                    },
                              variant: AppButtonVariant.outlined,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          PosNotice(controller: c),
        ],
      ),
    ),
    actions: [
      AppButton(
        PosKeys.cancel,
        onPressed: busy ? null : () => Navigator.pop(context),
      ),
    ],
  );
}
