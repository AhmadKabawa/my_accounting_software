import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/cubit/basic_lookup_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/localization/basic_keys.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';

/// حقل الماركة في شاشة تفاصيل المنتج، مبني على [AppEntityPicker].
///
/// يتحدث الاختيار عبر [onChanged] فقط، والحفظ يبقى في ProductHeaderSection.
/// البحث يذهب إلى الخادم لأن الماركات مرقّمة من جهة الخادم (isServerPaged).
class BasicBrandField extends StatelessWidget {
  const BasicBrandField({
    super.key,
    required this.cubit,
    required this.selectedId,
    required this.selectedName,
    required this.readOnly,
    required this.onChanged,
  });

  final BasicLookupCubit cubit;
  final int? selectedId;
  final String? selectedName;
  final bool readOnly;
  final ValueChanged<CatalogLookup?> onChanged;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<BasicLookupCubit, BasicLookupState>(
      bloc: cubit,
      builder: (context, state) {
        return AppEntityPicker<int>(
          options: _options(context, state.items),
          selectionMode: AppEntitySelectionMode.single,
          selected: selectedId == null ? null : <int>[selectedId!],
          label: ProductBasicKeys.brandLabel.tr(context: context),
          readOnly: readOnly,
          clearable: true,
          isLoading: state.status == BasicLookupStatus.loading,
          loadError: state.failure?.messageKey.tr(context: context),
          onRetry: readOnly ? null : cubit.load,
          onSearchChanged: readOnly ? null : cubit.search,
          onChanged: (values) {
            final id = values.isEmpty ? null : values.first;
            onChanged(_lookupFor(id, state.items));
          },
        );
      },
    );
  }

  /// الخيارات = نتائج الكيوبت، مع إضافة الماركة المختارة حالياً إن غابت عن
  /// النتائج (مثلاً بسبب البحث) حتى لا تظهر كقيمة مجهولة.
  List<AppEntityOption<int>> _options(
    BuildContext context,
    List<CatalogLookup> items,
  ) {
    final options = <AppEntityOption<int>>[
      for (final item in items)
        AppEntityOption<int>(value: item.id, label: item.name, code: item.code),
    ];
    final id = selectedId;
    final inItems = id != null && items.any((item) => item.id == id);
    if (id != null && !inItems) {
      options.add(
        AppEntityOption<int>(
          value: id,
          label: selectedName ?? CommonKeys.noValue.tr(context: context),
        ),
      );
    }
    return options;
  }

  CatalogLookup? _lookupFor(int? id, List<CatalogLookup> items) {
    if (id == null) {
      return null;
    }
    for (final item in items) {
      if (item.id == id) {
        return item;
      }
    }
    if (id == selectedId && selectedName != null) {
      return CatalogLookup(id: id, name: selectedName!);
    }
    return null;
  }
}
