import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stepper/app_stepper.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/wizard_scaffold/wizard_scaffold.dart';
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
    required this.onDiscard,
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
  final VoidCallback onDiscard;
  final void Function(BuildContext context, int productId) onCreated;
  final bool quickSetup;

  Widget _basics(ProductWizardState state) => ProductWizardBasicsStep(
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
        final id = state.productId;
        if (state.status == ProductWizardStatus.success && id != null) {
          onCreated(context, id);
        }
      },
      child: BlocBuilder<ProductWizardCubit, ProductWizardState>(
        builder: (context, state) {
          final failure = state.failure;
          return WizardScaffold(
            titleKey: quickSetup
                ? ProductWizardKeys.quickCreate
                : ProductWizardKeys.pageTitle,
            steps: const [
              AppStep(label: ProductWizardKeys.basicStep),
              AppStep(label: ProductWizardKeys.catalogStep),
            ],
            currentIndex: state.step,
            onStepChanged: (index) {
              if (index == 0) {
                wizard.backToBasics();
              } else {
                wizard.continueToCategories();
              }
            },
            validateStep: (index) async => index == 0
                ? wizard.validateBasics()
                : !quickSetup || wizard.state.categoryIds.isNotEmpty,
            onFinish: wizard.create,
            dirty: _isDirty(state),
            saving: state.isBusy,
            canAdvance:
                !quickSetup || state.step == 0 || state.categoryIds.isNotEmpty,
            onDiscard: onDiscard,
            backLabelKey: ProductWizardKeys.back,
            nextLabelKey: ProductWizardKeys.next,
            finishLabelKey: ProductWizardKeys.create,
            stepBuilder: (context, step) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: context.ui.spacing.md,
              children: [
                if (step == 0)
                  AppText(
                    quickSetup
                        ? ProductWizardKeys.quickSetupDraftStep
                        : ProductWizardKeys.pageDescription,
                    type: AppTextType.bodyMedium,
                  ),
                if (state.status == ProductWizardStatus.validationError &&
                    step == 0)
                  const InlineBanner(
                    messageKey: ProductWizardKeys.validationRequired,
                    variant: InlineBannerVariant.warning,
                  ),
                if (failure != null)
                  InlineBanner(
                    messageKey: failure is ProductSlugConflictFailure
                        ? ProductWizardKeys.slugConflict
                        : failure.messageKey,
                    variant: InlineBannerVariant.error,
                  ),
                if (quickSetup && step == 1 && state.categoryIds.isEmpty)
                  const InlineBanner(
                    messageKey: ProductWizardKeys.quickSetupCategoryRequired,
                  ),
                if (step == 0) _basics(state) else _catalog(context, state),
              ],
            ),
          );
        },
      ),
    ),
  );

  bool _isDirty(ProductWizardState state) =>
      state.status != ProductWizardStatus.success &&
      (state.name.trim().isNotEmpty ||
          state.modelCode.trim().isNotEmpty ||
          state.description.trim().isNotEmpty ||
          state.productTypeId != null ||
          state.brandId != null ||
          state.originCountryId != null ||
          state.categoryIds.isNotEmpty ||
          state.genderIds.isNotEmpty ||
          state.authenticityStatus != 'unknown');
}
