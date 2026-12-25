import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_screen.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/cubit/latest_rates_cubit.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_launcher.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/pages/exchange_rates/exchange_rates_list_config.dart';
import 'package:accounting_software/app/features/finance/shared/currency_options_cubit.dart';

class ExchangeRatesScreen extends StatelessWidget {
  const ExchangeRatesScreen({super.key, this.openEditor = false});
  final bool openEditor;

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(create: (_) => sl<CurrencyOptionsCubit>()..load()),
      BlocProvider(create: (_) => sl<LatestRatesCubit>()..load()),
    ],
    child: _ExchangeRatesList(openEditor: openEditor),
  );
}

class _ExchangeRatesList extends StatefulWidget {
  const _ExchangeRatesList({required this.openEditor});
  final bool openEditor;

  @override
  State<_ExchangeRatesList> createState() => _ExchangeRatesListState();
}

class _ExchangeRatesListState extends State<_ExchangeRatesList> {
  int _revision = 0;

  @override
  void initState() {
    super.initState();
    if (widget.openEditor)
      WidgetsBinding.instance.addPostFrameCallback((_) => _add());
  }

  Future<void> _add() async {
    if (!mounted) return;
    final access = context.read<AccessCubit>();
    if (!access.can(Permissions.fxRates.manual) &&
        !access.can(Permissions.fxRates.manage))
      return;
    final id = await showExchangeRateEditor(context);
    if (id == null || !mounted) return;
    context.read<LatestRatesCubit>().load();
    setState(() => _revision++);
  }

  @override
  Widget build(BuildContext context) =>
      CrudListScreen(key: ValueKey(_revision), config: exchangeRatesListConfig);
}
