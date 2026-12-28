# فهرس VAUDE ERP

ابدأ بـ [AGENTS.md](../AGENTS.md). لا تقرأ الأدلة كلها؛ اختر المرجع الخاص بالمهمة. قاعدة البيانات هي مصدر الحقيقة للبيانات والعقود.

| المسار | الحالة والغرض |
|---|---|
| [architecture/](architecture/) | حي: الحدود والهندسة وCore والترجمة والأمان و[ADR](architecture/ADR/). |
| [ui/](ui/) | حي: شجرة الأنواع، الوصفات، العقود والسجلات والبوابات و[التحقق البصري](ui/visual_verification.md) و[التحقق بحسب القدرات](ui/verification_by_capability.md). |
| [core/](core/) | حي: سجل تغييرات Core. |
| [backend/](backend/) | حي: نموذج البيانات وعقود Supabase والطلبات والهجرات (لا تُطبّق دون إذن). |
| [product/](product/) | حي: نطاق V1/V2 والسيناريوهات والشاشات والاعتماديات. |
| [design/](design/) | حي: منهجية التصميم ومواصفات الشاشات وخططها و[قائمة اكتشاف تجربة الشاشة](design/SCREEN_UX_DISCOVERY_CHECKLIST.md) و[سياسة المهارات الخارجية](design/EXTERNAL_SKILLS_POLICY.md). [CAT-02](design/specs/CAT-02_product_details.md) مرجع واجهة المنتج الوحيد. |
| [decisions/](decisions/) | حي: سجلات القرارات الخاصة بالأعمال. |
| [implementation/](implementation/) | مرجع عند الحاجة: عقود التنفيذ والمهام غير المحسومة. |
| [pricing/](pricing/) | حي: قواعد تسعير V2. |
| [testing/](testing/) | مرجع عند الحاجة: التحقق اليدوي والمعالجات الاختبارية. |
| [audits/](audits/) | تدقيقات مؤرخة؛ ليست قواعد تنفيذ، تُقرأ فقط عند طلب تدقيق. لفرع إصلاح أساس التطوير: [الخطة](audits/DEVELOPMENT_FOUNDATION_PLAN.md) و[سجل الحالة](audits/DEVELOPMENT_FOUNDATION_STATUS.md). |
| [archive/](archive/) | تاريخ فقط؛ لا قراءة أو اعتماد إلا بطلب صريح. |
| [OPEN_DECISIONS.md](OPEN_DECISIONS.md) | حي: سجل النقاط المفتوحة والمؤجلة. |

للسلطة بين مراجع الهندسة اتبع [ADR-0001](architecture/ADR/0001-core-boundaries-and-documentation-authority.md). لقرارات CAT-02 راجع [سجلها](decisions/CAT-02_decisions_log.md). لتغييرات البيانات اتبع [DATA_MODEL](backend/DATA_MODEL.md) وسجل التطويرات فيه. لا تنسخ قاعدة بين الوثائق.
