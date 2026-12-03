import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/foundation/quick_create/quick_create_launcher.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/screen_engine.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_empty_state/app_empty_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stepper/app_stepper.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_skeleton/app_skeleton.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/routing/unsaved_changes_guard.dart';
import 'package:accounting_software/app/core/localization/keys/template_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/pickers/di/pickers_di.dart';
import 'package:accounting_software/app/features/catalog/products/details/pickers/presentation/pickers.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/presentation/cubit/product_wizard_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/presentation/cubit/product_wizard_state.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/domain/product_slug_conflict_failure.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/presentation/localization/wizard_keys.dart';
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

  QuickAddCoordinator? _quickAdd(
    BuildContext context,
    LookupPickerCubit cubit,
  ) {
    if (!(_scope?.canManage ?? false) ||
        !sl.isRegistered<QuickCreateLauncher>()) return null;
    return QuickAddCoordinator(
      canManage: true,
      launcher: sl<QuickCreateLauncher>(),
      openOwnerRoute: (_) async {},
      refreshAfterReturn: cubit.refresh,
    );
  }

  WidgetBuilder? _addAction(
    CatalogLookupKind kind,
    LookupPickerCubit cubit,
    ValueChanged<CatalogLookup?> onSelected,
  ) {
    final coordinator = _quickAdd(context, cubit);
    if (coordinator == null) return null;
    return (context) => Padding(
      padding: EdgeInsets.only(top: context.ui.spacing.xs),
      child: AppButton(
        ProductWizardKeys.addNew,
        size: AppButtonSize.small,
        variant: AppButtonVariant.outlined,
        icon: AppIcons.add,
        onPressed: _wizard.state.isBusy ? null : () async {
          final id = await coordinator.add(kind);
          if (!context.mounted || id == null) return;
          final found = cubit.state.items.where((item) => item.id == id);
          if (found.isNotEmpty) onSelected(found.first);
        },
      ),
    );
  }

  CatalogLookup? _selected(
    List<CatalogLookup> items,
    int? id,
    String? name,
  ) {
    if (id == null) return null;
    for (final item in items) {
      if (item.id == id) return item;
    }
    return name == null ? null : CatalogLookup(id: id, name: name);
  }

  Widget _singlePicker({
    required AppKey labelKey,
    required LookupPickerCubit cubit,
    required int? selectedId,
    required String? selectedName,
    required ValueChanged<CatalogLookup?> onChanged,
    WidgetBuilder? onAddNew,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AppText(labelKey, type: AppTextType.labelMedium),
      SizedBox(height: context.ui.spacing.xs),
      BlocBuilder<LookupPickerCubit, LookupPickerState>(
        bloc: cubit,
        builder: (context, state) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (state.status == LookupPickerStatus.error)
              InlineBanner(
                messageKey: state.failure?.messageKey ?? PickersKeys.loadFailed,
                variant: InlineBannerVariant.error,
              ),
            LookupSinglePicker(
              options: state.items,
              value: _selected(state.items, selectedId, selectedName),
              loading: state.status == LookupPickerStatus.loading ||
                  state.status == LookupPickerStatus.loadingMore,
              enabled: !_wizard.state.isBusy,
              errorKey: state.status == LookupPickerStatus.error
                  ? PickersKeys.loadFailed
                  : null,
              onChanged: onChanged,
              onQueryChanged: cubit.searchImmediately,
              onAddNew: onAddNew,
            ),
            if (state.status == LookupPickerStatus.error)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: AppButton(
                  PickersKeys.retry,
                  size: AppButtonSize.small,
                  variant: AppButtonVariant.text,
                  onPressed: cubit.load,
                ),
              ),
          ],
        ),
      ),
    ],
  );

  Widget _fieldPair(Widget first, Widget second) => LayoutBuilder(
    builder: (context, constraints) {
      if (constraints.maxWidth < 640) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            first,
            SizedBox(height: context.ui.spacing.md),
            second,
          ],
        );
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: first),
          SizedBox(width: context.ui.spacing.md),
          Expanded(child: second),
        ],
      );
    },
  );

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

  Widget _buildBasics(ProductWizardState state) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AppText(ProductWizardKeys.basicStep, type: AppTextType.titleMedium),
      SizedBox(height: context.ui.spacing.md),
      AppTextField(
        enabled: !state.isBusy,
        controller: _name,
        labelKey: ProductWizardKeys.name,
        inputFormatters: [LengthLimitingTextInputFormatter(250)],
        onChanged: _wizard.updateName,
      ),
      SizedBox(height: context.ui.spacing.md),
      _fieldPair(
        _singlePicker(
          labelKey: ProductWizardKeys.productType,
          cubit: _types,
          selectedId: state.productTypeId,
          selectedName: state.productTypeName,
          onChanged: (value) => _wizard.selectProductType(value?.id, value?.name),
          onAddNew: _addAction(
            CatalogLookupKind.productTypes,
            _types,
            (value) => _wizard.selectProductType(value?.id, value?.name),
          ),
        ),
        _singlePicker(
          labelKey: ProductWizardKeys.brand,
          cubit: _brands,
          selectedId: state.brandId,
          selectedName: state.brandName,
          onChanged: (value) => _wizard.selectBrand(value?.id, value?.name),
          onAddNew: _addAction(
            CatalogLookupKind.brands,
            _brands,
            (value) => _wizard.selectBrand(value?.id, value?.name),
          ),
        ),
      ),
      SizedBox(height: context.ui.spacing.md),
      _fieldPair(
        _singlePicker(
          labelKey: ProductWizardKeys.originCountry,
          cubit: _countries,
          selectedId: state.originCountryId,
          selectedName: state.originCountryName,
          onChanged: (value) => _wizard.selectOriginCountry(value?.id, value?.name),
          onAddNew: _addAction(
            CatalogLookupKind.countries,
            _countries,
            (value) => _wizard.selectOriginCountry(value?.id, value?.name),
          ),
        ),
        AppTextField(
          enabled: !state.isBusy,
          controller: _modelCode,
          labelKey: ProductWizardKeys.modelCode,
          textDirection: TextDirection.ltr,
          inputFormatters: [LengthLimitingTextInputFormatter(100)],
          onChanged: _wizard.updateModelCode,
        ),
      ),
      SizedBox(height: context.ui.spacing.md),
      AppText(ProductWizardKeys.authenticity, type: AppTextType.labelMedium),
      SizedBox(height: context.ui.spacing.xs),
      AppChipSelect<String>(
        multiple: false,
        enabled: !state.isBusy,
        selected: {state.authenticityStatus},
        options: [
          AppChipOption(value: 'original', label: ProductWizardKeys.original.tr(context: context)),
          AppChipOption(value: 'non_original', label: ProductWizardKeys.nonOriginal.tr(context: context)),
          AppChipOption(value: 'unknown', label: ProductWizardKeys.unknown.tr(context: context)),
        ],
        onChanged: (values) {
          if (values.isNotEmpty) _wizard.updateAuthenticityStatus(values.first);
        },
      ),
      SizedBox(height: context.ui.spacing.md),
      AppTextField(
        enabled: !state.isBusy,
        controller: _description,
        labelKey: ProductWizardKeys.description,
        maxLines: 3,
        onChanged: _wizard.updateDescription,
      ),
    ],
  );

  Map<int, String> _categoryPaths(
    List<CatalogLookup> options,
    List<CatalogLookup> selected,
  ) {
    final byId = <int, CatalogLookup>{
      for (final item in options) item.id: item,
      for (final item in selected) item.id: item,
    };
    return {
      for (final item in byId.values)
        item.id: byId[item.parentId]?.name == null
            ? item.name
            : '${byId[item.parentId]!.name} › ${item.name}',
    };
  }

  Widget _buildCatalog(ProductWizardState state) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AppText(ProductWizardKeys.catalogStep, type: AppTextType.titleMedium),
      SizedBox(height: context.ui.spacing.md),
      AppText(ProductWizardKeys.categories, type: AppTextType.titleSmall),
      SizedBox(height: context.ui.spacing.xs),
      BlocBuilder<LookupPickerCubit, LookupPickerState>(
        bloc: _categories,
        builder: (context, lookupState) {
          if (lookupState.status == LookupPickerStatus.loading &&
              lookupState.items.isEmpty) {
            return const AppSkeleton.tableRow(columns: 3);
          }
          final selectedItems = state.categoryNames.entries
              .map((entry) => CatalogLookup(id: entry.key, name: entry.value))
              .toList(growable: false);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (lookupState.status == LookupPickerStatus.error)
                InlineBanner(
                  messageKey: lookupState.failure?.messageKey ?? PickersKeys.loadFailed,
                  variant: InlineBannerVariant.error,
                ),
              if (lookupState.status == LookupPickerStatus.error)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: AppButton(
                    PickersKeys.retry,
                    size: AppButtonSize.small,
                    variant: AppButtonVariant.text,
                    onPressed: _categories.load,
                  ),
                ),
              CategorySelectionPicker(
            options: lookupState.items,
            selectedIds: state.categoryIds,
            selectedItems: selectedItems,
            categoryPaths: _categoryPaths(
              lookupState.items,
              selectedItems,
            ),
            primaryId: state.primaryCategoryId,
            onPrimaryChanged: _wizard.setPrimaryCategory,
            onChanged: (ids) {
              final names = <int, String>{
                ...state.categoryNames,
                for (final item in lookupState.items)
                  if (ids.contains(item.id)) item.id: item.name,
              }..removeWhere((id, _) => !ids.contains(id));
              _wizard.setCategories(ids, names, state.primaryCategoryId);
            },
            onQueryChanged: _categories.searchImmediately,
            enabled: !state.isBusy,
            addAction: _addAction(
              CatalogLookupKind.categories,
              _categories,
              (value) {
                if (value == null) return;
                final ids = {...state.categoryIds, value.id};
                final names = {...state.categoryNames, value.id: value.name};
                _wizard.setCategories(ids, names, state.primaryCategoryId);
              },
            )?.call(context),
              ),
            ],
          );
        },
      ),
      SizedBox(height: context.ui.spacing.lg),
      AppText(ProductWizardKeys.genders, type: AppTextType.titleSmall),
      SizedBox(height: context.ui.spacing.xs),
      BlocBuilder<LookupPickerCubit, LookupPickerState>(
        bloc: _genders,
        builder: (context, lookupState) {
          if (lookupState.status == LookupPickerStatus.loading &&
              lookupState.items.isEmpty) {
            return const AppSkeleton.tableRow(columns: 3);
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (lookupState.status == LookupPickerStatus.error)
                InlineBanner(
                  messageKey: lookupState.failure?.messageKey ?? PickersKeys.loadFailed,
                  variant: InlineBannerVariant.error,
                ),
              if (lookupState.status == LookupPickerStatus.error)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: AppButton(
                    PickersKeys.retry,
                    size: AppButtonSize.small,
                    variant: AppButtonVariant.text,
                    onPressed: _genders.load,
                  ),
                ),
              LookupMultiPicker(
                options: lookupState.items,
                selectedIds: state.genderIds,
                onChanged: _wizard.setGenders,
                enabled: !state.isBusy,
                addAction: _addAction(
                  CatalogLookupKind.genders,
                  _genders,
                  (value) {
                    if (value != null) {
                      _wizard.setGenders({...state.genderIds, value.id});
                    }
                  },
                )?.call(context),
              ),
            ],
          );
        },
      ),
      SizedBox(height: context.ui.spacing.md),
      AppText(ProductWizardKeys.sizingHint, type: AppTextType.bodySmall),
    ],
  );
}
