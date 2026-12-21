# نشر Flutter Web على Cloudflare Pages

استخدم الفرع `feat/costs-crud-screens` من مستودع GitHub. يثبت [أمر البناء](../../scripts/build-cloudflare-pages.sh) إصدار Flutter المطابق لـCI، ويُخرج ملفات الموقع إلى `build/web`. يبدأ النشر عندما يصل commit إعداد النشر إلى GitHub.

## رابط معاينة من المشروع الحالي

إذا كانت نسخة `main` مستخدمة، افتح مشروع Pages الحالي ثم **Settings → Build → Branch control**. اترك `main` في **Production branch**، واختر **Custom branches** ضمن إعداد المعاينات وأضف `feat/costs-crud-screens` إلى الفروع المسموح بها. استخدم رابط الفرع الذي يظهر في **Deployments** لفتح آخر نسخة من هذا الفرع.

إعدادات أمر البناء ومجلد المخرجات تطبق على المشروع كله. إذا كانت نسخة `main` تعتمد أمر بناء مختلفًا، أنشئ مشروع Pages مستقلًا للفرع كي يحتفظ كل مشروع بإعداداته.

## مشروع Pages مستقل برابط ثابت

من **Workers & Pages** اختر إنشاء تطبيق من نوع **Pages** ثم **Connect to Git**. اختر المستودع نفسه من حساب Cloudflare الذي يحتوي مشروع `main`، واستخدم اسمًا مثل `vaude-erp-staging`. اربط المشروع الجديد مباشرة بالفرع الحالي.

| الحقل | القيمة |
|---|---|
| Production branch | `feat/costs-crud-screens` |
| Framework preset | None |
| Root directory | جذر المستودع |
| Build command | `bash scripts/build-cloudflare-pages.sh` |
| Build output directory | `build/web` |

في المشروع المستقل، يشير **Production branch** إلى ما يُعرض على رابط هذا المشروع فقط. اختر **None** للمعاينات في **Branch control** إذا أردت حصر البناء في الفرع المختار. إذا أردت لاحقًا فصل توقيت النشر عن كل push، أنشئ فرعًا مثل `deploy/cloudflare-staging` من الفرع الحالي، وادفعه إلى GitHub واختره كفرع النشر. ستنشر تحديثات ذلك الفرع حسب وقت دفعها إليه.

## متغيرات البناء

أضف المتغيرات في إعدادات Pages الخاصة بالبيئة المعنية. اختر **Preview** للمشروع الحالي و**Production** للمشروع المستقل.

| المتغير | القيمة |
|---|---|
| `SUPABASE_URL` | رابط مشروع Supabase للبيئة المطلوبة |
| `SUPABASE_ANON_KEY` | مفتاح Supabase العام `anon` |
| `GOOGLE_CLIENT_ID` | معرف OAuth من نوع Web application |
| `LOGIN_EMAIL_DOMAIN` | اختياري، الافتراضي `store.local` |

تظهر هذه القيم في تطبيق المتصفح بعد البناء. استخدم مفتاح `anon` العام فقط، وأبقِ مفاتيح `service_role` ومفاتيح الخادم خارج بناء الويب. اضبط **Authorized JavaScript origins** لعميل Google على أصل رابط Pages المستخدم، شاملاً `https://` ومن دون مسار. للمعاينة استخدم رابط الفرع الثابت الذي يظهر في Pages.

بعد أول نشر، تحقّق من أن **Deployments** يعرض الفرع ومعرّف commit المتوقعين، وأن الموقع وتسجيل الدخول يعملان من رابط Pages المقصود.

المراجع الرسمية [ربط Pages بـGit](https://developers.cloudflare.com/pages/get-started/git-integration/) و[التحكم بفروع النشر](https://developers.cloudflare.com/pages/configuration/branch-build-controls/) و[روابط المعاينة](https://developers.cloudflare.com/pages/configuration/preview-deployments/) و[إعداد عميل Google Web](https://developers.google.com/identity/oauth2/web/guides/get-google-api-clientid).
