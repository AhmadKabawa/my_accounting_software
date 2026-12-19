import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/features/finance/shared/currency_options_cubit.dart';

/// Rebuilds when the currencies arrive, so a database id is never shown.
class CurrencyCodesBuilder extends StatelessWidget {
  const CurrencyCodesBuilder({super.key, required this.builder});

  final Widget Function(BuildContext context, String Function(int id) code)
  builder;

  static const _pending = '…';

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<CurrencyOptionsCubit, CurrencyOptionsState>(
        builder: (context, state) =>
            builder(context, (id) => state.byId(id)?.code ?? _pending),
      );
}
