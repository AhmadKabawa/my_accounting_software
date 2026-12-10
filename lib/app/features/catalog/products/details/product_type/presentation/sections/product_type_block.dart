import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/message_view_widgets.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/cubit/product_header_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/attributes/presentation/cubit/product_attributes_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/attributes/presentation/localization/attributes_keys.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_params.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/localization/product_basic_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_field_specs.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_single_picker_field.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';

/// Product-type selector UI. The owning header block supplies and updates state
/// through this callback so this feature never imports another section owner.
class ProductTypeBlock extends StatefulWidget {
  const ProductTypeBlock({
    super.key,
    required this.scope,
    required this.selectedId,
    required this.selectedName,
    required this.typeLocked,
    required this.onChanged,
  });

  final ProductDetailsScope scope;
  final int? selectedId;
  final String? selectedName;
  final bool typeLocked;
  final ValueChanged<CatalogLookup> onChanged;

  @override
  State<ProductTypeBlock> createState() => _ProductTypeBlockState();
}

class _ProductTypeBlockState extends State<ProductTypeBlock> {
  late final LookupPickerCubit _types = sl<LookupPickerCubit>(
    param1: const CatalogLookupPickerParams(CatalogLookupKind.productTypes),
  );

  @override
  void initState() {
    super.initState();
    _types.load();
  }

  Future<void> _changeType(CatalogLookup value) async {
    if (widget.scope.readOnly ||
        widget.typeLocked ||
        value.id == widget.selectedId) {
      return;
    }
    final header = widget.scope.registry.section(ProductSectionKey.header);
    final currentTypeId = header is ProductHeaderSection
        ? header.state.productTypeId
        : widget.selectedId ?? 0;
    final attributes = widget.scope.ensure(
      ProductSectionKey.attributes,
      () => ProductAttributesSection(
        productId: widget.scope.productId ?? 0,
        api: sl<IApiClient>(),
      ),
    ) as ProductAttributesSection;
    if (currentTypeId > 0 &&
        (attributes.productTypeId != currentTypeId ||
            attributes.loading ||
            attributes.failed)) {
      await attributes.load(currentTypeId);
    }
    if (!mounted) return;
    if (attributes.failed) {
      MessageViewWidgets.showMessage(
        context,
        messageKey: ProductAttributesKeys.attributeCountFailed,
        type: MessageType.error,
      );
      return;
    }
    final removedAttributeValueCount =
        await attributes.countValuesRemovedByTypeChange(value.id);
    if (!mounted) return;
    if (removedAttributeValueCount == null) {
      MessageViewWidgets.showMessage(
        context,
        messageKey: ProductAttributesKeys.attributeCountFailed,
        type: MessageType.error,
      );
      return;
    }
    final messageKey = removedAttributeValueCount > 0
        ? _AttributeTypeChangeMessage(removedAttributeValueCount)
        : ProductBasicKeys.confirmTypeChangeMessage;
    final confirmed = await showConfirmDialog(
      context,
      titleKey: ProductBasicKeys.confirmTypeChangeTitle,
      messageKey: messageKey,
      severity: ConfirmDialogSeverity.warning,
      confirmLabelKey: ProductBasicKeys.confirmTypeChangeAction,
      cancelLabelKey: ProductBasicKeys.keepCurrentType,
    );
    if (confirmed && mounted) widget.onChanged(value);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const AppText(
        ProductBasicKeys.productTypeLabel,
        type: AppTextType.titleSmall,
      ),
      SizedBox(height: context.ui.spacing.xs),
      const AppText(ProductBasicKeys.productTypeDescription),
      SizedBox(height: context.ui.spacing.md),
      LookupSinglePickerField(
        spec: LookupFieldSpecs.productType,
        cubit: _types,
        selectedId: widget.selectedId,
        selectedName: widget.selectedName,
        enabled: !widget.typeLocked,
        readOnly: widget.scope.readOnly,
        onChanged: (value) {
          if (value != null) _changeType(value);
        },
      ),
      if (widget.typeLocked) ...[
        SizedBox(height: context.ui.spacing.xs),
        const AppText(
          ProductBasicKeys.typeLockedReason,
          type: AppTextType.bodySmall,
        ),
      ],
    ],
  );

  @override
  void dispose() {
    _types.close();
    super.dispose();
  }
}


class _AttributeTypeChangeMessage implements AppKey {
  const _AttributeTypeChangeMessage(this.count);

  final int count;

  @override
  String get ar => 'سيؤدي تغيير النوع وحفظه إلى حذف $count قيمة خاصية مرتبطة بالنوع الحالي. هل تريد المتابعة؟';

  @override
  String get en => 'Changing and saving the product type will delete $count attribute value(s) linked to the current type. Continue?';

  @override
  String get key => 'cat02.basic.confirmTypeChangeWithAttributeValues';
}
