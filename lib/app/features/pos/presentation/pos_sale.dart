import 'dart:async';
import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/features/sales/presentation/routing/sales_routes.dart';
import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/platform/scan/scan.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button_style.dart'
    show AppButtonStyle;
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_dropdown_menu/app_dropdown_menu.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/pos_layout/pos_layout.dart';
import '../domain/pos_keys.dart';
import '../domain/pos_models.dart';
import 'localization/pos_collection_keys.dart';
import 'localization/pos_workspace_keys.dart';
import 'pos_basket_tabs.dart';
import 'pos_cart.dart';
import 'pos_catalog.dart';
import 'pos_controller.dart';
import 'pos_customer.dart';
import 'pos_customer_balances.dart';
import 'pos_held.dart';
import 'pos_floor_orders.dart';
import 'pos_inline_discount.dart';
import 'pos_line_editor.dart';
import 'pos_variant_matrix.dart';
import 'pos_payment.dart';
import 'pos_widgets.dart';
import 'routing/pos_routes.dart';

part 'pos_sale_actions.part.dart';
part 'pos_sale_header.part.dart';
part 'pos_sale_cart_header.part.dart';
part 'pos_sale_layout.part.dart';
part 'pos_sale_payment.part.dart';
part 'pos_sale_summary.part.dart';

class PosSale extends StatefulWidget {
  const PosSale({
    super.key,
    required this.controller,
    required this.scanService,
    required this.onExit,
    required this.onClose,
    this.checkExpense,
    this.onAddExpense,
    this.onCollection,
    this.onLastReceipt,
  });
  final PosController controller;
  final ScanService scanService;
  final VoidCallback onExit, onClose;
  final Future<AppKey?> Function(int session)? checkExpense;
  final Future<void> Function(BuildContext context, int session)? onAddExpense;
  final Future<void> Function(BuildContext context, int session)? onCollection;
  final VoidCallback? onLastReceipt;
  @override
  State<PosSale> createState() => _PosSaleState();
}

class _PosSaleState extends State<PosSale> {
  PosController get c => widget.controller;
  final searchFocus = FocusNode();
  final _workspaceFocus = FocusNode();
  int selected = 0;
  PosLine? _editingLine;
  PosLineEdit? _editingMode;
  String? _editingBasket;
  bool _expandedDue = false;
  bool _preparingPayment = false;
  Widget? _payment;
  bool modal = false;
  bool _compact = true;
  Future<AppKey?>? _expenseCheck;
  int? heldCount;
  int _heldRevision = 0;
  bool _addingTab = false;
  bool _invoiceOpen = false;
  final _catalogKey = GlobalKey();
  bool get _browsing => _compact && !_invoiceOpen && c.basket?.pending == null;
  Timer? timer, flashTimer;
  bool scanFlash = false;
  VoidCallback? _toggleDiscount;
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
    searchFocus.dispose();
    _workspaceFocus.dispose();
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

  void _dismissPayment() {
    if (!mounted) return;
    setState(() => _payment = null);
    _focus();
  }

  void _focusChanged() {
    if (mounted) setState(() {});
  }

  void _focus() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted && !modal && _payment == null && c.editable && !_compact) {
      searchFocus.requestFocus();
    }
  });
  Future<void> _heldCount() async {
    final session = c.session;
    if (session == null) return;
    final revision = ++_heldRevision;
    bool current() => mounted && session == c.session && revision == _heldRevision;
    try {
      final rows = await c.repo.heldDrafts(session);
      if (current()) setState(() => heldCount = rows.length);
    } catch (e) {
      if (!current()) return;
      setState(() => heldCount = null);
      c.report(e);
    }
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      // F2 and scanner focus must follow the area left by the sidebar.
      _compact = bounds.maxWidth < PosLayout.wideBreakpoint;
      return this._buildLayout(context);
    },
  );
}
