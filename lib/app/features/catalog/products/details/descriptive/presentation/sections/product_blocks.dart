import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/localization/keys/template_keys.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_skeleton/app_skeleton.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/product_details_header_access.dart';
import 'package:accounting_software/app/features/catalog/products/details/descriptive/presentation/localization/descriptive_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/localization/product_basic_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/descriptive/presentation/sections/descriptive_lookup_editor.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';

class DescriptiveClassificationBlock extends StatelessWidget {
  const DescriptiveClassificationBlock({
    super.key,
    required this.scope,
  });

  final ProductDetailsScope scope;

  @override
  Widget build(BuildContext context) => DescriptiveLookupEditor(
    scope: scope,
    kinds: const [
      CatalogLookupKind.ageGroups,
      CatalogLookupKind.seasons,
      CatalogLookupKind.collections,
      CatalogLookupKind.sports,
      CatalogLookupKind.tags,
      CatalogLookupKind.careInstructions,
    ],
  );
}

class MaterialsCompositionBlock extends StatelessWidget {
  const MaterialsCompositionBlock({
    super.key,
    required this.scope,
  });

  final ProductDetailsScope scope;

  @override
  Widget build(BuildContext context) => DescriptiveLookupEditor(
    scope: scope,
    kinds: const [CatalogLookupKind.materials],
    materialComposition: true,
  );
}

class FabricTypesBlock extends StatelessWidget {
  const FabricTypesBlock({super.key, required this.scope});

  final ProductDetailsScope scope;

  @override
  Widget build(BuildContext context) => DescriptiveLookupEditor(
    scope: scope,
    kinds: const [CatalogLookupKind.fabricTypes],
    materialComposition: true,
  );
}

class ProductDescriptionBlock extends StatefulWidget {
  const ProductDescriptionBlock({super.key, required this.scope});

  final ProductDetailsScope scope;

  @override
  State<ProductDescriptionBlock> createState() =>
      _ProductDescriptionBlockState();
}

class _ProductDescriptionBlockState extends State<ProductDescriptionBlock> {
  late final ProductHeaderSection _header = ensureProductDetailsHeader(
    widget.scope,
  );
  final TextEditingController _description = TextEditingController();
  StreamSubscription<ProductHeaderState>? _subscription;
  int _length = 0;

  @override
  void initState() {
    super.initState();
    _subscription = _header.stream.listen(_syncDescription);
    _syncDescription(_header.state);
  }

  void _syncDescription(ProductHeaderState state) {
    if (_description.text != state.description) {
      _description.value = TextEditingValue(
        text: state.description,
        selection: TextSelection.collapsed(offset: state.description.length),
      );
    }
    if (_length != state.description.length && mounted) {
      setState(() => _length = state.description.length);
    }
  }

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<ProductHeaderSection, ProductHeaderState>(
        bloc: _header,
        builder: (context, state) {
          if (state.loading) {
            return const AppSkeleton.tableRow(columns: 2);
          }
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
                    TemplateKeys.retry,
                    variant: AppButtonVariant.text,
                    onPressed: _header.reload,
                  ),
                ),
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Directionality(
                textDirection: Directionality.of(context),
                child: AppTextField(
                  controller: _description,
                  enabled: !widget.scope.readOnly,
                  readOnly: widget.scope.readOnly,
                  labelKey: ProductDescriptiveKeys.descriptionLabel,
                  maxLines: 8,
                  textInputAction: TextInputAction.done,
                  inputFormatters: [LengthLimitingTextInputFormatter(2000)],
                  onChanged: (value) {
                    _header.updateDescription(value);
                    setState(() => _length = value.length);
                  },
                ),
              ),
              SizedBox(height: context.ui.spacing.sm),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: Text(
                  ProductDescriptiveKeys.characterCount.tr(
                    context: context,
                    namedArgs: {'count': _length.toString()},
                  ),
                  textDirection: Directionality.of(context),
                  style: context.ui.text.of(AppTextType.bodySmall),
                ),
              ),
              SizedBox(height: context.ui.spacing.md),
              const AppText(
                ProductBasicKeys.authenticityLabel,
                type: AppTextType.labelMedium,
              ),
              SizedBox(height: context.ui.spacing.xs),
              AppChipSelect<String>(
                multiple: false,
                enabled: !widget.scope.readOnly,
                selected: {state.authenticityStatus},
                options: [
                  AppChipOption(
                    value: 'original',
                    label: ProductBasicKeys.original.tr(context: context),
                  ),
                  AppChipOption(
                    value: 'non_original',
                    label: ProductBasicKeys.nonOriginal.tr(context: context),
                  ),
                  AppChipOption(
                    value: 'unknown',
                    label: ProductBasicKeys.unknown.tr(context: context),
                  ),
                ],
                onChanged: (values) {
                  if (values.isNotEmpty) {
                    _header.updateAuthenticityStatus(values.first);
                  }
                },
              ),
            ],
          );
        },
      );

  @override
  void dispose() {
    _subscription?.cancel();
    _description.dispose();
    super.dispose();
  }
}
