import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/keys/template_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/features/catalog/products/details/attributes/presentation/localization/attributes_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/attributes/domain/repositories/product_attributes_repository.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_empty_state/app_empty_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_skeleton/app_skeleton.dart';
import 'package:accounting_software/app/features/catalog/products/details/attributes/presentation/sections/product_attribute_values_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/attributes/presentation/sections/product_option_set_editor.dart';
import 'package:accounting_software/app/features/catalog/products/details/attributes/presentation/sections/product_attribute_field.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/widgets/catalog_entity_picker_field.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/product_details_header_access.dart';

part 'type_attributes_block_view.part.dart';

class TypeAttributesBlock extends StatefulWidget {
  const TypeAttributesBlock({super.key, required this.scope});

  final ProductDetailsScope scope;

  @override
  State<TypeAttributesBlock> createState() => _TypeAttributesBlockState();
}

class _TypeAttributesBlockState extends State<TypeAttributesBlock> {
  late final ProductAttributesSection _section =
      widget.scope.ensure(
            ProductSectionKey.attributes,
            () => ProductAttributesSection(
              productId: widget.scope.productId ?? 0,
              repository: sl<ProductAttributesRepository>(),
            ),
          )
          as ProductAttributesSection;
  late final ProductHeaderSection _header = ensureProductDetailsHeader(
    widget.scope,
  );
  StreamSubscription<ProductHeaderState>? _headerSubscription;
  final Map<int, TextEditingController> _controllers = {};
  final Map<int, FocusNode> _focusNodes = {};

  @override
  void initState() {
    super.initState();
    _section.addListener(_onSectionChanged);
    _headerSubscription = _header.stream.listen(_onHeaderChanged);
    _onHeaderChanged(_header.state);
  }

  void _onHeaderChanged(ProductHeaderState state) {
    if (state.productTypeId > 0 &&
        state.productTypeId != _section.productTypeId) {
      unawaited(_section.load(state.productTypeId));
    }
  }

  void _onSectionChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    if (_header.state.loading) {
      return const AppSkeleton.tableRow(columns: 2);
    }
    if (_header.state.productTypeId <= 0) {
      return const AppEmptyState(
        icon: AppIcons.info,
        titleKey: ProductAttributesKeys.attributesTitle,
        descriptionKey: ProductAttributesKeys.chooseProductTypeFirst,
        compact: true,
      );
    }
    if (_section.loading) return const AppSkeleton.tableRow(columns: 2);
    if (_section.failed) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const InlineBanner(
            messageKey: ProductAttributesKeys.loadFailed,
            variant: InlineBannerVariant.error,
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: AppButton(
              TemplateKeys.retry,
              variant: AppButtonVariant.text,
              onPressed: _section.productTypeId == null
                  ? null
                  : () => _section.load(_section.productTypeId!),
            ),
          ),
        ],
      );
    }
    if (_section.definitions.isEmpty && _section.optionSets.isEmpty) {
      return AppEmptyState(
        icon: AppIcons.info,
        titleKey: ProductAttributesKeys.attributesTitle,
        descriptionKey: ProductAttributesKeys.attributesDescription,
        action: _section.availableAttributes.isEmpty
            ? null
            : _availableAttributePicker(context),
        compact: true,
      );
    }
    return this._buildAttributes(context);
  }

  @override
  void dispose() {
    _headerSubscription?.cancel();
    _section.removeListener(_onSectionChanged);
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    for (final focusNode in _focusNodes.values) {
      focusNode.dispose();
    }
    super.dispose();
  }
}
