import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/foundation/quick_create/quick_create_launcher.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/features/catalog/products/details/pickers/presentation/quick_add_coordinator.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/presentation/localization/wizard_keys.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';

class ProductWizardQuickAdd {
  static WidgetBuilder? action({
    required bool canManage,
    required bool isBusy,
    required CatalogLookupKind kind,
    required LookupPickerCubit cubit,
    required ValueChanged<CatalogLookup?> onSelected,
  }) {
    if (!canManage || !sl.isRegistered<QuickCreateLauncher>()) return null;
    final coordinator = QuickAddCoordinator(
      canManage: true,
      launcher: sl<QuickCreateLauncher>(),
      refreshAfterReturn: cubit.refresh,
    );
    return (context) => Padding(
      padding: EdgeInsets.only(top: context.ui.spacing.xs),
      child: AppButton(
        ProductWizardKeys.addNew,
        size: AppButtonSize.small,
        variant: AppButtonVariant.outlined,
        icon: AppIcons.add,
        onPressed: isBusy
            ? null
            : () async {
                final id = await coordinator.add(kind);
                if (!context.mounted || id == null) return;
                CatalogLookup? created;
                for (final item in cubit.state.items) {
                  if (item.id == id) {
                    created = item;
                    break;
                  }
                }
                created ??= await cubit.loadById(id);
                if (context.mounted && created != null) onSelected(created);
              },
      ),
    );
  }
}
