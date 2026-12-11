import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_screen.dart';
import 'package:accounting_software/app/features/pricing/price_rules/presentation/price_rules_list_config.dart';

class PriceRulesScreen extends StatelessWidget {
  const PriceRulesScreen({super.key});
  @override
  Widget build(BuildContext context) => CrudListScreen(config: priceRulesListConfig);
}
