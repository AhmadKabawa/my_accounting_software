/// Output media supported by the barcode label workflow.\nenum BarcodeLabelMedia { label, a4, roll }\n\n/// Guardrails for user-requested label batches.
abstract final class BarcodeLabelLimits {
  static const int maxCopiesPerLabel = 50;
  static const int maxTotalLabels = 500;

  /// Default assumption; validate physical dimensions on the target printer.
  static const double defaultWidthMm = 50;
  static const double defaultHeightMm = 30;
  static const double svgWidth = 360;
  static const double svgHeight = 110;
}
