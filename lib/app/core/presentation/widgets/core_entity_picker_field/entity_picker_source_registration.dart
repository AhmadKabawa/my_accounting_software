import 'package:get_it/get_it.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/entity_picker_source.dart';

/// Register a typed provider at the entity's composition root.
/// Factories resolve fresh snapshots; never store a screen's Cubit globally.
void registerEntityPickerSource<T>(
  GetIt locator,
  String entityKey,
  EntityPickerSource<T> Function() create,
) {
  locator.registerFactory<EntityPickerSource<T>>(
    create,
    instanceName: entityKey,
  );
}

EntityPickerSource<T> resolveEntityPickerSource<T>(
  GetIt locator,
  String entityKey,
) => locator<EntityPickerSource<T>>(instanceName: entityKey);
