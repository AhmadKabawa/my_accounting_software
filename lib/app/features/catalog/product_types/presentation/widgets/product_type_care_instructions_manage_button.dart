import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/features/catalog/care_instructions/presentation/routing/care_instructions_routes.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/cubit/product_type_details/product_type_details_state.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/cubit/product_type_details/product_type_details_cubit.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/localization/product_types_keys.dart';

class ProductTypeCareInstructionsManageButton extends StatelessWidget {
  const ProductTypeCareInstructionsManageButton({
    super.key,
    required this.cubit,
  });

  final ProductTypeDetailsCubit cubit;

  @override
  Widget build(BuildContext context) => AppButton(
    ProductTypesKeys.manageCareInstructions,
    size: AppButtonSize.small,
    variant: AppButtonVariant.secondary,
    onPressed: () async {
      await context.push<void>(CareInstructionsRoutes.careInstructions.path);
      if (context.mounted) {
        await cubit.loadOptions(
          ProductTypeDetailsSection.careInstructions,
          force: true,
        );
      }
    },
  );
}
