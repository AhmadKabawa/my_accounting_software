import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum PosCollectionKeys implements AppKey {
  title('قبض ديون الزبائن', 'Collect customer debt'),
  customer('الزبون', 'Customer'),
  eligible('الدين المؤهل للقبض', 'Eligible outstanding debt'),
  explanation('فواتير الفرع المرحّلة خارج الورديات المفتوحة فقط. لا تحويل بين العملات.', 'Posted branch invoices outside open shifts only. No currency conversion.'),
  noDebt('لا يوجد دين مؤهل في هذا الفرع.', 'No eligible debt in this branch.'),
  noAccount('لا يوجد صندوق مؤهل لهذه العملة.', 'No eligible cashbox for this currency.'),
  invalidAmount('أدخل مبلغاً موجباً لا يتجاوز الدين المؤهل.', 'Enter a positive amount no greater than eligible debt.'),
  post('قبض وترحيل', 'Collect and post'),
  confirm('تأكيد قبض هذا المبلغ نقداً وترحيله؟', 'Confirm receiving and posting this cash amount?'),
  pending('طلب قبض محفوظ. تحقق من نتيجته قبل تغيير المبلغ أو إنشاء قبض جديد.', 'Collection request saved. Check its result before changing the amount or starting another collection.'),
  unknown('لم تُحسم نتيجة الطلب. لا تقبض المبلغ مرة أخرى.', 'The result is unresolved. Do not collect the cash again.'),
  check('تحقق من النتيجة', 'Check result'),
  sameRetry('إعادة إرسال الطلب نفسه', 'Retry same request'),
  cancelRequest('إلغاء الطلب غير المرحّل', 'Cancel unposted request'),
  confirmCancel('إلغاء الطلب يمنع ترحيله لاحقاً؛ إذا رُحّل بالفعل سيظهر السند.', 'Cancellation prevents late posting; if it already posted, the receipt will be shown.'),
  posted('تم قبض الدين وترحيل السند', 'Debt received and posted'),
  reversed('السند معكوس. لا تعِد القبض تلقائياً.', 'Voucher reversed. Do not collect again automatically.'),
  cancelled('تم إلغاء الطلب دون ترحيل.', 'Request cancelled without posting.'),
  acknowledge('تمت المراجعة', 'Acknowledge'),
  recovery('استرجاع سند قبض', 'Recover collection receipt'),
  openShift('افتح وردية للقبض الجديد. يمكن استرجاع طلب محفوظ هنا.', 'Open a shift for new collections. A saved request can be recovered here.'),
  scopeError('تعذر تحميل الطلب أو تغيّر نطاق الصلاحية. تحقق من الفرع السابق والاتصال.', 'Could not load the request or scope changed. Check the original branch and connection.'),
  request('رقم الطلب', 'Request ID'),
  voucher('سند قبض', 'Collection voucher'),
  printFailure('فشلت الطباعة. السند المرحّل محفوظ؛ أعد الطباعة فقط.', 'Printing failed. The posted voucher is saved; retry printing only.');

  const PosCollectionKeys(this.ar, this.en);
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'posCollection.$name';
}
