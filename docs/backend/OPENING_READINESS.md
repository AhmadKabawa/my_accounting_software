# عقد opening_readiness

يعيد `public.opening_readiness()` كائن JSONB عاماً على نطاق المؤسسة دون معاملات. أظهر كتالوج مشروع الاختبار `mgtkjmkaydqrugvhplci` أن الدالة `STABLE SECURITY DEFINER` بمسار بحث فارغ. `EXECUTE` ممنوح لـ`authenticated` و`service_role` ومحجوب عن `anon`. يتطلب جسم الدالة جلسة مستخدم مع `accounting.manage` أو `accounting.view`.

| المفتاح | النوع والدلالة |
|---|---|
| `require_cost_on_sale` | نص الإعداد العام، `N` افتراضياً. يدعم العميل `N` و`Y`. |
| `variants_total` | عدد صحيح لجميع المتغيرات بما فيها غير النشطة. |
| `variants_without_cost` | عدد المتغيرات بلا صف في `variant_costs`. |
| `variants_with_stock_without_cost` | عدد المتغيرات المميزة ذات مخزون موجب في مستودع واحد على الأقل وبلا صف تكلفة. |
| `financial_accounts_without_opening` | عدد الحسابات الفعّالة بلا حركة `OPENING`، بما فيها الحسابات الممكن افتتاحها بصفر. |
| `opening_stock_movements` | عدد حركات المخزون من نوع `OPENING` في جميع المستودعات. |

وجود سجل تكلفة يكفي للعدّاد. الجاهزية لا تحدد الحسابات الصفرية المعتمدة أو اكتمال الأطراف. غياب أي حقل أو نوع غير صالح يعني تعذّر التحقق. حقلا `is_ready` و`missing` اقتراح سابق في B-74. يقرأ البيع القيمة الفعالة للفرع، بينما الرد يعرض القيمة العامة. تبقى التغييرات على الإعدادات خارج هذا العقد.
