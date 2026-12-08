import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_skeleton/app_skeleton.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/cubit/product_header_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/cubit/product_header_state.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/localization/basic_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/sections/basic_sections.dart';
import 'package:accounting_software/app/features/catalog/products/details/product_type/presentation/localization/product_type_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_params.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_field_specs.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_single_picker_field.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';

class ProductTypeBlock extends StatefulWidget {
  const ProductTypeBlock({super.key, required this.scope});

  final ProductDetailsScope scope;

  @override
  State<ProductTypeBlock> createState() => _ProductTypeBlockState();
}

class _ProductTypeBlockState extends State<ProductTypeBlock> {
  late final BasicSections _sections = BasicSections.ensure(widget.scope);
  late final LookupPickerCubit _types = sl<LookupPickerCubit>(
    param1: const CatalogLookupPickerParams(CatalogLookupKind.productTypes),
  );

  @override
  void initState() {
    super.initState();
    _types.load();
  }

  Future<void> _changeType(CatalogLookup value) async {
    if (widget.scope.readOnly) return;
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

  @override
  Widget build(BuildContext context) => BlocBuilder<
    ProductHeaderSection,
    ProductHeaderState
  >(
    bloc: _sections.header,
    builder: (context, state) {
      if (state.loading) return const AppSkeleton.tableRow(columns: 1);
      if (state.failure != null) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InlineBanner(
              messageKey: state.failure!.messageKey,
              variant: InlineBannerVariant.error,
            ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: AppButton(
                ProductBasicKeys.lookupRetry,
                variant: AppButtonVariant.text,
                onPressed: _sections.header.reload,
              ),
            ),
          ],
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AppText(ProductTypeKeys.tabTitle, type: AppTextType.titleSmall),
          SizedBox(height: context.ui.spacing.xs),
          const AppText(ProductTypeKeys.tabDescription),
          SizedBox(height: context.ui.spacing.md),
          LookupSinglePickerField(
            spec: LookupFieldSpecs.productType,
            cubit: _types,
            selectedId: state.productTypeId,
            selectedName: state.productTypeName,
            enabled: !state.typeLocked,
            readOnly: widget.scope.readOnly,
            onChanged: (value) {
              if (value != null) _changeType(value);
            },
          ),
          if (state.typeLocked) ...[
            SizedBox(height: context.ui.spacing.xs),
            const AppText(
              ProductBasicKeys.typeLockedReason,
              type: AppTextType.bodySmall,
            ),
          ],
        ],
      );
    },
  );

  @override
  void dispose() {
    _types.close();
    super.dispose();
  }
}
