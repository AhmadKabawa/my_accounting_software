import 'dart:async';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/platform/scan/scan.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_scan_input/app_scan_input.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/pos_layout/pos_layout.dart';
import '../domain/pos_keys.dart';
import '../domain/pos_models.dart';
import 'pos_cart.dart';
import 'pos_catalog.dart';
import 'pos_controller.dart';
import 'pos_customer.dart';
import 'pos_held.dart';
import 'pos_discount.dart';
import 'pos_variant_matrix.dart';
import 'pos_payment.dart';
import 'pos_widgets.dart';

class PosSale extends StatefulWidget {
  const PosSale({
    super.key,
    required this.controller,
    required this.scanService,
    required this.onExit,
    required this.onClose,
  });
  final PosController controller;
  final ScanService scanService;
  final VoidCallback onExit, onClose;
  @override
  State<PosSale> createState() => _PosSaleState();
}

class _PosSaleState extends State<PosSale> {
  PosController get c => widget.controller;
  final scanFocus = FocusNode(), searchFocus = FocusNode();
  int selected = 0;
  bool modal = false;
  int heldCount = 0;
  Timer? timer, flashTimer;
  bool scanFlash = false;
  @override
  void initState() {
    super.initState();
    _focus();
    _heldCount();
    FocusManager.instance.addListener(_focusChanged);
    timer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (mounted) c.checkNetwork();
    });
  }

  @override
  void dispose() {
    FocusManager.instance.removeListener(_focusChanged);
    timer?.cancel();
    flashTimer?.cancel();
    scanFocus.dispose();
    searchFocus.dispose();
    super.dispose();
  }

  bool get _textEditing {
    final focused = FocusManager.instance.primaryFocus?.context;
    return focused?.widget is EditableText ||
        focused?.findAncestorStateOfType<EditableTextState>() != null;
  }

  void _focusChanged() {
    if (mounted) setState(() {});
  }

  void _focus() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted && !modal && c.editable) scanFocus.requestFocus();
  });
  Future<void> _heldCount() async {
    try {
      final rows = await c.repo.rows('pos_held_drafts', {
        'p_session': c.session,
      });
      if (mounted) setState(() => heldCount = rows.length);
    } catch (e) {
      c.report(e);
    }
  }

  Future<void> _dialog(Future<void> Function() task) async {
    if (modal || c.busy) return;
    modal = true;
    try {
      await task();
    } catch (e) {
      c.report(e);
    } finally {
      modal = false;
      _focus();
    }
  }

  Future<void> _scan(ScanEvent event) async {
    final changedId = await c.scan(event.value);
    if (!mounted) return;
    if (changedId != null) {
      final index = c.basket!.lines.indexWhere(
        (line) => line.variant.id == changedId,
      );
      if (index >= 0) setState(() => selected = index);
    }
    if (c.sound) {
      await SystemSound.play(
        changedId == null ? SystemSoundType.alert : SystemSoundType.click,
      );
    }
    if (!mounted) return;
    if (changedId != null) {
      flashTimer?.cancel();
      setState(() => scanFlash = true);
      flashTimer = Timer(const Duration(milliseconds: 500), () {
        if (mounted) setState(() => scanFlash = false);
      });
    }
    _focus();
  }

  Future<void> _search() async {
    if (!PosLayout.compact(context)) {
      searchFocus.requestFocus();
      return;
    }
    await _dialog(() async {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (context) => SafeArea(
          child: FractionallySizedBox(
            heightFactor: .82,
            child: Padding(
              padding: EdgeInsets.all(context.ui.spacing.sm),
              child: PosCatalog(
                controller: c,
                focus: searchFocus,
                onAdded: () => Navigator.pop(context),
              ),
            ),
          ),
        ),
      );
    });
  }

  Future<void> _pay() async {
    if (!c.canPay) return;
    await _dialog(() async {
      await c.scans.drained;
      await c.perform(c.save);
      final draft = c.draft;
      if (draft == null || !mounted) return;
      final accounts = await c.repo.rows('pos_payment_accounts', {
        'p_session': c.session,
      });
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (context) =>
            PosPayment(controller: c, accounts: accounts, draft: draft),
      );
    });
  }

  Future<void> _discount([int? index]) async {
    if (!c.can('sales.discount') || !c.editable) return;
    await _dialog(() async {
      final amount = await showDialog<Decimal>(
        context: context,
        builder: (_) => PosDiscount(controller: c, index: index),
      );
      if (amount != null) await c.discount(amount, index: index);
    });
  }

  Future<void> _qty(int index) async {
    await _dialog(() async {
      final value = await posAmountDialog(
        context,
        PosKeys.quantity,
        c.basket!.lines[index].quantity.toString(),
      );
      if (value != null) await c.quantity(index, posDecimal(value));
    });
  }

  Future<void> _variant(int index) async {
    await _dialog(() async {
      final replacement = await showPosMatrix(
        context,
        c,
        c.basket!.lines[index].variant,
      );
      if (replacement != null) await c.replaceVariant(index, replacement);
    });
  }

  Future<void> _stock(int index) => _dialog(
    () => showOtherBranches(context, c, c.basket!.lines[index].variant),
  );
  Future<void> _reprice(PosJson list, int currency) async {
    await _dialog(() async {
      final old = c.basket!;
      if (old.lines.isNotEmpty &&
          !await posConfirm(
            context,
            old.currency == currency
                ? PosKeys.priceChanged
                : PosKeys.currencyDiscountReset,
          ))
        return;
      await c.changeList(list, invoiceCurrency: currency);
      if (!mounted || c.notice != null || old.lines.isEmpty) return;
      final next = c.basket!;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const AppText(PosKeys.priceChanged),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final row in next.lines) ...[
                  AppText.raw(
                    row.variant.title ??
                        PosKeys.unknownProduct.tr(context: context),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      posMoney(
                        c,
                        old.lines
                            .firstWhere((l) => l.variant.id == row.variant.id)
                            .variant
                            .price!,
                      ),
                      posMoney(c, row.variant.price!),
                    ],
                  ),
                ],
              ],
            ),
          ),
          actions: [
            AppButton(PosKeys.confirm, onPressed: () => Navigator.pop(context)),
          ],
        ),
      );
    });
  }

  Future<void> _hold() async {
    if (c.editable && c.basket!.lines.isNotEmpty) {
      await c.scans.drained;
      await c.hold();
      await _heldCount();
      _focus();
    }
  }

  Future<void> _held() async {
    await _dialog(() async {
      await showDialog<void>(
        context: context,
        builder: (_) => PosHeld(controller: c),
      );
      await _heldCount();
    });
  }

  void _adjust(bool increment) {
    final lines = c.basket!.lines;
    if (!_textEditing &&
        !modal &&
        c.editable &&
        selected >= 0 &&
        selected < lines.length) {
      final value =
          lines[selected].quantity + (increment ? Decimal.one : -Decimal.one);
      if (value > Decimal.zero) c.quantity(selected, value);
    }
    _focus();
  }

  Future<void> _remove(int index) async {
    await c.remove(index);
    if (mounted) setState(() => selected = 0);
    _focus();
  }

  @override
  Widget build(BuildContext context) {
    final basket = c.basket!;
    final elapsed = DateTime.now().difference(
      DateTime.parse(c.shift!['opened_at'] as String),
    );
    final terminal = (c.shift!['pos_terminals'] as Map)['name'].toString();
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.f2): _search,
        const SingleActivator(LogicalKeyboardKey.f4): () =>
            _dialog(() => showPosCustomer(context, c)),
        const SingleActivator(LogicalKeyboardKey.f6): () => _discount(),
        const SingleActivator(LogicalKeyboardKey.f8): _pay,
        const SingleActivator(LogicalKeyboardKey.f9): _hold,
        if (!_textEditing && !modal) ...{
          const SingleActivator(LogicalKeyboardKey.numpadAdd): () =>
              _adjust(true),
          const SingleActivator(LogicalKeyboardKey.numpadSubtract): () =>
              _adjust(false),
          const SingleActivator(LogicalKeyboardKey.delete): () {
            if (!_textEditing &&
                !modal &&
                c.editable &&
                selected >= 0 &&
                selected < c.basket!.lines.length) {
              _remove(selected);
            }
          },
        },
        // Dialogs/sheets own their focused subtree. With no overlay open a
        // cashier must use the explicit exit action; Escape is harmless.
        const SingleActivator(LogicalKeyboardKey.escape): () {},
      },
      child: PosLayout(
        header: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: context.ui.spacing.sm,
              runSpacing: context.ui.spacing.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                AppText.raw(terminal, type: AppTextType.titleMedium),
                AppText.raw(c.access.state.snapshot!.username),
                AppText.raw(
                  '${elapsed.inHours}:${(elapsed.inMinutes % 60).toString().padLeft(2, '0')}',
                ),
                AppText(c.online ? PosKeys.online : PosKeys.offline),
                AppButton.raw(
                  '${PosKeys.held.tr(context: context)} ($heldCount)',
                  onPressed: c.editable ? _held : null,
                  variant: AppButtonVariant.outlined,
                ),
                AppButton(
                  PosKeys.exit,
                  onPressed: c.busy ? null : widget.onExit,
                  variant: AppButtonVariant.outlined,
                ),
                if (c.can('reconcile.cash'))
                  AppButton(
                    PosKeys.close,
                    onPressed: c.busy || basket.pending != null
                        ? null
                        : widget.onClose,
                    variant: AppButtonVariant.outlined,
                  ),
              ],
            ),
            if (basket.pending == null) ...[
              AppScanInput(
                scanService: widget.scanService,
                onScan: _scan,
                focusNode: scanFocus,
                enabled: c.editable,
                labelKey: PosKeys.scan,
              ),
              Wrap(
                spacing: context.ui.spacing.sm,
                children: [
                  AppButton.raw(
                    basket.customerName ??
                        PosKeys.customer.tr(context: context),
                    onPressed: c.editable
                        ? () => _dialog(() => showPosCustomer(context, c))
                        : null,
                    variant: AppButtonVariant.outlined,
                  ),
                  AppButton(
                    PosKeys.sound,
                    onPressed: () {
                      setState(() => c.sound = !c.sound);
                      _focus();
                    },
                    variant: c.sound
                        ? AppButtonVariant.primary
                        : AppButtonVariant.outlined,
                  ),
                ],
              ),
              Row(
                children: [
                  Expanded(
                    child: PosPicker<int>(
                      label: PosKeys.priceList,
                      selected: basket.listId,
                      enabled: c.editable,
                      options: c.priceLists
                          .map(
                            (p) => AppEntityOption(
                              value: p['price_list_id'] as int,
                              label:
                                  '${p['name']} · ${(p['price_type'] == 'RETAIL'
                                      ? PosKeys.retail
                                      : p['price_type'] == 'WHOLESALE'
                                      ? PosKeys.wholesale
                                      : PosKeys.priceList).tr(context: context)}',
                            ),
                          )
                          .toList(),
                      onChanged: (id) async {
                        if (id == null || id == basket.listId) return;
                        final list = c.priceLists.firstWhere(
                          (p) => p['price_list_id'] == id,
                        );
                        await _reprice(list, list['currency_id'] as int);
                      },
                    ),
                  ),
                  Expanded(
                    child: PosPicker<int>(
                      label: PosKeys.currency,
                      selected: basket.currency,
                      enabled: c.editable,
                      options: c.currencies.values
                          .where((v) => v['is_active'] == true)
                          .map(
                            (v) => AppEntityOption(
                              value: v['id'] as int,
                              label: v['code'].toString(),
                            ),
                          )
                          .toList(),
                      onChanged: (id) async {
                        if (id != null && id != basket.currency)
                          await _reprice(
                            c.priceLists.firstWhere(
                              (p) => p['price_list_id'] == basket.listId,
                            ),
                            id,
                          );
                      },
                    ),
                  ),
                ],
              ),
            ],
            if (scanFlash)
              Semantics(
                liveRegion: true,
                child: const AppText(
                  PosKeys.scanned,
                  type: AppTextType.titleSmall,
                ),
              ),
            PosNotice(controller: c),
          ],
        ),
        cart: PosCart(
          controller: c,
          selected: selected,
          onSelected: (i) {
            setState(() => selected = i);
            _focus();
          },
          onQuantity: _qty,
          onDiscount: _discount,
          onStock: _stock,
          onRemove: _remove,
          onVariant: _variant,
        ),
        catalog: basket.pending == null
            ? PosCatalog(
                key: ValueKey((basket.listId, basket.currency)),
                controller: c,
                focus: searchFocus,
                onAdded: _focus,
              )
            : null,
        mobileCatalogAction: basket.pending == null
            ? AppButton(
                PosKeys.search,
                onPressed: c.editable ? _search : null,
                size: AppButtonSize.large,
              )
            : null,
        summary: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const AppText(PosKeys.estimated),
            posMoney(c, basket.estimate, large: true, approx: true),
            if (c.draft?['tax'] case final Object tax) ...[
              const AppText(PosKeys.tax),
              posMoney(c, Money.fromRaw(tax, basket.currency)),
            ],
            if (basket.pending != null)
              PosAction(
                PosKeys.recover,
                primary: true,
                large: true,
                onPressed: c.busy || !c.online ? null : c.recover,
              )
            else ...[
              Wrap(
                spacing: context.ui.spacing.xs,
                runSpacing: context.ui.spacing.xs,
                children: [
                  if (c.removed != null)
                    AppButton(
                      PosKeys.undo,
                      onPressed: c.editable ? c.undo : null,
                      variant: AppButtonVariant.outlined,
                    ),
                  if (c.can('sales.discount'))
                    AppButton(
                      PosKeys.discount,
                      onPressed: c.editable ? () => _discount() : null,
                      variant: AppButtonVariant.outlined,
                    ),
                  AppButton(
                    PosKeys.hold,
                    onPressed: c.editable && basket.lines.isNotEmpty
                        ? _hold
                        : null,
                    variant: AppButtonVariant.outlined,
                  ),
                  AppButton(
                    PosKeys.refreshPrices,
                    onPressed: c.editable && basket.lines.isNotEmpty
                        ? () async {
                            await _dialog(() async {
                              if (await posConfirm(
                                context,
                                PosKeys.priceChanged,
                              ))
                                await c.refreshPrices();
                            });
                          }
                        : null,
                    variant: AppButtonVariant.outlined,
                  ),
                  AppButton(
                    PosKeys.clear,
                    onPressed: c.editable && basket.lines.isNotEmpty
                        ? () async {
                            await _dialog(() async {
                              if (await posConfirm(
                                context,
                                PosKeys.clearConfirm,
                              ))
                                await c.clear();
                            });
                          }
                        : null,
                    variant: AppButtonVariant.outlined,
                  ),
                ],
              ),
              if (!c.online)
                const AppText(PosKeys.offline)
              else if (!c.can('sales.post') ||
                  !c.can('finance.payments') ||
                  !c.can('sales.create'))
                const AppText(PosKeys.payNotAllowed)
              else if (basket.lines.isEmpty)
                const AppText(PosKeys.payEmpty),
              PosAction(
                PosKeys.pay,
                primary: true,
                large: true,
                onPressed: c.canPay ? _pay : null,
              ),
            ],
            if (!PosLayout.compact(context))
              const AppText(PosKeys.shortcuts, type: AppTextType.bodySmall),
          ],
        ),
      ),
    );
  }
}
