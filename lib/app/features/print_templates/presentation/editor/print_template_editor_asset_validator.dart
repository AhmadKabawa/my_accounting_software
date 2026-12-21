import 'package:accounting_software/app/core/platform/print/print.dart';

/// Validates all referenced images before a template definition is persisted.
abstract final class PrintTemplateEditorAssetValidator {
  static Future<bool> validate(
    PrintTemplate template, {
    required PrintStorageImageAssetResolver? resolver,
  }) async {
    final paths = <String>{};
    final background = template.backgroundAssetPath;
    if (background != null) paths.add(background);

    void collect(PrintTemplateElement element) {
      switch (element) {
        case PrintImageElement(:final assetPath):
          paths.add(assetPath);
          break;
        case PrintTwoColumnRowElement(:final left, :final right):
          collect(left);
          collect(right);
          break;
        default:
          break;
      }
    }

    for (final element in template.elements) {
      collect(element);
    }
    if (paths.isEmpty) return true;
    if (resolver == null) return false;
    for (final path in paths) {
      if (!await resolver.isValid(path)) return false;
    }
    return true;
  }
}
