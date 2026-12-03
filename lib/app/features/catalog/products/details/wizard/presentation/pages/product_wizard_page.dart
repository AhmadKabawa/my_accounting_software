import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/screen_engine.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_empty_state/app_empty_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stepper/app_stepper.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/routing/unsaved_changes_guard.dart';
import 'package:accounting_software/app/core/localization/keys/template_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/pickers/di/pickers_di.dart';
import 'package:accounting_software/app/features/catalog/products/details/pickers/presentation/pickers.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/presentation/cubit/product_wizard_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/presentation/cubit/product_wizard_state.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/domain/product_slug_conflict_failure.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/presentation/localization/wizard_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/presentation/widgets/product_wizard_basics_step.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/presentation/widgets/product_wizard_catalog_step.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/presentation/widgets/product_wizard_quick_add.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/routing/products_routes.dart';

class ProductWizardPage extends StatefulWidget {
  const ProductWizardPage({super.key});

  @override
  State<ProductWizardPage> createState() => _ProductWizardPageState();
}

class _ProductWizardPageState extends State<ProductWizardPage> {
  late final ProductWizardCubit _wizard;
  late final LookupPickerCubit _types;
  late final LookupPickerCubit _brands;
  late final LookupPickerCubit _countries;
  late final LookupPickerCubit _categories;
  late final LookupPickerCubit _genders;
  bool _initialized = false;
  late final TextEditingController _name = TextEditingController();
  late final TextEditingController _modelCode = TextEditingController();
  late final TextEditingController _description = TextEditingController();
  ProductDetailsScope? _scope;
  bool _allowPop = false;
  UnsavedChangesGuard? _unsavedGuard;
  int _guardBranchIndex = 0;
  final Object _guardKey = Object();

  bool get _hasInput => _initialized && (
    _wizard.state.name.trim().isNotEmpty ||
    _wizard.state.modelCode.trim().isNotEmpty ||
    _wizard.state.description.trim().isNotEmpty ||
    _wizard.state.productTypeId != null ||
    _wizard.state.brandId != null ||
    _wizard.state.originCountryId != null ||
    _wizard.state.categoryIds.isNotEmpty ||
    _wizard.state.genderIds.isNotEmpty ||
    _wizard.state.authenticityStatus != 'unknown'
  );

  Future<bool> _confirmDiscard() async {
    if (!_hasInput) return true;
    return showConfirmDialog(
      context,
      titleKey: TemplateKeys.ignoreChangesQuestion,
      messageKey: TemplateKeys.unsavedChanges,
      severity: ConfirmDialogSeverity.warning,
      confirmLabelKey: TemplateKeys.discardChanges,
      cancelLabelKey: TemplateKeys.continueEditing,
    );
  }

  Future<void> _confirmLeave() async {
    if (!_hasInput || _allowPop) return;
    if (await _confirmDiscard() && mounted) {
      setState(() => _allowPop = true);
      context.pop();
    }
  }

  void _discardInputs() {
    if (!_initialized) return;
    _name.clear();
    _modelCode.clear();
    _description.clear();
    _wizard
      ..updateName('')
      ..updateModelCode('')
      ..updateDescription('')
      ..selectProductType(null, null)
      ..selectBrand(null, null)
      ..selectOriginCountry(null, null)
      ..setCategories({}, {}, null)
      ..setGenders({})
      ..updateAuthenticityStatus('unknown');
  }

  void _syncUnsavedGuard() {
    final guard = _unsavedGuard;
    if (guard == null) return;
    guard.updateForm(
      key: _guardKey,
      branchIndex: _guardBranchIndex,
      dirty: _hasInput && _wizard.state.status != ProductWizardStatus.success,
      confirm: _confirmDiscard,
      discard: _discardInputs,
    );
  }

  LookupPickerCubit _picker(CatalogLookupKind kind) => sl<LookupPickerCubit>(
    param1: CatalogLookupPickerParams(kind),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final guardScope = UnsavedChangesGuardScope.maybeOf(context);
    if (!identical(_unsavedGuard, guardScope?.guard)) {
      _unsavedGuard?.unregister(_guardKey);
      _unsavedGuard = guardScope?.guard;
    }
    _guardBranchIndex = guardScope?.activeBranchIndex ?? 0;
    _scope ??= ProductDetailsScope.fromAccess(
      productId: null,
      accessCubit: sl<AccessCubit>(),
      registry: ProductDraftRegistry(),
    );
    if (_scope!.canManage && !_initialized) {
      _wizard = sl<ProductWizardCubit>();
      _types = _picker(CatalogLookupKind.productTypes);
      _brands = _picker(CatalogLookupKind.brands);
      _countries = _picker(CatalogLookupKind.countries);
      _categories = _picker(CatalogLookupKind.categories);
      _genders = _picker(CatalogLookupKind.genders);
      _initialized = true;
      _types.load();
      _brands.load();
      _countries.load();
      _categories.load();
      _genders.load();
    }
    _syncUnsavedGuard();
  }

  @override
  void dispose() {
    _unsavedGuard?.unregister(_guardKey);
    if (_initialized) {
      _wizard.close();
      _types.close();
      _brands.close();
      _countries.close();
      _categories.close();
      _genders.close();
    }
    _name.dispose();
    _modelCode.dispose();
    _description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scope = _scope;
    if (scope == null || !scope.canManage) {
      return Scaffold(
        body: AppEmptyState(
          icon: AppIcons.lock,
          titleKey: ProductWizardKeys.permissionTitle,
          descriptionKey: ProductWizardKeys.permissionDescription,
        ),
      );
    }

    return PopScope(
      canPop: _allowPop || !_hasInput,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _confirmLeave();
      },
      child: BlocProvider.value(
      value: _wizard,
      child: BlocListener<ProductWizardCubit, ProductWizardState>(
        listener: (context, state) {
          _syncUnsavedGuard();
          final productId = state.productId;
          if (state.status == ProductWizardStatus.success && productId != null) {
            context.go(
              '${ProductsRoutes.productDetailsPath(productId)}?tab=colors',
            );
          }
        },
        child: Scaffold(
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: ScreenEngine.maxContentWidth(context),
                ),
                child: SingleChildScrollView(
                  padding: EdgeInsets.all(context.ui.spacing.lg),
                  child: BlocBuilder<ProductWizardCubit, ProductWizardState>(
                    builder: (context, state) {
                      final step = state.step;
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          AppText(ProductWizardKeys.pageTitle, type: AppTextType.titleLarge),
                          SizedBox(height: context.ui.spacing.xs),
                          AppText(ProductWizardKeys.pageDescription, type: AppTextType.bodyMedium),
                          SizedBox(height: context.ui.spacing.lg),
                          AppStepper(
                            currentIndex: step,
                            steps: const [
                              AppStep(label: ProductWizardKeys.basicStep),
                              AppStep(label: ProductWizardKeys.catalogStep),
                            ],
                            onStepTap: (index) {
                              if (index == 0) _wizard.backToBasics();
                            },
                          ),
                          SizedBox(height: context.ui.spacing.lg),
                          if (state.status == ProductWizardStatus.validationError && step == 0)
                            InlineBanner(
                              messageKey: ProductWizardKeys.validationRequired,
                              variant: InlineBannerVariant.warning,
                            ),
                          if (state.failure != null)
                            InlineBanner(
                              messageKey: state.failure is ProductSlugConflictFailure
                                  ? ProductWizardKeys.slugConflict
                                  : state.failure!.messageKey,
                              variant: InlineBannerVariant.error,
                            ),
                          AppCard(
                            child: step == 0
                                ? _buildBasics(state)
                                : _buildCatalog(state),
                          ),
                          SizedBox(height: context.ui.spacing.lg),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              if (step == 1) ...[
                                AppButton(
                                  ProductWizardKeys.back,
                                  variant: AppButtonVariant.outlined,
                                  onPressed: state.isBusy ? null : _wizard.backToBasics,
                                ),
                                SizedBox(width: context.ui.spacing.sm),
                              ],
                              AppButton(
                                step == 0 ? ProductWizardKeys.next : ProductWizardKeys.create,
                                isLoading: state.isBusy,
                                onPressed: state.isBusy
                                    ? null
                                    : () {
                                        if (step == 0) {
                                          _wizard.continueToCategories();
                                        } else {
                                          _wizard.create();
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
      ),
    );
  }

  Widget _buildBasics(ProductWizardState state) =>
      ProductWizardBasicsStep(
        state: state,
        wizard: _wizard,
        nameController: _name,
        modelCodeController: _modelCode,
        descriptionController: _description,
        types: _types,
        brands: _brands,
        countries: _countries,
        addAction: (kind, cubit, onSelected) => ProductWizardQuickAdd.action(
          canManage: _scope?.canManage ?? false,
          isBusy: state.isBusy,
          kind: kind,
          cubit: cubit,
          onSelected: onSelected,
        ),
      );

  Widget _buildCatalog(ProductWizardState state) =>
      ProductWizardCatalogStep(
        state: state,
        wizard: _wizard,
        categories: _categories,
        genders: _genders,
        addAction: (kind, cubit, onSelected) => ProductWizardQuickAdd.action(
          canManage: _scope?.canManage ?? false,
          isBusy: state.isBusy,
          kind: kind,
          cubit: cubit,
          onSelected: onSelected,
        ),
      );
}
