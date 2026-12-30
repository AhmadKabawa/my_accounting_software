import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_loading/app_loading_indicator.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:flutter/material.dart';

import '../domain/cash.dart';
import 'cash_keys.dart';
import 'cash_list_cubit.dart';

class CashAccountFilter extends StatefulWidget {
  const CashAccountFilter({
    super.key,
    required this.cubit,
    required this.selected,
  });

  final CashCountListCubit cubit;
  final int? selected;

  @override
  State<CashAccountFilter> createState() => _CashAccountFilterState();
}

class _CashAccountFilterState extends State<CashAccountFilter> {
  late Future<List<CashAccount>> _accounts = widget.cubit.loadAccounts();

  @override
  void didUpdateWidget(covariant CashAccountFilter oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.cubit != widget.cubit) {
      _accounts = widget.cubit.loadAccounts();
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _accounts,
    builder: (context, state) {
      if (state.connectionState != ConnectionState.done) {
        return const AppLoadingIndicator();
      }
      if (state.hasError) {
        final error = state.error;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            InlineBanner(
              messageKey: error is Failure
                  ? error.messageKey
                  : const ServerFailure().messageKey,
              variant: InlineBannerVariant.error,
            ),
            AppButton(
              CashCountKeys.retry,
              onPressed: () => setState(() {
                _accounts = widget.cubit.loadAccounts();
              }),
            ),
          ],
        );
      }
      return CoreEntityPickerField<int>.fromSource(
        label: CashCountKeys.account.tr(context: context),
        selected: [if (widget.selected case final id?) id],
        source: EntityPickerSource<int>(
          unknownItemLabel: CashCountKeys.noCash.tr(context: context),
          options: [
            for (final account in state.data ?? const <CashAccount>[])
              AppEntityOption(value: account.id, label: account.name),
          ],
        ),
        onChanged: (ids) => widget.cubit.setQuery(
          widget.cubit.state.query.change(accountId: (ids.firstOrNull,)),
        ),
      );
    },
  );
}
