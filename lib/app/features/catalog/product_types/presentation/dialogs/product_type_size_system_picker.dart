import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_empty_state/app_empty_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_searchable_dropdown/searchable_dropdown.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/localization/product_types_keys.dart';
import 'package:accounting_software/app/features/catalog/size_systems/shared/domain/size_status_filter.dart';
import 'package:accounting_software/app/features/catalog/size_systems/systems/domain/entity/size_system.dart';
import 'package:accounting_software/app/features/catalog/size_systems/systems/domain/entity/size_system_list_query.dart';
import 'package:accounting_software/app/features/catalog/size_systems/systems/domain/usecase/size_systems_use_cases.dart';

Future<SizeSystem?> pickProductTypeSizeSystem(BuildContext context) async {
  final systemsFuture = sl<GetSizeSystemsUseCase>()(
    const SizeSystemListQuery(status: SizeStatusFilter.active, pageSize: 100),
  );
  return showDialog<SizeSystem>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const AppText(ProductTypesKeys.chooseSizeSystem),
      content: SizedBox(
        width: double.infinity,
        child: FutureBuilder(
          future: systemsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            final result = snapshot.data;
            if (result == null) {
              return const AppText(ProductTypesKeys.sizeSystemsLoadFailed);
            }
            return result.fold<Widget>(
              (failure) => InlineBanner(
                messageKey: failure.messageKey,
                variant: InlineBannerVariant.error,
              ),
              (page) => page.items.isEmpty
                  ? const AppEmptyState(
                      icon: AppIcons.info,
                      titleKey: ProductTypesKeys.noActiveSizeSystems,
                      descriptionKey:
                          ProductTypesKeys.noActiveSizeSystemsDescription,
                      compact: true,
                    )
                  : SearchableDropdown<SizeSystem>(
                      options: page.items,
                      labelKey: ProductTypesKeys.chooseSizeSystem,
                      optionLabel: (system) => system.name,
                      optionSubtitle: (system) => system.code,
                      value: null,
                      mode: SearchableDropdownMode.panel,
                      clearable: false,
                      onChanged: (system) {
                        if (system != null) {
                          Navigator.of(dialogContext).pop(system);
                        }
                      },
                    ),
            );
          },
        ),
      ),
      actions: [
        AppButton(
          ProductTypesKeys.cancel,
          onPressed: () => Navigator.of(dialogContext).pop(),
          size: AppButtonSize.small,
          variant: AppButtonVariant.outlined,
        ),
      ],
    ),
  );
}
