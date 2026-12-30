import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_skeleton/app_skeleton.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/home/domain/dashboard.dart';
import 'package:accounting_software/app/features/home/presentation/cubit/dashboard_cubit.dart';
import 'package:accounting_software/app/features/home/presentation/localization/home_keys.dart';

class IndicatorContent extends StatelessWidget {
  const IndicatorContent(this.id, {super.key, required this.builder});
  final Indicator id;
  final Widget Function(DashboardValue) builder;

  @override
  Widget build(BuildContext context) {
    final values = context.watch<DashboardCubit>().state.values;
    if (!values.containsKey(id)) {
      return id == Indicator.sales
          ? const AppSkeleton.card()
          : const AppSkeleton.line();
    }
    final result = values[id];
    if (result != null) return builder(result);
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        AppText(
          HomeKeys.unavailable,
          type: AppTextType.bodySmall,
          color: context.ui.theme.colors.error,
        ),
        AppIconButton(
          AppIcons.refresh,
          tooltipKey: CommonKeys.retry,
          onPressed: () => context.read<DashboardCubit>().retry(id),
        ),
      ],
    );
  }
}
