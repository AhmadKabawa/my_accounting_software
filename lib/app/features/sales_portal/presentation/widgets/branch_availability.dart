import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_details_panel/app_details_panel.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_loading/app_loading_indicator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:flutter/material.dart';

import '../../domain/portal_product_models.dart';
import '../localization/portal_keys.dart';
import 'product_card.dart';

class BranchAvailability extends StatelessWidget {
  const BranchAvailability({
    super.key,
    required this.rows,
    required this.error,
    required this.close,
    required this.retry,
  });

  final List<PortalBranchStockRow>? rows;
  final AppKey? error;
  final VoidCallback close, retry;

  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerEnd,
    child: AppDetailsPanel(
      titleKey: PortalKeys.other,
      closeLabelKey: CommonKeys.cancel,
      onClose: close,
      flexibleBody: true,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (error != null) ...[
              AppText(error!),
              AppButton(CommonKeys.retry, onPressed: retry),
            ] else if (rows == null)
              const AppLoadingIndicator()
            else if (rows!.isEmpty)
              const AppText(PortalKeys.noResults)
            else
              for (final row in rows!)
                Wrap(
                  children: [
                    AppText.raw(row.branchName),
                    ?portalBadge(row.stock, customer: false),
                  ],
                ),
          ],
        ),
      ),
    ),
  );
}
