@TestOn('browser')
library;

import 'package:flutter_test/flutter_test.dart';

import '../core/platform/print/print_brand_logo_test.dart' as brand_logo;
import '../core/platform/print/print_image_asset_loader_test.dart' as loader;
import '../features/print_templates/data/print_storage_asset_repository_test.dart'
    as upload;

void main() {
  group('Print image loader', loader.main);
  group('Print image upload', upload.main);
  group('Print brand logo', brand_logo.main);
}
