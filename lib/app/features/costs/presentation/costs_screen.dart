import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/foundation/config/app_config.dart';
import 'package:accounting_software/app/core/foundation/product_line/product_cost_line_adapter.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_body/app_page_body.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_screen.dart';
import 'package:accounting_software/app/features/costs/presentation/costs_list_config.dart';
import 'package:accounting_software/app/features/costs/presentation/localization/costs_keys.dart';
import 'cubit/product_cost_list_cubit.dart';
import 'product_cost_list_config.dart';

class CostsScreen extends StatefulWidget {
  const CostsScreen({super.key});

  @override
  State<CostsScreen> createState() => _CostsScreenState();
}

class _CostsScreenState extends State<CostsScreen> {
  bool _showVariants = false;

  @override
  Widget build(BuildContext context) {
    if (!context.watch<AccessCubit>().can(Permissions.costs.view)) {
      return const AppPageBody(child: AppText(CostsKeys.viewDenied));
    }
    if (AppConfig.productRollups &&
        !_showVariants &&
        sl.isRegistered<ProductCostListCubit>() &&
        sl.isRegistered<ProductCostLineAdapter>()) {
      return CrudListScreen(
        config: productCostListConfig(
          showVariantList: () => setState(() => _showVariants = true),
        ),
      );
    }
    return CrudListScreen(config: costsListConfig);
  }
}
