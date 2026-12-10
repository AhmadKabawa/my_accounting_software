import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/message_view_widgets.dart';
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

/// Product-type selector UI. The shell supplies the impact-count callback through
/// the shared scope, keeping this block independent from section implementations.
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
    final countValuesToDelete = widget.scope.countAttributeValuesToDelete;
    final removedAttributeValueCount = widget.scope.productId == null
        ? 0
        : await countValuesToDelete?.call(widget.selectedId ?? 0, value.id);
    if (!mounted) return;
    if (removedAttributeValueCount == null) {
      MessageViewWidgets.showMessage(
        context,
        messageKey: ProductBasicKeys.attributeCountFailed,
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
