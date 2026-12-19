import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_screen.dart';
import 'package:accounting_software/app/features/pricing/price_lists/presentation/price_lists_list_config.dart';

class PriceListsScreen extends StatelessWidget {
  const PriceListsScreen({super.key});
  @override
  Widget build(BuildContext context) =>
      CrudListScreen(config: priceListsListConfig);
}
