import 'package:accounting_software/app/core/foundation/config/app_config.dart';

abstract final class ProductImageUrlResolver {
  static const String bucket = 'product-images';

  static String? resolve(String? value) {
    final path = value?.trim();
    if (path == null || path.isEmpty) return null;
    final uri = Uri.tryParse(path);
    if (uri != null && uri.hasScheme) return uri.toString();
    final normalizedPath = path.startsWith('/') ? path.substring(1) : path;
    final encodedPath = normalizedPath
        .split('/')
        .map(Uri.encodeComponent)
        .join('/');
    return '${AppConfig.baseUrl}/storage/v1/object/public/$bucket/$encodedPath';
  }
}
