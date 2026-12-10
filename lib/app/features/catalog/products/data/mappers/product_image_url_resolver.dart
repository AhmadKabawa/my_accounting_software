import 'package:accounting_software/app/core/foundation/config/app_config.dart';

/// Resolves safe public product-image URLs from storage paths or absolute URLs.
abstract final class ProductImageUrlResolver {
  static String? resolve(Object? raw) {
    final value = raw is String ? raw.trim() : null;
    if (value == null || value.isEmpty) return null;

    final parsed = Uri.tryParse(value);
    if (parsed != null && parsed.hasScheme) {
      if ((parsed.scheme == 'https' || parsed.scheme == 'http') &&
          parsed.hasAuthority) {
        return value;
      }
      return null;
    }

    const marker = '/storage/v1/object/public/product-images/';
    final path = value.startsWith(marker) ? value.substring(marker.length) : value;
    final segments = path.split('/');
    if (segments.length < 2 ||
        segments.any(
          (segment) =>
              segment.isEmpty || segment == '.' || segment == '..',
        )) {
      return null;
    }

    final encoded = segments.map(Uri.encodeComponent).join('/');
    return Uri.parse(AppConfig.baseUrl)
        .resolve('/storage/v1/object/public/product-images/$encoded')
        .toString();
  }
}
