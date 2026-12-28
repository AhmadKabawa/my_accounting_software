import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_display_batch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/features/finance/payments/presentation/cubit/payment_editor_cubit.dart';
import 'payment_summary.dart';
import 'payment_vouchers_screen.dart';

class PaymentPartyPicker extends StatelessWidget {
  const PaymentPartyPicker({super.key, required this.editor});

  final PaymentEditorCubit editor;

  @override
  Widget build(BuildContext context) {
    final c = editor;
    int name(AppEntityOption<int> a, AppEntityOption<int> b) {
      final order = a.label.toLowerCase().compareTo(b.label.toLowerCase());
      return order == 0 ? a.value.compareTo(b.value) : order;
    }

    int balance(AppEntityOption<int> a, AppEntityOption<int> b) {
      final left = c.pickerBalances[a.value]
          ?.where((m) => m.currencyId == c.refs.base)
          .firstOrNull;
      final right = c.pickerBalances[b.value]
          ?.where((m) => m.currencyId == c.refs.base)
          .firstOrNull;
      if (left == null || right == null) {
        return left == right
            ? name(a, b)
            : left == null
            ? 1
            : -1;
      }
      final order = right.amount.abs().compareTo(left.amount.abs());
      return order == 0 ? name(a, b) : order;
    }

    return CoreEntityPickerField<int>(
      label: K.party.tr(context: context),
      selected: [if (c.party case final party?) party],
      enabled:
          c.invoice == null &&
          !c.targetedRefund &&
          (!c.refund || c.refundToCustomer != null),
      options: [
        for (final party in c.eligibleParties.entries)
          AppEntityOption(value: party.key, label: party.value),
      ],
      sorts: [
        AppEntitySort(
          id: 'name',
          label: K.party.tr(context: context),
          compare: name,
        ),
        if (c.pickerBalances.isNotEmpty)
          AppEntitySort(
            id: 'balance',
            label: K.baseBalance.tr(context: context),
            compare: balance,
          ),
      ],
      initialLocalSortId: 'name',
      filters: [
        if (c.pickerBalances.isNotEmpty)
          AppEntityFilter(
            id: 'balance',
            label: K.before.tr(context: context),
            values: [
              AppEntityFilterValue(
                id: 'outstanding',
                label: K.hasBalance.tr(context: context),
                matches: (option) =>
                    c.pickerBalances[option.value]?.isNotEmpty ?? false,
              ),
            ],
          ),
      ],
      optionContentBuilder: (context, option, _) {
        final balances = c.pickerBalances[option.value] ?? const [];
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppText.raw(option.label),
            if (balances.isNotEmpty)
              AppMoneyDisplayBatch(
                amounts: const [],
                kind: AppMoneyBatchKind.book,
                child: Wrap(
                  children: [
                    for (final money in balances)
                      AppBatchedMoneyText.resolved(
                        money: money,
                        currency: paymentCurrency(context, c, money),
                      ),
                  ],
                ),
              ),
          ],
        );
      },
      onChanged: (values) => c.select(partyId: values.firstOrNull),
    );
  }
}
