part of 'app_entity_picker.dart';

enum AppEntitySelectionMode { single, multi }

/// اتجاه ترتيب نتائج الاختيار.
enum AppEntitySortDirection { ascending, descending }

/// يبني محتوى الصف (مكان العنوان والوصف) داخل القائمة.
/// السلوك (الضغط، التحديد، مربع الاختيار، لوحة المفاتيح) يبقى من المكوّن.
typedef AppEntityOptionContentBuilder<T> =
    Widget Function(
      BuildContext context,
      AppEntityOption<T> option,
      bool selected,
    );

typedef AppEntityQueryChanged =
    void Function(
      String query,
      Map<String, Set<String>> filters,
      String? sortId,
      AppEntitySortDirection direction,
    );

/// عنصر قابل للاختيار.
class AppEntityOption<T> {
  const AppEntityOption({
    required this.value,
    required this.label,
    this.subtitle,
    this.code,
    this.isActive = true,
    this.keywords = const <String>[],
    this.data,
    this.leading,
    this.trailing,
  });

  final T value;
  final String label;
  final String? subtitle;
  final String? code;

  /// العنصر غير الفعال يبقى ظاهراً لمن اختاره سابقاً، ولا يُضاف من جديد.
  final bool isActive;

  /// كلمات بديلة تدخل في البحث.
  final List<String> keywords;

  /// البيانات الأصلية للكيان، لاستخدامها في الفلاتر دون تحليل النص المعروض.
  final Object? data;
  final Widget? leading;
  final Widget? trailing;
}

/// قيمة واحدة داخل فلتر. يطابق العنصر إذا تحقق [matches].
class AppEntityFilterValue<T> {
  const AppEntityFilterValue({
    required this.id,
    required this.label,
    required this.matches,
  });

  final String id;
  final String label;
  final bool Function(AppEntityOption<T> option) matches;
}

/// فلتر. داخل الفلتر الواحد: OR بين القيم. بين الفلاتر: AND.
class AppEntityFilter<T> {
  const AppEntityFilter({
    required this.id,
    required this.label,
    required this.values,
  });

  final String id;
  final String label;
  final List<AppEntityFilterValue<T>> values;
}

/// معيار ترتيب.
class AppEntitySort<T> {
  const AppEntitySort({
    required this.id,
    required this.label,
    required this.compare,
  });

  final String id;
  final String label;
  final int Function(AppEntityOption<T> a, AppEntityOption<T> b) compare;
}

/// الإضافة السريعة. الميزة المالكة تفتح الحوار وتعيد العنصر الجديد.
class AppEntityQuickAdd<T> {
  const AppEntityQuickAdd({
    required this.label,
    required this.onAdd,
    this.enabled = true,
  });

  /// مثال: «إضافة ماركة».
  final String label;

  /// يستقبل الاسم المكتوب في البحث، ويعيد العنصر الجديد أو null عند الإلغاء.
  final Future<AppEntityOption<T>?> Function(BuildContext context, String name)
  onAdd;
  final bool enabled;
}

/// مكوّن اختيار الكيانات الموحد.
///
/// القيم الافتراضية: إذا كانت الاختيارات فارغة وفيه [defaultValues]،
/// يُعاد الاختيار إليها عند المسح أو عند تأكيد قائمة فارغة.
