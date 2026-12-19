# A2 — S04 الفروع والمستودعات

## ما أُضيف
- Feature مستقلة باسم org بطبقات domain/data/presentation وDI ومسار محمي.
- قراءة الفروع والمستودعات عبر PostgREST مع Pagination خادمي 25 صفاً، بحث debounce 300ms، وترتيب خادمي ثابت.
- إنشاء فرع ومستودع، وتفعيل/تعطيل الفرع والمستودع.
- route محمي بـorg.manage؛ RLS يبقى حد التفويض الفعلي.
- CENTRAL لا يُعرض إلا إذا سمحت لقطة get_my_access بصلاحية warehouse.central.access، ويُرسل branch_id=null.
- RETURNS وDAMAGED يُرسلان دائماً is_sellable=false.
- تظهر توصية إنشاء DAMAGED بجانب كل فرع.

## حدود التنفيذ والتحقق
- لا REST/JWT/RLS حي؛ DATA_MODEL.md لقطة 2026-12-02 فقط.
- لا SQL أو migrations أو packages أو workflow.
- S04-AC3 غير مكتمل كمعالج: التوصية مرئية لكن لا توجد خطوة إنشاء DAMAGED مرتبطة مباشرة بالفرع.
- المستودعات في تبويب مستقل وليست شجرة متداخلة تحت الفرع.
- لا تحرير الاسم/العنوان/الهاتف بعد الإنشاء؛ التنفيذ يغطي إنشاء وتعطيل/تفعيل.
