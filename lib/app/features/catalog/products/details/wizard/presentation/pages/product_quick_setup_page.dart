import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_field_constraint.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_field_row.dart';
import 'package:accounting_software/app/core/routing/unsaved_changes_guard.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/routing/products_routes.dart';
import '../../domain/product_quick_setup.dart';
import '../cubit/product_quick_setup_cubit.dart';
import '../localization/wizard_keys.dart';
import '../product_quick_setup_access.dart';

class ProductQuickSetupPage extends StatelessWidget {
  const ProductQuickSetupPage({super.key, required this.productId});
  final int productId;

  @override
  Widget build(BuildContext context) => BlocBuilder<AccessCubit, AccessState>(
    builder: (context, access) {
      if (!canUseProductQuickSetup(context.read<AccessCubit>())) {
        return const FormPageTemplate(
          titleKey: ProductWizardKeys.quickSetupTitle,
          child: InlineBanner(
            messageKey: ProductWizardKeys.quickSetupUnavailable,
          ),
        );
      }
      final branchId = access.selectedBranchId!;
      return BlocProvider(
        key: ValueKey((productId, branchId, access.snapshot)),
        create: (_) => ProductQuickSetupCubit(
          sl<ProductQuickSetupRepository>(),
          productId: productId,
          branchId: branchId,
        )..load(),
        child: _QuickSetupForm(productId: productId),
      );
    },
  );
}

class _QuickSetupForm extends StatefulWidget {
  const _QuickSetupForm({required this.productId});
  final int productId;

  @override
  State<_QuickSetupForm> createState() => _QuickSetupFormState();
}

class _QuickSetupFormState extends State<_QuickSetupForm> {
  final _price = TextEditingController();
  final _cost = TextEditingController();

  @override
  void dispose() {
    _price.dispose();
    _cost.dispose();
    super.dispose();
  }

  String get _details => ProductsRoutes.productDetailsPath(widget.productId);

  void _openColors() => context.go('$_details?tab=colors');

  Future<void> _back() async {
    if (context.canPop()) {
      await Navigator.of(context).maybePop();
    } else {
      final scope = UnsavedChangesGuardScope.maybeOf(context);
      if (scope != null &&
          !await scope.guard.confirmBranch(scope.activeBranchIndex)) {
        return;
      }
      if (!mounted) return;
      if (scope != null) scope.guard.discardBranch(scope.activeBranchIndex);
      context.go(_details);
    }
  }

  @override
  Widget build(BuildContext context) =>
      BlocListener<ProductQuickSetupCubit, ProductQuickSetupState>(
        listener: (_, state) {
          if (_price.text != state.price) _price.text = state.price;
          if (_cost.text != state.cost) _cost.text = state.cost;
        },
        child: BlocBuilder<ProductQuickSetupCubit, ProductQuickSetupState>(
          builder: (context, state) {
            final cubit = context.read<ProductQuickSetupCubit>();
            final editable = state.status == ProductQuickSetupStatus.ready;
            return FormPageTemplate(
              titleKey: ProductWizardKeys.quickSetupTitle,
              state: state.failure != null
                  ? AppPageState.error
                  : state.status == ProductQuickSetupStatus.loading
                  ? AppPageState.loading
                  : AppPageState.content,
              errorKey: state.setup == null && state.failure is NotFoundFailure
                  ? ProductWizardKeys.quickSetupUnavailable
                  : state.failure?.messageKey,
              saving: state.status == ProductQuickSetupStatus.saving,
              dirty: state.hasInput && state.setup?.complete != true,
              onCancel: _back,
              onSave: state.setup?.canFinish == true
                  ? () => cubit.finish(
                      ProductWizardKeys.quickSetupReason.tr(context: context),
                    )
                  : null,
              saveEnabled: state.canFinish,
              child: _body(context, state, cubit, editable),
            );
          },
        ),
      );

  Widget _body(
    BuildContext context,
    ProductQuickSetupState state,
    ProductQuickSetupCubit cubit,
    bool editable,
  ) {
    final setup = state.setup;
    if (setup == null) {
      return Wrap(
        spacing: context.ui.spacing.sm,
        runSpacing: context.ui.spacing.sm,
        children: [
          AppButton(ProductWizardKeys.quickSetupColors, onPressed: _openColors),
          AppButton(
            CommonKeys.retry,
            variant: AppButtonVariant.outlined,
            onPressed: cubit.load,
          ),
        ],
      );
    }
    if (setup.complete) {
      return const InlineBanner(
        messageKey: ProductWizardKeys.quickSetupComplete,
      );
    }
    if (setup.draft && setup.variantIds.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: context.ui.spacing.md,
        children: [
          const InlineBanner(
            messageKey: ProductWizardKeys.quickSetupVariantStep,
          ),
          AppButton(ProductWizardKeys.quickSetupColors, onPressed: _openColors),
          AppButton(
            ProductWizardKeys.quickSetupVariants,
            variant: AppButtonVariant.outlined,
            onPressed: () => context.go('$_details?tab=variants'),
          ),
        ],
      );
    }
    if (!setup.canFinish) {
      return const InlineBanner(
        messageKey: ProductWizardKeys.quickSetupUnavailable,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: context.ui.spacing.md,
      children: [
        AppText.raw(setup.name, type: AppTextType.titleMedium),
        AppText.raw(
          ProductWizardKeys.quickSetupScope.tr(
            context: context,
            namedArgs: {'count': '${setup.variantIds.length}'},
          ),
        ),
        if (state.status == ProductQuickSetupStatus.review) ...[
          const InlineBanner(
            messageKey: ProductWizardKeys.quickSetupNeedsReview,
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: AppButton(
              ProductWizardKeys.quickSetupCheckStatus,
              onPressed: cubit.load,
            ),
          ),
        ],
        CoreEntityPickerField<int>.fromSource(
          label: ProductWizardKeys.quickSetupPriceList.tr(context: context),
          selected: [?state.priceListId],
          source: EntityPickerSource(
            canRead: editable,
            options: [
              for (final list in setup.priceLists)
                AppEntityOption(
                  value: list.id,
                  label: list.name,
                  code: list.currency.code,
                ),
            ],
          ),
          onChanged: (ids) => cubit.chooseList(ids.firstOrNull),
        ),
        FormFieldRow(
          children: [
            _amountField(
              context,
              controller: _price,
              label: ProductWizardKeys.quickSetupPrice,
              currencyLabel: ProductWizardKeys.quickSetupPriceCurrency,
              currency: state.priceList?.currency,
              error: state.price.isNotEmpty && state.priceAmount == null
                  ? ProductWizardKeys.quickSetupInvalidPrice
                  : null,
              enabled: editable && state.priceList != null,
              onChanged: cubit.setPrice,
            ),
            _amountField(
              context,
              controller: _cost,
              label: ProductWizardKeys.quickSetupCost,
              currencyLabel: ProductWizardKeys.quickSetupCurrency,
              currency: setup.baseCurrency,
              error: state.cost.isNotEmpty && state.costAmount == null
                  ? ProductWizardKeys.quickSetupInvalidCost
                  : null,
              enabled: editable,
              onChanged: cubit.setCost,
            ),
          ],
        ),
      ],
    );
  }

  Widget _amountField(
    BuildContext context, {
    required TextEditingController controller,
    required AppKey label,
    required AppKey currencyLabel,
    required ProductQuickCurrency? currency,
    required AppKey? error,
    required bool enabled,
    required ValueChanged<String> onChanged,
  }) => FormFieldConstraint(
    fieldWidth: AppFieldWidth.medium,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: context.ui.spacing.xs,
      children: [
        AppTextField(
          controller: controller,
          labelKey: label,
          enabled: enabled,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          onChanged: onChanged,
        ),
        if (currency != null)
          AppText.raw(
            currencyLabel.tr(
              context: context,
              namedArgs: {'code': currency.code},
            ),
            type: AppTextType.bodySmall,
          ),
        if (error != null)
          InlineBanner(messageKey: error, variant: InlineBannerVariant.error),
      ],
    ),
  );
}
