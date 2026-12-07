import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_state.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/localization/basic_keys.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_field_spec.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_field_specs.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_picker_field.dart';

/// Brand quick-create is owned by this field; selection remains owned by the
/// product header section through [onChanged].
class BasicBrandField extends StatelessWidget {
  const BasicBrandField({
    super.key,
    required this.cubit,
    required this.selectedId,
    required this.selectedName,
    required this.readOnly,
    required this.onChanged,
  });

  final LookupPickerCubit cubit;
  final int? selectedId;
  final String? selectedName;
  final bool readOnly;
  final ValueChanged<CatalogLookup?> onChanged;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<LookupPickerCubit, LookupPickerState>(
      bloc: cubit,
      builder: (context, state) {
        return LookupPickerField(
          spec: LookupFieldSpecs.brand,
          cubit: cubit,
          value: selectedId == null ? const [] : [selectedId!],
          readOnly: readOnly,
          fallbackNames: selectedId == null
              ? const <int, String>{}
              : selectedName == null
              ? const <int, String>{}
              : <int, String>{selectedId!: selectedName!},
          onChanged: (values) {
            final id = values.isEmpty ? null : values.first;
            onChanged(
              id == null
                  ? null
                  : cubit.resolve(id) ??
                        CatalogLookup(
                          id: id,
                          name: id == selectedId ? selectedName ?? '' : '',
                        ),
            );
          },
        );
      },
    );
  }
}
