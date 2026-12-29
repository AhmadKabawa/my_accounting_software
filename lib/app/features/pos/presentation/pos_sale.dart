import 'dart:async';
import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/features/sales/presentation/routing/sales_routes.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/platform/scan/scan.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_dropdown_menu/app_dropdown_menu.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_count_badge/count_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/pos_layout/pos_layout.dart';
import '../domain/pos_keys.dart';
import 'localization/pos_counter_keys.dart';
import '../domain/pos_models.dart';
import 'localization/pos_collection_keys.dart';
import 'pos_basket_tabs.dart';
import 'pos_cart.dart';
import 'pos_print.dart';
import 'pos_price_check.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'pos_catalog.dart';
import 'pos_controller.dart';
import 'pos_customer.dart';
import 'pos_customer_balances.dart';
import 'pos_held.dart';
import 'pos_inline_discount.dart';
import 'pos_variant_matrix.dart';
import 'pos_payment.dart';
import 'pos_widgets.dart';
import 'routing/pos_routes.dart';

part 'pos_sale_actions.part.dart';
part 'pos_sale_header.part.dart';
part 'pos_sale_cart_header.part.dart';
part 'pos_sale_layout.part.dart';

class PosSale extends StatefulWidget {
  const PosSale({
    super.key,
    required this.controller,
    required this.scanService,
    required this.onExit,
    this.printer,
    required this.onClose,
    this.checkExpense,
    this.onAddExpense,
    this.onCollection,
  });
  final PosController controller;
  final ScanService scanService;
  final PrintDocumentService? printer;
  final VoidCallback onExit, onClose;
  final Future<AppKey?> Function(int session)? checkExpense;
  final Future<void> Function(BuildContext context, int session)? onAddExpense;
  final Future<void> Function(BuildContext context, int session)? onCollection;
  @override
  State<PosSale> createState() => _PosSaleState();
}

class _PosSaleState extends State<PosSale> {
  PosController get c => widget.controller;
  final searchFocus = FocusNode();
  final cartScroll = ScrollController();
  void _added() {
    final lines = c.basket!.lines;
    final index = lines.indexWhere((line) => line.variant.id == c.addedVariant);
    if (index >= 0) _updateUi(() => selected = index);
    if (index == lines.length - 1 && cartScroll.hasClients)
      cartScroll.jumpTo(0);
    _focus();
  }

  int selected = 0;
  bool modal = false;
  Future<AppKey?>? _expenseCheck;
  int heldCount = 0;
  Timer? timer, flashTimer;
  bool scanFlash = false;
  @override
  void initState() {
    super.initState();
    selected = c.basket!.lines.length - 1;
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
    cartScroll.dispose();
    searchFocus.dispose();
    super.dispose();
  }

  bool get _textEditing {
    final focused = FocusManager.instance.primaryFocus?.context;
    return focused?.widget is EditableText ||
        focused?.findAncestorStateOfType<EditableTextState>() != null;
  }

  void _updateUi(VoidCallback change) {
    if (mounted) setState(change);
  }

  void _focusChanged() {
    if (mounted) setState(() {});
  }

  void _focus() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted && !modal && c.editable && !PosLayout.compact(context)) {
      searchFocus.requestFocus();
    }
  });
  Future<void> _checkPrice() => _dialog(() async {
    await showDialog<void>(
      context: context,
      builder: (_) => PosPriceCheck(controller: c, scanner: widget.scanService),
    );
  });

  int _heldRevision = 0;
  Future<void> _heldCount() async {
    final revision = ++_heldRevision;
    try {
      final rows = await c.repo.heldDrafts(c.session!);
      if (mounted && revision == _heldRevision)
        setState(
          () => heldCount = rows.where((d) => !c.isOpenDraft(d.uuid)).length,
        );
    } catch (e) {
      if (mounted && revision == _heldRevision) c.report(e);
    }
  }

  @override
  Widget build(BuildContext context) => this._buildLayout(context);
}
