import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_field_spec.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_picker_field.dart';

/// Adapts a feature-owned bounded lookup list to the shared picker template.
///
/// The feature remains responsible for loading and refreshing [items]. This
/// widget only adapts those values to the common picker state contract.
class LocalLookupPickerField extends StatefulWidget {
  const LocalLookupPickerField({
    super.key,
    required this.spec,
    required this.items,
    required this.value,
    required this.readOnly,
    required this.onChanged,
    this.enabled = true,
    this.quickAdd,
    this.fallbackItems = const <int, CatalogLookup>{},
    this.fallbackNames = const <int, String>{},
    this.loadErrorFallbackKey,
  });

  final LookupFieldSpec spec;
  final List<CatalogLookup> items;
  final List<int> value;
  final bool readOnly;
  final bool enabled;
  final AppEntityQuickAdd<int>? quickAdd;
  final Map<int, CatalogLookup> fallbackItems;
  final Map<int, String> fallbackNames;
  final AppKey? loadErrorFallbackKey;
  final ValueChanged<List<int>> onChanged;

  @override
  State<LocalLookupPickerField> createState() =>
      _LocalLookupPickerFieldState();
}

class _LocalLookupPickerFieldState extends State<LocalLookupPickerField> {
  late final LookupPickerCubit _cubit;

  @override
  void initState() {
    super.initState();
    _cubit = LookupPickerCubit.fromItems(
      kind: widget.spec.kind,
      items: widget.items,
      selectedIds: widget.value.toSet(),
    );
  }

  @override
  void didUpdateWidget(covariant LocalLookupPickerField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!listEquals(oldWidget.items, widget.items)) {
      _cubit.replaceLocalItems(widget.items);
    }
    if (!setEquals(oldWidget.value.toSet(), widget.value.toSet())) {
      _cubit.setSelected(widget.value.toSet());
    }
  }

  @override
  void dispose() {
    unawaited(_cubit.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LookupPickerField(
    spec: widget.spec,
    cubit: _cubit,
    value: widget.value,
    readOnly: widget.readOnly,
    enabled: widget.enabled,
    quickAdd: widget.quickAdd,
    fallbackItems: widget.fallbackItems,
    fallbackNames: widget.fallbackNames,
    loadErrorFallbackKey: widget.loadErrorFallbackKey,
    onChanged: widget.onChanged,
  );
}
