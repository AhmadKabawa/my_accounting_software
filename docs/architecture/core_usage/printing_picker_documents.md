# 15. الطباعة — دليل Core

[العودة إلى الفهرس](../CORE_USAGE.md)

## 15. الطباعة

كل مستند يطبعه التطبيق يطبّق عقد Core فقط؛ لا تستورد الميزة محولاً ملموساً. يسجل `initCoreDI()` خدمة `PrintService`، وتختار نقطة التركيب المحول. مثال لمستند فاتورة مستقبلي (المثال يوضح العقد ولا يعني أن ميزة الفواتير أو محول PDF موجودان):

```dart
import 'package:accounting_software/app/core/platform/print/print.dart';

class InvoiceDocument implements PrintableDocument {
  @override
  String get title => 'Invoice';

  @override
  PaperSpec get paper => const PaperSpec.a4();

  @override
  List<PrintFormat> get supportedFormats => const [PrintFormat.html];

  @override
  PrintPayload render(PrintFormat format) {
    if (format != PrintFormat.html) {
      throw UnsupportedError('Unsupported invoice format.');
    }
    return HtmlPrintPayload(renderInvoiceHtml());
  }
}

final result = await sl<PrintService>().print(
  PrintJob(document: invoiceDocument, copies: 1),
);
```

- `PrintJob.copies` عدد نسخ المستند؛ على المحول تطبيقه. `PrintCapabilities` يعلن الصيغ المتاحة، و`negotiateFormat` يختار أول صيغة مشتركة حسب تفضيل المستند.
- ملصقات الباركود في CAT-02 مستند Feature (`BarcodeLabelDocument`) يستخدم `buildLabelSheetHtml` العام. لا يخرج اسم/مفهوم كتالوج إلى Core.
- نقاط الامتداد: إضافة PDF لمحول Android، وصيغة حرارية/بروتوكول طابعة داخل adapter مستقل، ومستند فاتورة مستقل في Feature المستهلكة. لا تضف `PrintTarget` أو صيغاً غير مستعملة قبل وجود تنفيذ ومستهلك.
- الفقرة السابقة من توثيق أساس الطباعة؛ لا تستنتج منها قائمة المحولات الحالية. راجع [حالة الدمج](../../implementation/INTEGRATION_REMAINING.md) ومصدر `core/platform/print/` قبل اختيار المحول. التحقق المادي للطابعة وأحجام الملصقات ما زال منفصلاً عن CI.


## CAT-02 barcode label printing follow-up

- `PrintJob.copies` repeats the complete rendered document. It is not the per-label copy count.
- Barcode label copies are expanded by `BarcodeLabelDocument.copiesPerLabel` in label order (A,A,B,B), and the print job is dispatched with `copies: 1`.
- `PrintableLabel.caption` is an optional escaped, left-to-right human-readable caption rendered below the SVG barcode. Keep SVG barcode text disabled; the caption is the escaped text path.
- The HTML browser adapter uses the pure `repeatHtmlBody` helper only for whole-document copies. Physical printer layout and barcode readability remain unverified until tested on the target printer.
- Per-label counts are validated by `BarcodeLabelLimits`; the adapter must not multiply these counts again after the document has expanded them.


## اختيار كيان عام خارج CatalogLookupKind

استخدم `CoreEntityPickerField<T>` عندما تكون بيانات الاختيار مملوكة لميزة ولا تمثل أحد أنواع `CatalogLookupKind`:

```dart
CoreEntityPickerField<int>.fromSource(
  source: EntityPickerSource<int>(
    options: [
    for (final item in items)
      AppEntityOption<int>(
        value: item.id,
        label: item.name,
        isActive: item.isActive,
      ),
    ],
    onQueryChanged: (query, filters, sort, direction) => load(query),
  ),
  selected: selectedId == null ? const [] : [selectedId!],
  onChanged: (values) => onChanged(values.isEmpty ? null : values.first),
)
```

للاختيار المفرد اترك `selectionMode` على default؛ استخدم `LookupPickerField` أو `LookupSinglePickerField` داخل تفاصيل المنتج بدلاً من تجاوز قالب الميزة.


## V2 Intake B — document and allocation widgets

- `StatusStepper`: مرّر خطوات `StatusStep(label: AppKey, hasError: ...)` ومؤشر الحالة الحالي المشتق في Feature. لا تنفذ ترحيل المستند من الواجهة.
- `StickySummaryBar`: مرّر `StickySummaryItem(label: AppKey, value: Widget)` بقيم محسوبة في Feature؛ ضعه في `Scaffold.bottomNavigationBar` أو pinned sliver ليبقى ثابتاً. مرّر mismatch بعد التحقق في Feature.
- `BalanceStrip`: مرّر عنواني وقيمتي قبل/بعد؛ `BalanceChange` للعرض فقط ولا يحسب الفرق.
- `AllocationTable`: مرّر `AllocationTableRow` بتاريخ ومصدر وWidget للمتبقي ومحرر المبلغ. Core يرتب من الأقدم؛ تحقق العملة والحدود والتوزيع في Feature/Domain.
- `VariantMatrixEntry`: مرّر `MatrixController` مبنياً من محاور اللون/المقاس وطبقات القيم. استخدم bulk fill في `AppMatrixEditor` لنطاق all ثم row/column/cell؛ لا تنشئ MatrixController موازياً في Feature.

- VariantMatrixEntry: الخلايا غير المتاحة للمتغيرات لا يمكن إعادة تفعيلها من الواجهة (allowEnableDisabledCells=false)، مع اختبار عقد المكوّن المشترك.

اتبع [عقد مصادر المنتقي](../../ui/entity_picker.md) لتسجيل مصدر مشترك وصلاحياته؛ لا تنشئ مصدر بيانات آخر داخل Core.

## Read-only print image assets

- PrintStorageImageAssetResolver is registered after IApiClient in Core DI and is injected into the shared PrintTemplateRenderer when available.
- It performs GET-only reads from the public print-assets bucket. Safe path validation, encoded path segments, byte limits, image decoding/dimension checks, in-flight request coalescing and a bounded memory cache are enforced.
- The resolver deliberately exposes no upload, overwrite, delete, list or cleanup operation. A feature may validate a referenced image with isValid; it must not turn this read service into an asset-management API.
- If the network client is unavailable, renderer construction remains possible without a resolver; image-bearing documents then report unavailable assets instead of silently treating them as rendered.


## Continuous receipt roll (runtime templates)

For a receipt composed at runtime, use one record and a `PrintTemplate` with `kind: PrintTemplateKind.label`, `printerRole: PrinterRole.receipt`, the actual roll width, `heightMm: null` and no sheet grid. The shared renderer measures all visible elements at that width; PDF uses the result's physical height and serial printing uses the same raster. Use a text value with line breaks, not a list value (which joins values with slashes). Do not encode or persist this runtime-only template using the fixed-label template codec. Oversized receipts exceeding the renderer's bounded raster budget are blocking errors, not truncated prints. The usual serial printable-head-width guard remains in force. The physical scanner/printer validation remains separate from widget and renderer CI.

## Report exports

Use `PrintDocumentService.exportPdf` for a composed report and `encodeXlsxReport` for localized right-to-left or left-to-right spreadsheets. The XLSX adapter uses [excel_community 1.0.10](https://pub.dev/packages/excel_community/versions/1.0.10) (MIT) and encodes ordinary decimals as numeric cells and amounts above Excel's precision as exact text. Keep document numbers as text. Use `saveExportFile` for the resulting bytes. The feature owns the complete set of filtered rows, currency and scope recheck before saving.
