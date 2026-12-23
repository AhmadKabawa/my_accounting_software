import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_empty_state/app_empty_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icons.dart';
import 'package:accounting_software/app/core/localization/keys/template_keys.dart';
import 'package:accounting_software/app/core/routing/unsaved_changes_guard.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_params.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/presentation/cubit/product_wizard_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/presentation/cubit/product_wizard_state.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/presentation/localization/wizard_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/presentation/widgets/product_wizard_form.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/presentation/widgets/product_wizard_unsaved_guard.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/routing/products_routes.dart';

class ProductWizardPage extends StatefulWidget {
  const ProductWizardPage({super.key, this.quickSetup = false});

  final bool quickSetup;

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
  final ProductWizardUnsavedGuard _guard = ProductWizardUnsavedGuard();

  bool get _hasInput =>
      _initialized &&
      (_wizard.state.name.trim().isNotEmpty ||
          _wizard.state.modelCode.trim().isNotEmpty ||
          _wizard.state.description.trim().isNotEmpty ||
          _wizard.state.productTypeId != null ||
          _wizard.state.brandId != null ||
          _wizard.state.originCountryId != null ||
          _wizard.state.categoryIds.isNotEmpty ||
          _wizard.state.genderIds.isNotEmpty ||
          _wizard.state.authenticityStatus != 'unknown');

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

  void _syncUnsavedGuard() => _guard.updateForm(
    dirty: _hasInput && _wizard.state.status != ProductWizardStatus.success,
    confirm: _confirmDiscard,
    discard: _discardInputs,
  );

  LookupPickerCubit _picker(CatalogLookupKind kind) =>
      sl<LookupPickerCubit>(param1: CatalogLookupPickerParams(kind));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _guard.updateScope(UnsavedChangesGuardScope.maybeOf(context));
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
    _guard.dispose();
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
      child: ProductWizardForm(
        wizard: _wizard,
        quickSetup: widget.quickSetup,
        nameController: _name,
        modelCodeController: _modelCode,
        descriptionController: _description,
        types: _types,
        brands: _brands,
        countries: _countries,
        categories: _categories,
        genders: _genders,
        onStateChanged: _syncUnsavedGuard,
        onCreated: (context, productId) {
          context.go(
            widget.quickSetup
                ? ProductsRoutes.productQuickSetupPath(productId)
                : '${ProductsRoutes.productDetailsPath(productId)}?tab=colors',
          );
        },
      ),
    );
  }
}
