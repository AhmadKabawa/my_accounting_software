# Sales Portal · تقرير تسليم domain للفرونت

30 ديسمبر 2026.

## ما نُفذ
- `sales_portal/domain`: النماذج وثلاث واجهات مستودعات (catalog, cart, settings).
- `pos/domain`: `pos_portal_models.dart` و`pos_portal_repository.dart` لاستلام الكاشير.
- ملحق العقد لطلبات الفرونت.

## ما لم يُختبر
لم يُشغَّل `dart analyze` ولا `flutter test` ولا CI على هذه الملفات.
لا تنفيذ للمستودعات ولا migrations بعد.

## تغييرات تؤثر على الفرونت
راجع [ملحق العقد](../backend/SALES_PORTAL_CONTRACT_UI.md). أهمها `selectable`، و`p_audience` في الفلاتر، و`claimed_sale_uuid`.
