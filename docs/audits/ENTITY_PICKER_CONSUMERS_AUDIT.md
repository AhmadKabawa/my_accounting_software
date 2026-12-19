# تدقيق مستهلكي مكوّنات Entity / Lookup Picker

- الفرع: `docs/entity-picker-consumers-audit`
- الأساس: `vscode` عند `4ec08b05ffbcdb5c51fd744ddf7435f11d84b080`
- النطاق: تدقيق فقط؛ لا تغييرات كود، لا حذف ملفات، ولا migrations.
- الحالة: **PARTIAL / NOT_VERIFIED** — شجرة الملفات جرى تعدادها كاملة، لكن فحص محتوى كل ملف بحثاً عن كل الرموز المطلوبة لم يكتمل؛ لذلك لا تُعامل الأعداد أدناه كإحصاء نهائي ولا يُستنتج غياب مستهلك من عدم ظهوره في العينة.

## 1. منهجية التحقق وحدوده

تم جلب Git tree لـ`vscode` باستخدام `recursive=1`، وكانت `truncated=false`، وSHA الشجرة `4ec08b05ffbcdb5c51fd744ddf7435f11d84b080`. أحصى ذلك:

| المسار | ملفات |
|---|---:|
| `lib/app/` | 1,442 |
| `test/` | 394 |
| `docs/` | 177 |
| **المجموع** | **2,013** |

تمت قراءة ملفات Core ذات الصلة مباشرة، ومحوّلات lookup في تفاصيل المنتج، ومكوّنات picker القديمة المعروفة، وعدد من ملفات الاختبار والتوثيق. لم يتم جلب محتوى كل 2,013 ملفاً ومسحها نصياً؛ لذلك تبقى نتائج البحث الشامل عن كل الاستعلامات في `lib` و`test` و`docs` **NOT_VERIFIED**. لم يُستخدم GitHub Code Search كمرجع للإحصاء.

**تنبيه:** رقم السطر أدناه هو رقم السطر في ملف `vscode` وقت التدقيق. «مؤكد في الملفات المقروءة» لا يعني «كل المستهلكين في المستودع».

## 2. تصحيح معلومة المكوّنات القديمة المعروفة

المعلومة السابقة بأن الملفات الأربعة جميعها تستخدم `AppLookupPicker<CatalogLookup>` لا تطابق محتوى `vscode` الحالي:

| الملف | ما يستعمله فعلياً | الحالة |
|---|---|---|
| `lib/app/features/catalog/products/details/pickers/presentation/widgets/lookup_multi_picker.dart:39` | `AppLookupPicker<CatalogLookup>`، متعدد | ما زال يستعمله wrapper نفسه |
| `lib/app/features/catalog/products/details/pickers/presentation/widgets/lookup_single_picker.dart:30` | `AppLookupPicker<CatalogLookup>`، مفرد | ما زال يستعمله wrapper نفسه |
| `.../category_selection_picker.dart:77,90` | `AppChipSelect<int>` و`SearchableDropdown<CatalogLookup>` | **لا يستخدم** `AppLookupPicker` حالياً |
| `.../lookup_filter_bar.dart:39,54` | `AppChipSelect<bool>` و`SearchableDropdown<CatalogLookup>` | **لا يستخدم** `AppLookupPicker` حالياً |

الـwrappers الأولان موجودان في الشيفرة، واستخدامهما مثبت في `test/features/catalog/products/details/pickers/lookup_picker_widgets_test.dart:38,135`. لم يثبت فحص المحتوى الجزئي وجود مستهلك إنتاجي لهما خارج تعريفهما؛ ولا يجوز اعتبارهما غير مستعملين قبل مسح جميع ملفات `lib` و`test` و`docs`.

## 3. الاستخدامات التي أمكن إثباتها

### 3.1 قالب Entity Picker الحالي

| الملف والسطر | الـwidget | الكيان / الاختيار | مفرد أم متعدد | مصدر البيانات | Quick-add | التصنيف |
|---|---|---|---|---|---|---|
| `lib/app/features/catalog/products/details/shared/presentation/lookup_picker_field.dart:122,144-159` | `AppEntityPicker<int>` داخل `LookupPickerField` | `CatalogLookup` وفق `LookupFieldSpec.kind` | حسب `selectionMode` في spec | server-paged فقط عندما `spec.kind.isServerPaged`؛ وإلا lookup محمّل محلياً عبر Cubit | نعم، إذا كان للـspec `quickAddLabelKey` أو مرّر المستدعي callback، والحقل قابل للتحرير | **(أ) يستخدم القالب الآن** |
| `lib/app/features/catalog/products/details/shared/presentation/lookup_single_picker_field.dart:8-37` | `LookupSinglePickerField` ثم `LookupPickerField` | `CatalogLookup` | مفرد | نفس مصدر الـspec؛ ليس مصدر بيانات مستقلاً | مشروط بالـspec؛ يمكن تعطيله صراحة | **(أ) يستخدم القالب الآن** |
| `lib/app/features/catalog/products/details/shared/presentation/local_lookup_picker_field.dart:53,78-84` | `LocalLookupPickerField` ثم `LookupPickerField` | عناصر `CatalogLookup` مملوكة للميزة | حسب spec | محلي؛ `LookupPickerCubit.fromItems` | callback اختياري يمرره مالك الميزة | **(أ) يستخدم القالب الآن** |
| `lib/app/features/catalog/products/details/basic/presentation/sections/basic_categories_field.dart:87,129` | `LookupPickerField` و`LookupSinglePickerField` | التصنيفات وحقول تصنيف مرتبطة ببيانات الأساس | متعدد للتصنيفات، ومفرد للحقل الآخر | `LookupFieldSpecs`; التصنيفات server-paged حسب kind | يمرر quick-add للتصنيفات؛ ويمكن تعطيله في الحقل الآخر بإزالة label | **(أ) يستخدم القالب الآن** |
| `lib/app/features/catalog/products/details/basic/presentation/sections/basic_info_block.dart:121,130` | `LookupSinglePickerField` | حقلا lookup في معلومات المنتج الأساسية (تحدد هويتهما من spec في موضع الإنشاء) | مفرد | حسب نوع spec | حسب quick-add label في spec | **(أ) يستخدم القالب الآن** |
| `lib/app/features/catalog/products/details/colors/presentation/sections/product_color_reference_picker.dart:168,133-176` | `LocalLookupPickerField` | اللون المرجعي في تركيبة اللون | مفرد | محلي من `ProductColorsCubit.state.references` | نعم، مشروط بـ`canManage` ووجود launcher وصلاحية `QuickCreateKind.color` | **(أ) يستخدم القالب الآن** |
| `lib/app/features/catalog/products/details/sizes/presentation/sections/sizes_group_picker.dart:38,52` | `LookupSinglePickerField` مع `LookupPickerCubit.fromItems` | مجموعة مقاسات المنتج | مفرد | محلي من `widget.groups` | لا يوجد quick-add في هذا الاستعمال | **(أ) يستخدم القالب الآن** |

**ملاحظات عقدية:**
- `LookupPickerField` هو المستهلك المركزي لـ`AppEntityPicker`; ويحدد `onQueryChanged` فقط عندما `spec.kind.isServerPaged`.
- `CatalogLookupKind` في `lib/app/features/catalog/products/domain/entities/catalog_lookup.dart:3-132` يحتوي فعلياً `sizeGroups` و`sizes` و`units`، ويحدد server paging للـbrands والـcategories. لذلك أي توثيق سابق يقول إن `sizeGroups` غير معرّف أصبح قديماً بالنسبة إلى هذه الشجرة.
- `sizeSystems` ليس ضمن أنواع `CatalogLookupKind` التي قرأناها؛ لا تخلط بين مجموعة المقاسات ونظام المقاسات.

### 3.2 SearchableDropdown / AppSearchableDropdown

اسم الكلاس الفعلي في Core هو `SearchableDropdown<T>` داخل `lib/app/core/presentation/widgets/app_searchable_dropdown/searchable_dropdown.dart:22-90`؛ لم يظهر اسم كلاس `AppSearchableDropdown` في الملفات المقروءة.

| الملف والسطر | الـwidget | الكيان | الاختيار | المصدر | Quick-add | التصنيف |
|---|---|---|---|---|---|---|
| `lib/app/features/catalog/products/details/pickers/presentation/widgets/category_selection_picker.dart:90` | `SearchableDropdown<CatalogLookup>` | تصنيف رئيسي من نتائج التصنيفات | مفرد، مع اختيار متعدد منفصل عبر `AppChipSelect` | نتائج بحث يمررها المالك؛ `onQueryChanged` يرسل البحث للخارج | لا يظهر callback إضافة في هذا الموضع | **(ب) قابل للنقل، جهد مرتفع**؛ يلزم الحفاظ على multi-selection + primary category + retained selected models + مسارات الأب |
| `lib/app/features/catalog/products/details/pickers/presentation/widgets/lookup_filter_bar.dart:54` | `SearchableDropdown<CatalogLookup>` | تصنيف أب كمرشح | مفرد / filter | بحث خارجي عبر `onParentQueryChanged` | لا | **(ج) ليس حقلاً قابلاً للاستبدال مباشرة**؛ هذا عنصر filter داخل شريط مرشحات، وليس اختيار كيان في نموذج؛ يحتاج Filter UI أو adapter مخصص |
| `lib/app/features/catalog/attributes/presentation/widgets/attribute_editor_lookup_fields.dart:46` | `SearchableDropdown<AttributeUnitChoice>` | وحدة قياس الخاصية | مفرد | قائمة choices محمّلة بواسطة `AttributeLookupsCubit` عبر use case | لا | **(ب) قابل للنقل، جهد متوسط**؛ يتطلب adapter من `AttributeUnitChoice` إلى `AppEntityOption` ومصدر lookup مناسب؛ لا تفترض أن `CatalogLookupKind.units` يغطي حقول خصائص السمات دون مطابقة عقد البيانات |
| `lib/app/features/catalog/attributes/presentation/widgets/attribute_editor_lookup_fields.dart:113` | `SearchableDropdown<AttributeOptionSetChoice>` | مجموعة خيارات الخاصية | مفرد | قائمة choices محمّلة بواسطة `AttributeLookupsCubit` عبر use case | لا | **(ب) قابل للنقل، جهد متوسط/مرتفع**؛ نوع الاختيار خاص بالـattributes ويحتاج kind/adapter متوافقاً مع مصدر الـoption sets |
| `lib/app/features/catalog/product_types/presentation/dialogs/product_type_size_system_picker.dart:47` | `SearchableDropdown<SizeSystem>` | نظام المقاسات | مفرد، نتيجة dialog | استعلام مستقل `GetSizeSystemsUseCase` بحد `pageSize: 100` ثم قائمة dialog | لا | **(ج) لا يمكن نقله إلى قالب CatalogLookup الحالي مباشرة**؛ `SizeSystem` عقد domain مستقل ولا يظهر له `CatalogLookupKind` أو مسار search/page في هذا العقد؛ يمكن إنشاء adapter/contract منفصل إذا تقرر توحيده |

العدد المثبت هنا **5 مواضع إنشاء** عبر 4 ملفات إنتاجية؛ هذا حد أدنى وليس العدد النهائي للمكوّن.

### 3.3 AppChipSelect

| الملف والسطر | الاستخدام | نوع الاختيار | المصدر | Quick-add | التصنيف |
|---|---|---|---|---|---|
| `.../category_selection_picker.dart:77` | تحديد التصنيفات المختارة قبل اختيار primary | متعدد | محلي من الخيارات المعروفة/المحتفظ بها | لا | **(ج) لا يستبدل مباشرة بـEntity Picker**؛ عنصر chips قصير ومكمل لتجربة primary-category |
| `.../lookup_filter_bar.dart:39` | مرشح active-only | مفرد ثنائي عبر `Set<bool>` | محلي ثابت | لا | **(ج) ليس اختيار كيان**؛ enum/filter صغير، و`AppChipSelect` هو الشكل الملائم |

عدد مواضع الإنتاج المثبتة: **2 على الأقل**. لم يكتمل مسح كل المستهلكين.

### 3.4 AppDropdownMenu وDropdownButton الخام

- تعريف `AppDropdownMenu` و`AppDropdownItem` موجود في `lib/app/core/presentation/widgets/app_dropdown_menu/app_dropdown_menu.dart:14,66`. هذا menu anchored للأوامر/الفرز/العرض، وليس picker كيان بحد ذاته. **عدد مستهلكيه: NOT_VERIFIED** لأن جميع ملفات الشجرة لم تُمسح نصياً.
- استخدام `DropdownButton` و`DropdownButtonFormField` الخامين: **NOT_VERIFIED**. لم يكتمل مسح محتوى كل ملفات `lib` و`test` و`docs`، فلا يوجد أساس للقول إن عددها صفر.
- `CatalogEntityPickerField`: **NOT_VERIFIED**؛ لم يثبت وجوده أو غيابه من المستودع كله في الفحص الجزئي.

## 4. حالة الأسماء المطلوبة

| الاستعلام | النتيجة الحالية |
|---|---|
| `AppLookupPicker` | مثبت في wrapperين: `LookupMultiPicker` و`LookupSinglePicker`؛ عدد المستهلكين الإنتاجيين خارج wrapperين NOT_VERIFIED |
| `AppSearchableDropdown` | الاسم الفعلي المرصود هو `SearchableDropdown`; المسح الشامل للاسم الحرفي NOT_VERIFIED |
| `AppDropdownMenu` | تعريف Core مؤكد؛ المستهلكون NOT_VERIFIED |
| `AppChipSelect` | مستهلكان إنتاجيان مثبتان في الملفات المقروءة؛ العدد الكلي NOT_VERIFIED |
| `DropdownButton` / `DropdownButtonFormField` | NOT_VERIFIED |
| `AppEntityPicker` | استعمال مباشر واحد مؤكد داخل `LookupPickerField`; يوجد أيضاً اختبار Core مباشر؛ العدد الكلي في lib/test/docs NOT_VERIFIED |
| `CatalogEntityPickerField` | NOT_VERIFIED |
| `LookupPickerField` | adapter مركزي؛ مستعمل مباشرة في basic categories، وداخلياً من local/single adapters؛ العدد الكلي NOT_VERIFIED |
| `LookupSinglePickerField` | مستعمل في basic info وbasic categories وsizes group ضمن الملفات المقروءة؛ العدد الكلي NOT_VERIFIED |
| `LocalLookupPickerField` | مستعمل في ProductColorReferencePicker ضمن الملفات المقروءة؛ العدد الكلي NOT_VERIFIED |

## 5. عدد مستهلكي Core وإمكانية الحذف

| Core component | مستهلكون مثبتون من العينة | قابل للحذف؟ |
|---|---|---|
| `app_lookup_picker` | wrapperان يستدعيان `AppLookupPicker<CatalogLookup>`؛ اختبارا wrapper في `lookup_picker_widgets_test.dart`، واختبار Core مستقل | **لا تحذف الآن**. قد يصبح مرشحاً بعد فحص كل callsites وتأكيد عدم وجود مستهلك إنتاجي؛ العدد الإجمالي NOT_VERIFIED |
| `app_searchable_dropdown` | 5 مواضع إنتاجية مثبتة أعلاه، إضافة إلى اختبارات Core | **لا**؛ مستخدم فعلياً، وبعض الاستخدامات ليست lookup entities قابلة للاستبدال المباشر |
| `app_dropdown_menu` | تعريف Core فقط في العينة الحالية؛ لا إحصاء callsites موثوق | **NOT_VERIFIED**؛ لا تحذف حتى يكتمل البحث الشامل |

لا نعلن «لا مستهلكين» لأي مكوّن في هذا التقرير.

## 6. ترتيب الترحيل المقترح والأثر

1. **إكمال فحص الاستهلاك النصي الشامل أولاً (بوابة قبل أي حذف):** مسح جميع ملفات `lib/` و`test/` و`docs/` على SHA الأساس لكل الرموز الواردة في الطلب، مع تسجيل كل موضع وسطر. هذا يسد فجوة NOT_VERIFIED الحالية. لا تغييرات كود.
2. **توحيد المراجع الحالية عبر LookupPickerField:** الاستمرار في استخدام `LookupFieldSpecs` و`CatalogLookupKind`، وإضافة أي مستهلك lookup عادي متبقٍ إلى adapter المركزي بعد مطابقة عقد البيانات. الأثر المتوقع: مرتفع إيجابياً على الاتساق والصلاحيات وquick-add؛ مخاطرة منخفضة إذا بقيت semantics نفسها.
3. **مراجعة wrapperَي AppLookupPicker:** بعد إثبات callsites الإنتاجية، إما ترحيل المستهلكين إلى `LookupPickerField`/محلي عبر `LookupPickerCubit.fromItems` أو الإبقاء عليهما إذا كانا يقدمان سلوكاً لا يغطيه القالب. الأثر: منخفض إلى متوسط إذا كانا test-only، ومتوسط إذا وُجدت مستهلكات إنتاجية.
4. **ترحيل AttributeUnitPicker وAttributeOptionSetPicker:** adapter واضح من choices الخاصة بالـattributes، مع الحفاظ على inactive-current values والتحقق من required/locked. الأثر: متوسط؛ لا تربطهما بنوع catalog غير مطابق.
5. **قرار مستقل لنظام المقاسات:** لا تخلط `SizeSystem` مع `sizeGroups` أو `sizes`. إن كان توحيده مطلوباً، صمم عقداً/مصدر بيانات يطابق نظام المقاسات أولاً. الأثر: متوسط إلى مرتفع بسبب اختلاف domain والـquery flow.
6. **الإبقاء على AppChipSelect وAppDropdownMenu حيث يلائمان:** الأول لاختيارات قصيرة/مرشحات، والثاني لقوائم أوامر/فرز؛ لا تهاجرهما قسراً إلى entity picker. الأثر: لا تغيير مطلوب.
7. **الباركود الخام DropdownButton بعد المسح الشامل:** صنّف كل حالة حسب كونها كياناً أو enum/filter؛ رحّل الكيانات فقط. لا تقدير عدد أو جهد نهائي قبل إكمال المسح.

## 7. الخلاصة التنفيذية

- قالب `LookupPickerField` مع `LookupSinglePickerField` و`LocalLookupPickerField` هو مسار Entity Picker الحالي، ويغطي server-paged حسب kind، والمحلي عبر `fromItems`، وquick-add المشروط بالصلاحية.
- المعلومة القديمة عن أن `category_selection_picker.dart` و`lookup_filter_bar.dart` يستعملان `AppLookupPicker` غير صحيحة على SHA المدقق؛ كلاهما يستخدم `AppChipSelect` و`SearchableDropdown`.
- `LookupMultiPicker` و`LookupSinglePicker` ما زالا يغلّفان `AppLookupPicker`، لكن لا يمكن الحكم على كونهما orphan أو حذفهما قبل إتمام scan لجميع الملفات.
- أعداد مستهلكي Core وإحصاء raw Flutter dropdowns ووجود `CatalogEntityPickerField` تبقى **NOT_VERIFIED** حتى فحص محتوى الملفات الـ2,013 كاملة.

**قرار هذا الـPR:** توثيق تدقيق جزئي صريح مع فجوة بحث واضحة؛ لا تعديل كود ولا حذف ملفات. لا يُعد هذا التقرير شهادة اكتمال للمسح الشامل.
