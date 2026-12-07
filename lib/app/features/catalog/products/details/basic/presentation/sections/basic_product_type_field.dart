import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/contracts/quick_create/quick_create_specs.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/quick_create/product_quick_create_key_resolver.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_state.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_picker_field.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_field_specs.dart';

class BasicProductTypeField extends StatelessWidget {
  const BasicProductTypeField({
    super.key,
    required this.cubit,
    required this.selectedId,
    required this.selectedName,
    required this.enabled,
    required this.readOnly,
    required this.onChanged,
  });

  final LookupPickerCubit cubit;
  final int selectedId;
  final String? selectedName;
  final bool enabled;
  final bool readOnly;
  final ValueChanged<CatalogLookup> onChanged;

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<LookupPickerCubit, LookupPickerState>(
        bloc: cubit,
        builder: (context, state) {
          return LookupPickerField(
            spec: LookupFieldSpecs.productType,
            cubit: cubit,
            value: selectedId > 0 ? [selectedId] : const [],
            enabled: enabled,
            readOnly: readOnly,
            fallbackNames: selectedId > 0 && selectedName != null
                ? <int, String>{selectedId: selectedName!}
                : const <int, String>{},
            onChanged: (values) {
              if (values.isEmpty) return;
              final id = values.first;
              onChanged(
                cubit.resolve(id) ??
                    CatalogLookup(id: id, name: selectedName ?? ''),
              );
            },
          );
        },
      );
}
