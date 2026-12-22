import 'dart:typed_data';

import 'package:accounting_software/app/core/foundation/types/api_result.dart';

abstract interface class PrintAssetRepository {
  Future<ApiResult<List<String>>> list();
  Future<ApiResult<String>> upload({
    required String name,
    required Uint8List bytes,
  });
}
