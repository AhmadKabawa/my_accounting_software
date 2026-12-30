import 'dart:async';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/core/platform/scan/scan.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_loading/app_loading_indicator.dart';
import 'package:accounting_software/app/core/presentation/widgets/pos_layout/pos_layout.dart';
import '../domain/pos_keys.dart';
import '../domain/pos_models.dart';
import 'pos_close.dart';
import 'pos_collection_dialog.dart';
import 'localization/pos_collection_keys.dart';
import 'pos_controller.dart';
import 'pos_receipt.dart';
import 'pos_reconciliations.dart';
import 'pos_sale.dart';
import 'pos_shift_open.dart';
import 'pos_widgets.dart';
import 'routing/pos_routes.dart';

/// Route-level owner of the shift, cart and receipt lifecycle.
class PosWorkspacePage extends StatefulWidget {
  const PosWorkspacePage({
    super.key,
    required this.createController,
    required this.scanService,
    required this.printer,
    required this.saleRoute,
    this.checkExpense,
    this.onAddExpense,
  });
  final PosController Function() createController;
  final ScanService scanService;
  final PrintDocumentService printer;
  final bool saleRoute;
  final Future<AppKey?> Function(int session)? checkExpense;
  final Future<void> Function(BuildContext context, int session)? onAddExpense;
  @override
  State<PosWorkspacePage> createState() => _PosWorkspacePageState();
}

class _PosWorkspacePageState extends State<PosWorkspacePage> {
  late final PosController c = widget.createController();
  bool opening = true;
  bool _saleNavigationScheduled = false;
  StreamSubscription<AccessState>? accessSubscription;
  @override
  void initState() {
    super.initState();
    accessSubscription = c.access.stream.listen((state) {
      if (state.isReady && c.shift == null && !opening) {
        _load();
      }
      if (state.isReady &&
          c.shift != null &&
          c.shift!.branchId != state.selectedBranchId &&
          mounted) {
        context.go('/home');
      }
    });
    _load();
  }

  Future<void> _load() async {
    await c.load();
    if (!mounted) return;
    if (widget.saleRoute && c.allowed) {
      final own = c.sessions.where(
        (s) => s.cashierUserId == c.access.state.snapshot?.userId,
      );
      if (own.isNotEmpty) await c.select(own.first);
    }
    if (mounted) setState(() => opening = false);
  }

  @override
  void dispose() {
    accessSubscription?.cancel();
    c.close();
    super.dispose();
  }

  bool get _canCollect => c.allowed && c.can('finance.payments');

  Future<void> _collections(BuildContext context, int? session) async {
    if (!_canCollect || c.busy) return;
    await showPosCollection(context, gateway: c.repo, storage: c.storage,
      access: c.access, sendPrint: widget.printer.print, session: session);
  }

  Future<void> _showLastReceipt() async {
    final receipt = c.lastReceipt;
    if (receipt == null || !mounted) return;
    await showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        child: PosReceipt(
          controller: c,
          printer: widget.printer,
          receiptData: receipt,
        ),
      ),
    );
  }

  Future<void> _close(PosShiftSession session) async {
    final baskets = <PosBasket>[
      if (c.basket != null) c.basket!,
      ...c.basketTabs,
    ];
    if (baskets.any(
      (basket) =>
          basket.pending != null ||
          (basket.lines.isNotEmpty && basket.receipt == null),
    )) {
      c.notice = PosKeys.basketMustBeHeldOrCleared;
      c.changed();
      return;
    }
    final closed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PosClose(controller: c, session: session.id),
    );
    if (closed == true && mounted) {
      c.shift = null;
      c.basket = null;
      c.basketTabs.clear();
      c.activeBasketTab = 0;
      c.notice = PosKeys.closed;
      _saleNavigationScheduled = false;
      await c.load();
      if (mounted && widget.saleRoute) context.go('/pos');
    }
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<PosController, int>(
    bloc: c,
    builder: (context, state) {
      final basket = c.basket;
      if (!opening && basket != null && c.shift != null) {
        if (!widget.saleRoute && !_saleNavigationScheduled) {
          _saleNavigationScheduled = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) context.go('/pos/sale');
          });
        }
        // The sale route owns the cashier layout after navigation.
        if (!widget.saleRoute) return const Center(child: AppLoadingIndicator());
        if (basket.receipt != null)
          return PosLayout(
            header: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const AppText(PosKeys.receipt, type: AppTextType.titleLarge),
                AppButton(
                  PosKeys.exit,
                  onPressed: () => context.go('/home'),
                  variant: AppButtonVariant.outlined,
                ),
              ],
            ),
            cart: PosReceipt(controller: c, printer: widget.printer),
            summary: const SizedBox.shrink(),
          );
        return PosSale(
          controller: c,
          scanService: widget.scanService,
          onExit: () => context.go('/home'),
          onClose: () => _close(c.shift!),
          checkExpense: widget.checkExpense,
          onAddExpense: widget.onAddExpense,
          onCollection: _collections,
          onLastReceipt: c.lastReceipt == null ? null : _showLastReceipt,
        );
      }
      return PosLayout(
        header: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: context.ui.spacing.sm,
          runSpacing: context.ui.spacing.sm,
          children: [
            const AppText(PosKeys.title, type: AppTextType.titleLarge),
            if (!opening && _canCollect)
              AppButton(
                PosCollectionKeys.recovery,
                onPressed: c.busy ? null : () => _collections(context, null),
                variant: AppButtonVariant.outlined,
              ),
            if (c.access.can(PosRoutes.historyRead))
              AppButton(
                PosKeys.shiftHistory,
                onPressed: () => context.push(PosRoutes.history.path),
                variant: AppButtonVariant.outlined,
              ),
            AppButton(
              PosKeys.exit,
              onPressed: () => context.go('/home'),
              variant: AppButtonVariant.outlined,
            ),
          ],
        ),
        cart: opening
            ? const Center(child: AppLoadingIndicator())
            : PosShiftOpen(controller: c, onClose: _close),
        summary: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!opening &&
                (c.can('accounting.post') ||
                    (c.can('reconcile.cash') && c.can('pos.manage'))))
              AppButton(
                PosKeys.reconcileHistory,
                onPressed: c.busy
                    ? null
                    : () => showDialog<void>(
                        context: context,
                        builder: (_) => PosReconciliations(controller: c),
                      ),
                variant: AppButtonVariant.outlined,
              ),
            PosNotice(controller: c),
            if (c.notice != null)
              AppButton(PosKeys.retry, onPressed: c.busy ? null : c.load),
          ],
        ),
      );
    },
  );
}
