# Date-only values and picker (2026-11-28) — دليل Core

[العودة إلى الفهرس](../CORE_USAGE.md)

## Date-only values and picker (2026-11-28)
- For a date without a time, use `DateOnly` to serialize/parse `yyyy-MM-dd` without UTC offsets.
- For a timestamp instant, use `SyriaTime.toWallClock` from `foundation/date/syria_time.dart` for the fixed Syria UTC+03:00 wall-clock fields in a UTC container (not a UTC instant). Combine with `DateOnly.toApiString` for local calendar-day filters. `AppDateFormatter.toSyria` and `syriaOffset` remain compatible presentation APIs. Do not shift a date-only value again.
- For UI selection, use `AppDatePickerField`; do not call `showDatePicker` directly from feature code.
- For optional start/end values, use `AppValidator.validateDateRange(start: ..., end: ...)` and the approved blocking rule when the end precedes the start.


For transparent product/catalog imagery, use `Theme.of(context).extension<AppSaasColors>()?.imageSurface` (with a theme-surface fallback) and `context.ui.theme.colors.outlineVariant`; do not hardcode white or border colors in a feature.

## AppMatrixEditor (شبكة التقاطع)

```dart
final controller = MatrixController(
  rows: [for (final c in colors) MatrixAxisItem(id: c.id, label: c.name, data: c)],
  columns: [for (final s in sizes) MatrixAxisItem(id: s.id, label: s.name)],
  layers: const [
    MatrixLayer(id: 'price', labelKey: ProductKeys.price, kind: MatrixValueKind.money),
    MatrixLayer(id: 'qty', labelKey: ProductKeys.qty, kind: MatrixValueKind.integer),
    MatrixLayer(
      id: 'barcode',
      labelKey: ProductKeys.barcode,
      kind: MatrixValueKind.digits,
      unique: true,
      autoOnSave: true, // يولّده الـ backend عند الحفظ
    ),
    MatrixLayer(
      id: 'factory',
      labelKey: ProductKeys.factoryBarcode,
      kind: MatrixValueKind.digits,
      unique: true,
      scannable: true,
    ),
  ],
);

AppMatrixEditor(
  controller: controller,
  rowHeaderBuilder: (context, item) => AppColorSwatch(/* من item.data */),
);

// عند الحفظ: controller.valuesOf('price') و stateOf(key) ثم أرسلها.
// خلية auto بنص فارغ = «يولَّد عند الحفظ» (isPendingAuto).
```

- المالك ينشئ الـ controller ويتخلص منه (`dispose`) ويستمع إليه للحفظ.
- `locked` لخلية مستخدمة في عمليات سابقة: تبقى قيمها قابلة للتعديل ولا تُعطَّل.
- `setExternalConflicts(layerId, values)` لتمرير باركودات موجودة في القاعدة فتُعلَّم الخلية.
- لا تُنسخ المنطق في الشاشة: كل التطبيق الجماعي عبر `controller.apply`.



## AppCollapsible

استخدم `AppCollapsible(header: ..., child: ..., initiallyExpanded: false)` عندما يحتاج قسم مشترك إلى الطي. المكوّن يملك حالة التوسيع واللمس وSemantics والفاصل، بينما تملك الميزة محتوى الرأس والطفل. لا تلفه داخل `ExpansionTile` أو تعِد بناء سلوكه محلياً. المكوّن لا يضيف Card؛ ضعه داخل `AppCard` أو الإطار المناسب.


## AppScanInput (keyboard-wedge barcode input)

Inject `ScanService` from Core DI and pass it to `AppScanInput`; do not import a platform adapter from a feature. The field submits on Enter, normalizes scanner input and emits a `ScanEvent`. A future camera adapter can enable the camera action by advertising `capabilities.camera`; it owns its permission and capture lifecycle. The current v1 adapter is keyboard-only.

```dart
AppScanInput(
  scanService: sl<ScanService>(),
  onScan: barcodeScanCubit.submit,
)
```

A future sales or purchase invoice can use the same widget and port without depending on the CAT-02 feature.
