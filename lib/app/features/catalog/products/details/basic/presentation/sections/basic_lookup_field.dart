import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/localization/keys/catalog_ui_keys.dart';
import 'package:accounting_software/app/core/localization/keys/template_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_searchable_dropdown/searchable_dropdown.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/cubit/basic_lookup_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';

class BasicLookupField extends StatelessWidget {
  const BasicLookupField({
    super.key,
    required this.labelKey,
    required this.cubit,
    required this.value,
    required this.enabled,
    required this.readOnly,
    required this.onChanged,
    this.clearable = true,
  });

  final AppKey labelKey;
  final BasicLookupCubit cubit;
  final CatalogLookup? value;
  final bool enabled;
  final bool readOnly;
  final bool clearable;
  final ValueChanged<CatalogLookup?> onChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AppText(labelKey, type: AppTextType.labelMedium),
      SizedBox(height: context.ui.spacing.xs),
      BlocBuilder<BasicLookupCubit, BasicLookupState>(
        bloc: cubit,
        builder: (context, state) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (state.failure != null)
              InlineBanner(
                messageKey: state.failure!.messageKey,
                variant: InlineBannerVariant.error,
              ),
            SearchableDropdown<CatalogLookup>(
              options: state.items,
              labelKey: CatalogUiKeys.search,
              optionLabel: (item) => item.name,
              optionSubtitle: (item) => item.code,
              value: value,
              clearable: clearable,
              onChanged: onChanged,
              onQueryChanged: cubit.search,
              filterLocally: false,
              loading: state.status == BasicLookupStatus.loading,
              errorKey: state.failure?.messageKey,
              emptyKey: CatalogUiKeys.noOptions,
              enabled: enabled && !readOnly,
            ),
            if (state.status == BasicLookupStatus.error)
              AppButton(
                TemplateKeys.retry,
                size: AppButtonSize.small,
                variant: AppButtonVariant.text,
                onPressed: readOnly ? null : cubit.load,
              ),
          ],
        ),
      ),
    ],
  );
}
