import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stepper/app_stepper.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/domain/product_slug_conflict_failure.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/presentation/cubit/product_wizard_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/presentation/cubit/product_wizard_state.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/presentation/localization/wizard_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/presentation/widgets/product_wizard_basics_step.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/presentation/widgets/product_wizard_catalog_step.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/product_details_quick_add.dart';

class ProductWizardForm extends StatelessWidget {
  const ProductWizardForm({
    super.key,
    required this.wizard,
    required this.nameController,
    required this.modelCodeController,
    required this.descriptionController,
    required this.types,
    required this.brands,
    required this.countries,
    required this.categories,
    required this.genders,
    required this.onStateChanged,
    required this.onCreated,
    this.quickSetup = false,
  });

  final ProductWizardCubit wizard;
  final TextEditingController nameController;
  final TextEditingController modelCodeController;
  final TextEditingController descriptionController;
  final LookupPickerCubit types;
  final LookupPickerCubit brands;
  final LookupPickerCubit countries;
  final LookupPickerCubit categories;
  final LookupPickerCubit genders;
  final VoidCallback onStateChanged;
  final void Function(BuildContext context, int productId) onCreated;
  final bool quickSetup;

  Widget _basics(BuildContext context, ProductWizardState state) =>
      ProductWizardBasicsStep(
        state: state,
        wizard: wizard,
        nameController: nameController,
        modelCodeController: modelCodeController,
        descriptionController: descriptionController,
        types: types,
        brands: brands,
        countries: countries,
      );

  Widget _catalog(BuildContext context, ProductWizardState state) =>
      ProductWizardCatalogStep(
        state: state,
        wizard: wizard,
        categories: categories,
        genders: genders,
        quickAdd: (kind, cubit) => ProductDetailsQuickAdd.quickAdd(
          label: ProductWizardKeys.addNew.tr(context: context),
          kind: kind,
          cubit: cubit,
        ),
      );

  @override
  Widget build(BuildContext context) => BlocProvider.value(
    value: wizard,
    child: BlocListener<ProductWizardCubit, ProductWizardState>(
      listener: (context, state) {
        if (modelCodeController.text != state.modelCode) {
          modelCodeController.value = TextEditingValue(
            text: state.modelCode,
            selection: TextSelection.collapsed(offset: state.modelCode.length),
          );
        }
        onStateChanged();
        final id = state.productId;
        if (state.status == ProductWizardStatus.success && id != null) {
          onCreated(context, id);
        }
      },
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: context.ui.screen.maxContentWidth,
              ),
              child: SingleChildScrollView(
                padding: EdgeInsets.all(context.ui.spacing.lg),
                child: BlocBuilder<ProductWizardCubit, ProductWizardState>(
                  builder: (context, state) {
                    final step = state.step;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AppText(
                          quickSetup
                              ? ProductWizardKeys.quickCreate
                              : ProductWizardKeys.pageTitle,
                          type: AppTextType.titleLarge,
                        ),
                        SizedBox(height: context.ui.spacing.xs),
                        AppText(
                          quickSetup
                              ? ProductWizardKeys.quickSetupVariantStep
                              : ProductWizardKeys.pageDescription,
                          type: AppTextType.bodyMedium,
                        ),
                        SizedBox(height: context.ui.spacing.lg),
                        AppStepper(
                          currentIndex: step,
                          steps: const [
                            AppStep(label: ProductWizardKeys.basicStep),
                            AppStep(label: ProductWizardKeys.catalogStep),
                          ],
                          onStepTap: (index) {
                            if (index == 0) wizard.backToBasics();
                          },
                        ),
                        SizedBox(height: context.ui.spacing.lg),
                        if (state.status ==
                                ProductWizardStatus.validationError &&
                            step == 0)
                          InlineBanner(
                            messageKey: ProductWizardKeys.validationRequired,
                            variant: InlineBannerVariant.warning,
                          ),
                        if (state.failure != null)
                          InlineBanner(
                            messageKey:
                                state.failure is ProductSlugConflictFailure
                                ? ProductWizardKeys.slugConflict
                                : state.failure!.messageKey,
                            variant: InlineBannerVariant.error,
                          ),
                        if (quickSetup &&
                            step == 1 &&
                            state.categoryIds.isEmpty)
                          const InlineBanner(
                            messageKey:
                                ProductWizardKeys.quickSetupCategoryRequired,
                          ),
                        AppCard(
                          child: step == 0
                              ? _basics(context, state)
                              : _catalog(context, state),
                        ),
                        SizedBox(height: context.ui.spacing.lg),
                        Wrap(
                          alignment: WrapAlignment.end,
                          spacing: context.ui.spacing.sm,
                          runSpacing: context.ui.spacing.sm,
                          children: [
                            if (step == 1)
                              AppButton(
                                ProductWizardKeys.back,
                                variant: AppButtonVariant.outlined,
                                onPressed: state.isBusy
                                    ? null
                                    : wizard.backToBasics,
                              ),
                            AppButton(
                              step == 0
                                  ? ProductWizardKeys.next
                                  : ProductWizardKeys.create,
                              isLoading: state.isBusy,
                              onPressed:
                                  state.isBusy ||
                                      (quickSetup &&
                                          step == 1 &&
                                          state.categoryIds.isEmpty)
                                  ? null
                                  : () {
                                      if (step == 0) {
                                        wizard.continueToCategories();
                                      } else {
                                        wizard.create();
                                      }
                                    },
                            ),
                          ],
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
