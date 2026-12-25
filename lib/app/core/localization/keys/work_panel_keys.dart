import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum WorkPanelKeys implements AppKey {
  close(ar: 'إغلاق', en: 'Close'),
  immediate(ar: 'فوري', en: 'Immediate'),
  readOnly(ar: 'قراءة فقط', en: 'Read only'),
  draft(ar: 'مسودة', en: 'Draft'),
  draftNotice(
    ar: 'التغييرات تُحفظ بزر الحفظ العام',
    en: 'Changes are saved with the main Save button',
  ),
  confirmClose(
    ar: 'هناك تغييرات غير محفوظة في اللوحة.',
    en: 'This panel has unsaved changes.',
  ),
  keepEditing(ar: 'متابعة التحرير', en: 'Keep editing'),
  discard(ar: 'تجاهل وإغلاق', en: 'Discard and close'),
  maximize(ar: 'تكبير اللوحة', en: 'Maximize panel'),
  restore(ar: 'تصغير اللوحة', en: 'Restore panel'),
  compact(ar: 'مضغوط', en: 'Compact'),
  normal(ar: 'عادي', en: 'Normal'),
  wide(ar: 'واسع', en: 'Wide'),
  resize(ar: 'تغيير عرض اللوحة', en: 'Resize panel'),
  execute(ar: 'تنفيذ', en: 'Apply'),
  priceList(ar: 'قائمة الأسعار', en: 'Price list'),
  currency(ar: 'العملة', en: 'Currency'),
  stepScope(ar: '1 · على ماذا؟', en: '1 · Apply to'),
  stepValue(ar: '2 · ما القيمة؟', en: '2 · New value'),
  stepImpact(ar: '3 · ما الأثر؟', en: '3 · Impact');

  const WorkPanelKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'core.workPanel.$name';
}
