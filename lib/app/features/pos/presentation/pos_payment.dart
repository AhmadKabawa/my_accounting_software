import 'dart:async';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/services.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_divider/app_divider.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_loading/app_loading_indicator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_input.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_picker_field/app_date_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_text.dart';
import 'package:accounting_software/app/core/foundation/date/date_only.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import '../domain/pos_keys.dart';
import '../domain/pos_models.dart';
import 'pos_controller.dart';
import 'pos_widgets.dart';

part 'pos_payment_logic.part.dart';
part 'pos_payment_view.part.dart';
part 'pos_payment_line.part.dart';

class PosPayment extends StatefulWidget {
  const PosPayment({
    super.key,
    required this.controller,
    required this.accounts,
    required this.draft,
  });
  final PosController controller;
  final List<PosJson> accounts;
  final PosJson draft;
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
  int get currency => widget.draft['currency_id'] as int;
  Decimal get total => posDecimal(widget.draft['total_amount']);
  final tenders = <_Tender>[];
  final change = TextEditingController();
  DateTime? dueDate;
  int? changeAccount, changeParent;
  PosJson? plan;
  bool busy = false;
  int _revision = 0;
  Timer? debounce;
  bool autoChange = true;
  PosJson account(int id) =>
      widget.accounts.firstWhere((a) => a['account_id'] == id);
  String defaultMethod(PosJson a) =>
      a['account_type'] == 'CASH' ? 'CASH' : 'CARD';
  @override
  void initState() {
    super.initState();
    final exact = widget.accounts.where(
      (a) => a['account_type'] == 'CASH' && a['currency_id'] == currency,
    );
    if (exact.isNotEmpty) {
      tenders.add(
        _Tender(exact.first['account_id'] as int, 'CASH', total.toString()),
      );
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

  @override
  Widget build(BuildContext context) => BlocBuilder<PosController, int>(
    bloc: c,
    builder: (context, _) => this._buildDialog(context),
  );
}
