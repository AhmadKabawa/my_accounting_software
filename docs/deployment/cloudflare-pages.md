# نشر Flutter Web على Cloudflare Pages

فرع الإنتاج المعتمد لهذا المشروع هو `main`. اربط مشروع Cloudflare Pages بمستودع GitHub واجعل **Production branch** هو `main`. كل تحديث يصل إلى `main` سيؤدي إلى بناء نسخة الإنتاج ونشرها تلقائياً وفق إعدادات Pages.

يُثبت [أمر البناء](../../scripts/build-cloudflare-pages.sh) إصدار Flutter المطابق لـCI، ويُخرج ملفات الموقع إلى `build/web`.

## إعداد Cloudflare Pages

من **Workers & Pages** افتح مشروع Pages المرتبط بالمستودع، ثم اضبط:

| الحقل | القيمة |
|---|---|
| Production branch | `main` |
| Framework preset | None |
| Root directory | جذر المستودع |
| Build command | `bash scripts/build-cloudflare-pages.sh` |
| Build output directory | `build/web` |

فعّل معاينات الفروع غير الإنتاجية عند الحاجة لمراجعة Pull Requests. لا تستخدم فرع ميزات قديم كفرع إنتاج بديل؛ تُدمج التغييرات أولاً في `main` بعد اجتياز الفحوصات.

## متغيرات البناء

أضف المتغيرات في إعدادات Pages لبيئة **Production**، وأضف قيماً منفصلة لبيئة **Preview** إذا كانت المعاينات مفعّلة.

| المتغير | القيمة |
|---|---|
| `SUPABASE_URL` | رابط مشروع Supabase للبيئة المطلوبة |
| `SUPABASE_ANON_KEY` | مفتاح Supabase العام `anon` |
| `GOOGLE_CLIENT_ID` | معرف OAuth من نوع Web application عند تفعيل Google Sign-In |
| `LOGIN_EMAIL_DOMAIN` | اختياري، الافتراضي `store.local` |

تظهر هذه القيم المخصصة للعميل في تطبيق المتصفح بعد البناء؛ لا تضع أسرار الخادم فيها. استخدم مفتاح `anon` العام فقط، وأبقِ مفاتيح `service_role` ومفاتيح الخادم خارج بناء الويب. اضبط **Authorized JavaScript origins** لعميل Google على أصل رابط Pages المستخدم، شاملاً `https://` ومن دون مسار.

## أعلام تجربة المنتج

يمرر سكربت البناء الأعلام الأربعة إلى Flutter. تكون جميعها `true` افتراضياً على فروع Pages غير `main`، و`false` على `main` أو عند عدم تعيين `CF_PAGES_BRANCH`. تتقدم قيمة متغير البيئة الصريحة على القيمة الافتراضية.

| العلم | ما يتحكم فيه |
|---|---|
| `PRODUCT_WORK_PANEL` | نقاط الدخول إلى لوحة عمل المنتج |
| `PRODUCT_WORK_PANEL_ALL_ROLES` | إتاحة نقاط الدخول للأدوار الأخرى مع تطبيق صلاحيات كل وحدة |
| `PRODUCT_ROLLUPS` | التجميعات وسطور المنتج |
| `PRODUCT_ACTIVITY` | سجل أنشطة المنتج |

لتشغيل تطبيق الويب محلياً بأعلام المعاينة، أضف الأعلام إلى إعدادات اتصالك المحلية:

```bash
flutter run -d chrome \
  --dart-define=PRODUCT_WORK_PANEL=true \
  --dart-define=PRODUCT_WORK_PANEL_ALL_ROLES=true \
  --dart-define=PRODUCT_ROLLUPS=true \
  --dart-define=PRODUCT_ACTIVITY=true
```

## التحقق بعد النشر

بعد كل نشر إنتاجي، تحقق من أن **Deployments** يعرض الفرع `main` ومعرّف commit المتوقعين، ثم اختبر فتح الموقع وتسجيل الدخول والاتصال بـSupabase والتنقل بين الصفحات. لا تعتبر النشر ناجحاً لمجرد اكتمال البناء؛ يجب التأكد من عمل النسخة المنشورة فعلياً.

قبل اعتماد إصدار إنتاجي، يجب أن تنجح فحوصات GitHub Actions على `main`. احتفظ بإمكانية الرجوع إلى نشر سابق من سجل **Deployments** في Cloudflare Pages.

المراجع الرسمية: [ربط Pages بـGit](https://developers.cloudflare.com/pages/get-started/git-integration/)، [التحكم بفروع النشر](https://developers.cloudflare.com/pages/configuration/branch-build-controls/)، [روابط المعاينة](https://developers.cloudflare.com/pages/configuration/preview-deployments/)، [إعداد عميل Google Web](https://developers.google.com/identity/oauth2/web/guides/get-google-api-clientid).
