import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'stock_transfer.dart';

enum TransferFailureKeys implements AppKey {
  invalidQuantity(ar: 'تحقق من الكميات', en: 'Check the quantities'),
  noItems(ar: 'أضف بنداً أولاً', en: 'Add a line first'),
  stock(ar: 'المتاح غير مؤكد أو غير كافٍ', en: 'Availability unknown or insufficient'),
  warehouseDenied(ar: 'لا تملك صلاحية التشغيل في المستودع المعني', en: 'No operation access to the relevant warehouse'),
  locked(ar: 'المستند غير قابل للتعديل', en: 'Document is locked'),
  invalidState(ar: 'الحالة لا تسمح بهذا الإجراء', en: 'Status does not allow this action'),
  insufficient(ar: 'رصيد المرسل غير كافٍ', en: 'Insufficient source stock'),
  invalidData(ar: 'بيانات التحويل غير صالحة للعملية', en: 'Invalid transfer data for operation'),
  noDamaged(ar: 'لا يوجد مستودع تالف فعّال ومؤكد في فرع المستلم', en: 'No confirmed active damaged warehouse in the receiving branch'),
  saveUnavailable(ar: 'الحفظ غير متاح بعد', en: 'Saving is not available yet'),
  versionConflict(ar: 'تغيّرت نسخة المسودة؛ أعد فتح المستند', en: 'Draft version changed; reopen the document'),
  unknownOutcome(ar: 'انتهت مهلة الاتصال. راجع المستند قبل أي محاولة جديدة', en: 'Request timed out. Review the document before retrying');

  const TransferFailureKeys({required this.ar, required this.en});
  @override
  final String ar, en;
  @override
  String get key => 'stockTransfer.$name';

  static TransferFailureKeys forBlock(TransferBlock block) => switch (block) {
    TransferBlock.permission || TransferBlock.warehouse => warehouseDenied,
    TransferBlock.status => invalidState,
    TransferBlock.noItems => noItems,
    TransferBlock.stock => stock,
    TransferBlock.quantities => invalidQuantity,
    TransferBlock.damaged => noDamaged,
  };
}

class TransferUncertain extends Failure {
  const TransferUncertain() : super(messageKey: TransferFailureKeys.unknownOutcome);
}
