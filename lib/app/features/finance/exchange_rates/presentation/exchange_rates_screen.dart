import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_screen.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/cubit/exchange_rates_list_cubit.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/cubit/latest_rates_cubit.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/exchange_rates_list_config.dart';
import 'package:accounting_software/app/features/finance/shared/currency_options_cubit.dart';
class ExchangeRatesScreen extends StatelessWidget {
 const ExchangeRatesScreen({super.key});
 @override Widget build(BuildContext context)=>MultiBlocProvider(providers:[
  BlocProvider(create:(_)=>sl<CurrencyOptionsCubit>()..load()),
  BlocProvider(create:(_)=>sl<LatestRatesCubit>()..load()),
 ],child:CrudListScreen(config:exchangeRatesListConfig));
}
