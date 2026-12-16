/// Output media supported by the barcode label workflow.
enum BarcodeLabelMedia { label, a4, roll }

/// Guardrails for user-requested label batches.
abstract final class BarcodeLabelLimits {
  static const int maxCopiesPerLabel = 50;
  static const int maxTotalLabels = 500;
  static const double defaultWidthMm = 50;
  static const double defaultHeightMm = 30;
  static const double svgWidth = 360;
  static const double svgHeight = 110;
}
