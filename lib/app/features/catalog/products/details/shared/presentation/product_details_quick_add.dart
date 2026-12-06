import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/foundation/quick_create/quick_create_launcher.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/quick_add_coordinator.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';

class ProductDetailsQuickAdd {
  static AppEntityQuickAdd<int>? quickAdd({
    required String label,
    required bool canManage,
    required bool isBusy,
    required CatalogLookupKind kind,
    required LookupPickerCubit cubit,
  }) {
    if (!canManage || isBusy || !sl.isRegistered<QuickCreateLauncher>()) {
      return null;
    }
    final coordinator = QuickAddCoordinator(
      canManage: true,
      launcher: sl<QuickCreateLauncher>(),
      refreshAfterReturn: cubit.refresh,
    );
    return AppEntityQuickAdd<int>(
      label: label,
      onAdd: (context, name) async {
        final id = await coordinator.add(kind);
        if (id == null) return null;
        CatalogLookup? created;
        for (final item in cubit.state.items) {
          if (item.id == id) {
            created = item;
            break;
          }
        }
        created ??= await cubit.loadById(id);
        if (created == null) return null;
        return AppEntityOption<int>(
          value: created.id,
          label: created.name,
          code: created.code,
        );
      },
    );
  }
}
