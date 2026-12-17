/// Single source of bounds for untrusted template documents.
abstract final class PrintTemplateLimits {
  static const int maxElements = 80;
  static const int maxTextLength = 500;
  static const int maxNameLength = 100;
  static const double maxDimensionMm = 1000;
  static const double minDimensionMm = 1;
  static const int maxSchemaVersion = 1;
  static const int currentSchemaVersion = 1;
}