import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_body/app_page_body.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_screen.dart';
import 'package:accounting_software/app/features/costs/presentation/costs_history_list_config.dart';
import 'package:accounting_software/app/features/costs/presentation/localization/costs_keys.dart';

class CostsHistoryScreen extends StatelessWidget {
  const CostsHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    if (!context.watch<AccessCubit>().can(Permissions.costs.view)) {
      return const AppPageBody(child: AppText(CostsKeys.viewDenied));
    }
    return CrudListScreen(config: costsHistoryListConfig);
  }
}
