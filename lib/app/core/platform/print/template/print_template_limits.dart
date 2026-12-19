/// Single source of bounds for untrusted template documents.
abstract final class PrintTemplateLimits {
  static const int maxElements = 80;
  static const int maxTextLength = 500;
  static const int maxNameLength = 100;
  static const int maxIdLength = 128;
  static const int maxFieldIdLength = 128;
  static const int maxDecodeLength = 262144;
  static const int maxEnumNameLength = 32;
  static const int maxElementTypeLength = 16;
  static const int minFontSizePt = 1;
  static const int maxFontSizePt = 200;
  static const double maxDimensionMm = 1000;
  static const double minDimensionMm = 1;
  static const int maxSchemaVersion = 2;
  static const int currentSchemaVersion = 2;
  static const int maxImageAssetPathLength = 512;
  static const int maxImageBytes = 2 * 1024 * 1024;
  static const int maxImageDimensionPx = 4096;
  static const int maxImagePixels = 4 * 1024 * 1024;
  static const int maxImageAssetsPerTemplate = 8;
  static const int maxTemplateImagePixels = 8 * 1024 * 1024;
}
