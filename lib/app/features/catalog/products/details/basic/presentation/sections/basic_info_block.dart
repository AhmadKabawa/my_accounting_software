import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/keys/template_keys.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_skeleton/app_skeleton.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/cubit/basic_lookup_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/cubit/product_header_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/cubit/product_header_state.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/localization/basic_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/sections/basic_sections.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/sections/basic_lookup_field.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/sections/basic_brand_field.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';

class BasicInfoBlock extends StatefulWidget {
  const BasicInfoBlock({super.key, required this.scope});
  final ProductDetailsScope scope;

  @override
  State<BasicInfoBlock> createState() => _BasicInfoBlockState();
}

class _BasicInfoBlockState extends State<BasicInfoBlock> {
  late final BasicSections _sections = BasicSections.ensure(widget.scope);
  late final BasicLookupCubit _types = _picker(CatalogLookupKind.productTypes);
  late final BasicLookupCubit _brands = _picker(CatalogLookupKind.brands);
  late final BasicLookupCubit _countries = _picker(CatalogLookupKind.countries);
  final _name = TextEditingController();
  final _modelCode = TextEditingController();
  final _description = TextEditingController();
  StreamSubscription<ProductHeaderState>? _subscription;

  BasicLookupCubit _picker(CatalogLookupKind kind) =>
      sl<BasicLookupCubit>(param1: BasicLookupParams(kind));

  @override
  void initState() {
    super.initState();
    _subscription = _sections.header.stream.listen(_syncControllers);
    _syncControllers(_sections.header.state);
    _types.load();
    _brands.load();
    _countries.load();
  }

  void _syncControllers(ProductHeaderState state) {
    _setController(_name, state.name);
    _setController(_modelCode, state.modelCode);
    _setController(_description, state.description);
  }

  void _setController(TextEditingController controller, String value) {
    if (controller.text == value) return;
    controller.value = TextEditingValue(
      text: value,
      selection: TextSelection.collapsed(offset: value.length),
    );
  }

  CatalogLookup? _selected(List<CatalogLookup> items, int? id, String? name) {
    if (id == null) return null;
    for (final item in items) {
      if (item.id == id) return item;
    }
    return name == null ? null : CatalogLookup(id: id, name: name);
  }

  Future<void> _changeType(CatalogLookup? value) async {
    if (value == null || widget.scope.readOnly) return;
    final state = _sections.header.state;
    if (state.typeLocked || value.id == state.productTypeId) return;
    final confirmed = await showConfirmDialog(
      context,
      titleKey: ProductBasicKeys.confirmTypeChangeTitle,
      messageKey: ProductBasicKeys.confirmTypeChangeMessage,
      severity: ConfirmDialogSeverity.warning,
      confirmLabelKey: ProductBasicKeys.confirmTypeChangeAction,
      cancelLabelKey: ProductBasicKeys.keepCurrentType,
    );
    if (confirmed && mounted) {
      _sections.header.updateProductType(value.id, value.name);
    }
  }

  Widget _pair(Widget first, Widget second) => LayoutBuilder(
    builder: (context, _) => context.ui.screen.isMobile
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              first,
              SizedBox(height: context.ui.spacing.md),
              second,
            ],
          )
        : Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: first),
              SizedBox(width: context.ui.spacing.md),
              Expanded(child: second),
            ],
          ),
  );

  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<ProductHeaderSection, ProductHeaderState>(
    bloc: _sections.header,
    builder: (context, state) {
      if (state.loading) return const AppSkeleton.tableRow(columns: 2);
      if (state.failure != null) {
        return Column(
          children: [
            InlineBanner(
              messageKey: state.failure!.messageKey,
              variant: InlineBannerVariant.error,
            ),
            AppButton(
              TemplateKeys.retry,
              variant: AppButtonVariant.text,
              onPressed: _sections.header.reload,
            ),
          ],
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppTextField(
            controller: _name,
            enabled: !widget.scope.readOnly,
            labelKey: ProductBasicKeys.nameLabel,
            inputFormatters: [LengthLimitingTextInputFormatter(250)],
            onChanged: _sections.header.updateName,
          ),
          SizedBox(height: context.ui.spacing.md),
          _pair(
            BlocBuilder<BasicLookupCubit, BasicLookupState>(
              bloc: _types,
              builder: (context, typeLookupState) => AppEntityPicker<int>(
              options: [
                for (final item in typeLookupState.items)
                  AppEntityOption<int>(
                    value: item.id,
                    label: item.name,
                    code: item.code,
                  ),
                if (state.productTypeId > 0 &&
                    !typeLookupState.items.any(
                      (item) => item.id == state.productTypeId,
                    ))
                  AppEntityOption<int>(
                    value: state.productTypeId,
                    label: state.productTypeName ?? '',
                  ),
              ],
              selectionMode: AppEntitySelectionMode.single,
              selected: state.productTypeId > 0
                  ? [state.productTypeId]
                  : null,
              label: ProductBasicKeys.productTypeLabel.tr(context: context),
              enabled: !state.typeLocked,
              readOnly: widget.scope.readOnly,
              clearable: false,
              isLoading: typeLookupState.status == BasicLookupStatus.loading,
              loadError: typeLookupState.failure?.messageKey.tr(
                context: context,
              ),
              onRetry: widget.scope.readOnly ? null : _types.load,
              onSearchChanged: widget.scope.readOnly ? null : _types.search,
              filters: [
                AppEntityFilter<int>(
                  id: 'product_type_code',
                  label: ProductBasicKeys.productTypeCodeFilter.tr(
                    context: context,
                  ),
                  values: [
                    AppEntityFilterValue<int>(
                      id: 'with_code',
                      label: ProductBasicKeys.lookupHasCode.tr(
                        context: context,
                      ),
                      matches: (option) =>
                          option.code?.trim().isNotEmpty ?? false,
                    ),
                    AppEntityFilterValue<int>(
                      id: 'without_code',
                      label: ProductBasicKeys.lookupWithoutCode.tr(
                        context: context,
                      ),
                      matches: (option) => option.code?.trim().isNotEmpty != true,
                    ),
                  ],
                ),
              ],
              sorts: [
                AppEntitySort<int>(
                  id: 'product_type_name',
                  label: ProductBasicKeys.productTypeSortName.tr(
                    context: context,
                  ),
                  compare: (a, b) =>
                      a.label.toLowerCase().compareTo(b.label.toLowerCase()),
                ),
                AppEntitySort<int>(
                  id: 'product_type_code',
                  label: ProductBasicKeys.productTypeSortCode.tr(
                    context: context,
                  ),
                  compare: (a, b) =>
                      (a.code ?? '').toLowerCase().compareTo(
                        (b.code ?? '').toLowerCase(),
                      ),
                ),
              ],
              onChanged: (values) {
                if (values.isEmpty) return;
                _changeType(
                  _selected(
                    typeLookupState.items,
                    values.first,
                    state.productTypeName,
                  ),
                );
              },
              ),
            ),
            BasicBrandField(
              cubit: _brands,
              selectedId: state.brandId,
              selectedName: state.brandName,
              readOnly: widget.scope.readOnly,
              canQuickAdd: widget.scope.canManage,
              onChanged: (value) =>
                  _sections.header.updateBrand(value?.id, value?.name, null),
            ),
          ),
          if (state.typeLocked) ...[
            SizedBox(height: context.ui.spacing.xs),
            AppText(
              ProductBasicKeys.typeLockedReason,
              type: AppTextType.bodySmall,
            ),
          ],
          SizedBox(height: context.ui.spacing.md),
          _pair(
            BasicLookupField(
              labelKey: ProductBasicKeys.originCountryLabel,
              cubit: _countries,
              value: _selected(
                _countries.state.items,
                state.originCountryId,
                state.originCountryName,
              ),
              enabled: true,
              readOnly: widget.scope.readOnly,
              onChanged: (value) =>
                  _sections.header.updateOriginCountry(value?.id, value?.name),
            ),
            AppTextField(
              controller: _modelCode,
              enabled: !widget.scope.readOnly,
              labelKey: ProductBasicKeys.modelCodeLabel,
              inputFormatters: [LengthLimitingTextInputFormatter(100)],
              textDirection: TextDirection.ltr,
              onChanged: _sections.header.updateModelCode,
            ),
          ),
          SizedBox(height: context.ui.spacing.md),
          AppTextField(
            controller: _description,
            enabled: !widget.scope.readOnly,
            labelKey: ProductBasicKeys.descriptionLabel,
            maxLines: 3,
            onChanged: _sections.header.updateDescription,
          ),
        ],
      );
    },
  );

  @override
  void dispose() {
    _subscription?.cancel();
    _types.close();
    _brands.close();
    _countries.close();
    _name.dispose();
    _modelCode.dispose();
    _description.dispose();
    super.dispose();
  }
}
