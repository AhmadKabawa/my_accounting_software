import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/localization/basic_keys.dart';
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
    this.clearable = true,
    this.onAddNew,
  });

  final AppKey labelKey;
  final LookupPickerCubit cubit;
  final CatalogLookup? value;
  final bool enabled;
  final bool readOnly;
  final bool clearable;
  final WidgetBuilder? onAddNew;
  final ValueChanged<CatalogLookup?> onChanged;

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<LookupPickerCubit, LookupPickerState>(
        bloc: cubit,
        builder: (context, state) {
          final options = <int, CatalogLookup>{
            for (final item in state.items) item.id: item,
            if (value != null &&
                !state.items.any((item) => item.id == value!.id))
              value!.id: value!,
          };
          return AppEntityPicker<int>(
            options: [
              for (final item in options.values)
                AppEntityOption<int>(
                  value: item.id,
                  label: item.name,
                  code: item.code,
                ),
            ],
            selectionMode: AppEntitySelectionMode.single,
            selected: value == null ? const [] : [value!.id],
            label: labelKey.tr(context: context),
            enabled: enabled,
            readOnly: readOnly,
            clearable: clearable,
            isLoading:
                state.status == LookupPickerStatus.loading ||
                state.status == LookupPickerStatus.loadingMore,
            loadError: state.failure?.messageKey.tr(context: context),
            onRetry: readOnly ? null : cubit.retry,
            hasMore: state.hasMore,
            onLoadMore: cubit.loadMore,
            onSearchChanged: readOnly ? null : cubit.searchImmediately,
            onChanged: (values) {
              if (values.isEmpty) {
                onChanged(null);
                return;
              }
              final id = values.first;
              onChanged(options[id]);
            },
          );
        },
      );
}
