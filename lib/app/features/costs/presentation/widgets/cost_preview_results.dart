import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import '../cubit/costs_form_cubit.dart';
import '../localization/costs_keys.dart';

class CostPreviewResults extends StatelessWidget {
  const CostPreviewResults({
    super.key, required this.model, required this.cubit,
    required this.previewRequested,
  });
  final bool model, previewRequested;
  final CostsFormCubit cubit;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
                    if (model && cubit.modelLookupFailure != null)
                      const AppText(CostsKeys.previewUnavailable),
                    if (model && cubit.modelVariantIds.isNotEmpty)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const AppText(CostsKeys.affectedVariants),
                          AppText.raw(cubit.modelVariantIds.length.toString()),
                        ],
                      ),
                    if (previewRequested && cubit.previewFailure != null)
                      const AppText(CostsKeys.previewUnavailable),
                    if (cubit.preview.isNotEmpty) ...[
                      const AppText(CostsKeys.quantityOnHand),
                      for (final item in cubit.preview)
                        AppText.raw(
                          '${item.quantityOnHand} · ${item.oldAverageCost} → '
                          '${item.newAverageCost} · ${item.valuationDelta}',
                        ),
                    ],
    ],
  );
}
