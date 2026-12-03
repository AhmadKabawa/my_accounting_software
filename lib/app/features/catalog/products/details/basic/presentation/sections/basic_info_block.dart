import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/keys/template_keys.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_skeleton/app_skeleton.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/cubit/product_header_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/cubit/product_header_state.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/localization/basic_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/sections/basic_sections.dart';
import 'package:accounting_software/app/features/catalog/products/details/pickers/di/pickers_di.dart';
import 'package:accounting_software/app/features/catalog/products/details/pickers/presentation/pickers.dart';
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
  late final LookupPickerCubit _types = _picker(CatalogLookupKind.productTypes);
  late final LookupPickerCubit _brands = _picker(CatalogLookupKind.brands);
  late final LookupPickerCubit _countries = _picker(CatalogLookupKind.countries);
  final _name = TextEditingController();
  final _modelCode = TextEditingController();
  final _description = TextEditingController();
  StreamSubscription<ProductHeaderState>? _subscription;

  LookupPickerCubit _picker(CatalogLookupKind kind) =>
      sl<LookupPickerCubit>(param1: CatalogLookupPickerParams(kind));

  @override
  void initState() {
    super.initState();
    _sections;
    _types.load();
    _brands.load();
    _countries.load();
    _subscription = _sections.header.stream.listen(_syncControllers);
    _syncControllers(_sections.header.state);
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

  Future<void> _changeType(CatalogLookup? value) async {
    if (value == null || widget.scope.readOnly) return;
    final state = _sections.header.state;
    if (state.typeLocked || value.id == state.productTypeId) return;
    final confirmed = await showConfirmDialog(
      context,
      titleKey: ProductBasicKeys.confirmTypeChangeTitle,
      messageKey: ProductBasicKeys.confirmTypeChangeMessage,
      severity: ConfirmDialogSeverity.warning,
      confirmLabelKey: TemplateKeys.confirm,
      cancelLabelKey: TemplateKeys.cancel,
    );
    if (confirmed && mounted) {
      _sections.header.updateProductType(value.id, value.name);
    }
  }

  Widget _singlePicker({
    required AppKey label,
    required LookupPickerCubit cubit,
    required int? id,
    required String? name,
    required ValueChanged<CatalogLookup?> onChanged,
    bool enabled = true,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AppText(label, type: AppTextType.labelMedium),
      SizedBox(height: context.ui.spacing.xs),
      BlocBuilder<LookupPickerCubit, LookupPickerState>(
        bloc: cubit,
        builder: (context, pickerState) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (pickerState.status == LookupPickerStatus.error)
              InlineBanner(
                messageKey: pickerState.failure?.messageKey ?? PickersKeys.loadFailed,
                variant: InlineBannerVariant.error,
              ),
            LookupSinglePicker(
              options: pickerState.items,
              value: _selected(pickerState.items, id, name),
              loading: pickerState.status == LookupPickerStatus.loading ||
                  pickerState.status == LookupPickerStatus.loadingMore,
              enabled: enabled && !widget.scope.readOnly,
              errorKey: pickerState.status == LookupPickerStatus.error
                  ? PickersKeys.loadFailed
                  : null,
              onChanged: onChanged,
              onQueryChanged: cubit.searchImmediately,
            ),
            if (pickerState.status == LookupPickerStatus.error)
              AppButton(
                PickersKeys.retry,
                size: AppButtonSize.small,
                variant: AppButtonVariant.text,
                onPressed: widget.scope.readOnly ? null : cubit.load,
              ),
          ],
        ),
      ),
    ],
  );

  Widget _pair(Widget first, Widget second) => LayoutBuilder(
    builder: (context, constraints) => constraints.maxWidth < 640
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
  Widget build(BuildContext context) =>
      BlocBuilder<ProductHeaderSection, ProductHeaderState>(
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
                  PickersKeys.retry,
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
                onChanged: _sections.header.updateName,
              ),
              SizedBox(height: context.ui.spacing.md),
              _pair(
                _singlePicker(
                  label: ProductBasicKeys.productTypeLabel,
                  cubit: _types,
                  id: state.productTypeId,
                  name: state.productTypeName,
                  enabled: !state.typeLocked,
                  onChanged: _changeType,
                ),
                _singlePicker(
                  label: ProductBasicKeys.brandLabel,
                  cubit: _brands,
                  id: state.brandId,
                  name: state.brandName,
                  onChanged: (value) => _sections.header.updateBrand(
                    value?.id,
                    value?.name,
                    state.brandSlug,
                  ),
                ),
              ),
              if (state.typeLocked) ...[
                SizedBox(height: context.ui.spacing.xs),
                AppText(ProductBasicKeys.typeLockedReason, type: AppTextType.bodySmall),
              ],
              SizedBox(height: context.ui.spacing.md),
              _pair(
                _singlePicker(
                  label: ProductBasicKeys.originCountryLabel,
                  cubit: _countries,
                  id: state.originCountryId,
                  name: state.originCountryName,
                  onChanged: (value) => _sections.header.updateOriginCountry(
                    value?.id,
                    value?.name,
                  ),
                ),
                AppTextField(
                  controller: _modelCode,
                  enabled: !widget.scope.readOnly,
                  labelKey: ProductBasicKeys.modelCodeLabel,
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
