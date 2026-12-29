import 'dart:async';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/services.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_divider/app_divider.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_loading/app_loading_indicator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_input.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_picker_field/app_date_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_text.dart';
import 'package:accounting_software/app/core/foundation/date/date_only.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/localization/keys/erp_error_keys.dart';
import '../domain/pos_keys.dart';
import 'localization/pos_counter_keys.dart';
import '../domain/pos_models.dart';
import 'pos_controller.dart';
import 'pos_print.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_switch/app_switch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_dropdown_menu/app_dropdown_menu.dart';
import 'pos_customer_balances.dart';
import 'pos_payment_keypad.dart';
import 'pos_widgets.dart';

part 'pos_payment_logic.part.dart';
part 'pos_payment_print.part.dart';
part 'pos_payment_change.part.dart';
part 'pos_payment_checkout.dart';
part 'pos_payment_exact.part.dart';
part 'pos_payment_view.part.dart';
part 'pos_payment_preview.part.dart';
part 'pos_payment_line.part.dart';

class PosPayment extends StatefulWidget {
  const PosPayment({
    super.key,
    required this.controller,
    required this.accounts,
    required this.draft,
    this.preferExact = false,
  });
  final PosController controller;
  final List<PosPaymentAccount> accounts;
  final PosJson draft;
  final bool preferExact;
  @override
  State<PosPayment> createState() => _PosPaymentState();
}

class _Tender {
  _Tender(this.account, this.method, String initial)
    : amount = TextEditingController(text: initial);
  int account;
  String method;
  final TextEditingController amount;
  void dispose() => amount.dispose();
}

class _PosPaymentState extends State<PosPayment> {
  PosController get c => widget.controller;
  PosJson get currentDraft => c.draft ?? widget.draft;
  int get currency => currentDraft['currency_id'] as int;
  Decimal get total => posDecimal(currentDraft['total_amount']);
  final tenders = <_Tender>[];
  final change = TextEditingController();
  DateTime? dueDate;
  int? changeAccount, changeParent;
  PosPaymentPreview? plan;
  bool busy = false, quoting = false;
  int _revision = 0;
  Timer? debounce;
  bool exact = false;
  bool printing = true, printLoading = true, printError = false, gift = false;
  int width = 80;
  bool showKeypad = false, editChange = false;
  bool get locked => busy || printLoading;
  bool scanInput = false;
  bool autoChange = true;
  int activeTender = 0;
  TextEditingController? get activeAmount => activeTender < 0
      ? change
      : activeTender < tenders.length
      ? tenders[activeTender].amount
      : null;

  void _keypadInput(String key) {
    final input = activeAmount;
    if (busy || input == null) return;
    final selected = input.selection;
    var value = selected.start == 0 && selected.end == input.text.length
        ? ''
        : posNumber(input.text);
    if (key == '⌫') {
      if (value.isNotEmpty) value = value.substring(0, value.length - 1);
    } else if (key != '.' || !value.contains('.')) {
      value += key;
    }
    input.text = value;
    if (activeTender < 0) {
      _dirty();
    } else {
      _tenderChanged();
    }
  }

  PosPaymentAccount account(int id) =>
      widget.accounts.firstWhere((a) => a.accountId == id);
  String defaultMethod(PosPaymentAccount a) =>
      a.accountType == 'CASH' ? 'CASH' : 'CARD';
  int _accountPriority(PosPaymentAccount account) =>
      (account.currencyId == currency ? 0 : 2) +
      (account.accountType == 'CASH' ? 0 : 1);

  List<PosPaymentAccount> get prioritizedAccounts =>
      [...widget.accounts]..sort((a, b) {
        final order = _accountPriority(a).compareTo(_accountPriority(b));
        return order == 0 ? a.accountId.compareTo(b.accountId) : order;
      });

  PosPaymentAccount get nextAccount {
    final accounts = prioritizedAccounts;
    return accounts.firstWhere(
      (a) => !tenders.any((t) => t.account == a.accountId),
      orElse: () => accounts.first,
    );
  }

  @override
  void initState() {
    super.initState();
    _readPrinting();
    final accounts = prioritizedAccounts;
    if (accounts.isEmpty) return;
    final choices = this._exactAccounts;
    exact = widget.preferExact && choices.isNotEmpty && total > Decimal.zero;
    final first = exact ? choices.first : accounts.first;
    final sameCurrency = first.currencyId == currency;
    tenders.add(
      _Tender(
        first.accountId,
        defaultMethod(first),
        sameCurrency ? total.toString() : '',
      ),
    );
    if (sameCurrency) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _preview();
      });
    }
  }

  @override
  void dispose() {
    debounce?.cancel();
    for (final line in tenders) {
      line.dispose();
    }
    change.dispose();
    super.dispose();
  }

  void _updateUi(VoidCallback change) {
    if (mounted) setState(change);
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<PosController, int>(
    bloc: c,
    builder: (context, _) => PopScope(
      canPop: !locked,
      child: exact ? this._exactDialog(context) : this._buildDialog(context),
    ),
  );
}
