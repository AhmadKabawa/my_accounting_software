import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/pickers/presentation/pickers.dart';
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
  });

  final AppKey labelKey;
  final LookupPickerCubit cubit;
  final CatalogLookup? value;
  final bool enabled;
  final bool readOnly;
  final ValueChanged<CatalogLookup?> onChanged;

  @override
  Widget build(BuildContext context) => Column(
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
              value: value,
              loading: state.status == LookupPickerStatus.loading ||
                  state.status == LookupPickerStatus.loadingMore,
              enabled: enabled && !readOnly,
              errorKey: state.status == LookupPickerStatus.error
                  ? PickersKeys.loadFailed
                  : null,
              onChanged: onChanged,
              onQueryChanged: cubit.searchImmediately,
            ),
            if (state.status == LookupPickerStatus.error)
              AppButton(
                PickersKeys.retry,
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
