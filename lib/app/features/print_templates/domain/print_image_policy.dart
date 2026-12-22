import 'package:accounting_software/app/core/foundation/image/image_policy.dart';

const printImagePolicy = ImagePolicy(
  maxBytes: 20 * 1024 * 1024,
  allowedMimeTypes: {'image/png', 'image/jpeg', 'image/webp'},
);
