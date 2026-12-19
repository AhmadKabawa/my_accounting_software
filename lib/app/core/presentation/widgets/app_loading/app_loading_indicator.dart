import 'package:flutter/material.dart';

import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/app_enums.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';

class AppLoadingIndicator extends StatelessWidget {
  const AppLoadingIndicator({super.key, this.color});

  final Color? color;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: AppIconSize.sm.of(context),
      child: CircularProgressIndicator(
        strokeWidth: AppBorderWidth.thick.of(context),
        color: color,
      ),
    );
  }
}
