import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../../helpers/screen_matrix.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/error/mappers/exception_mapper.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/localization/keys/erp_error_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';

Failure map(String code, String? detail) =>
    ExceptionMapper.map(ApiException.erp(errorCode: code, details: detail));
void main() {
  test(
    'type lock is specific to ERP28, preserving missing-attribute and permission decisions',
    () {
      expect(
        map('ERP28', 'PRODUCT_TYPE_LOCKED').messageKey,
        ErrorKeys.productTypeLocked,
      );
      for (final detail in ['REQUIRED_ATTRIBUTES_MISSING', null]) {
        expect(
          map('ERP28', detail).messageKey,
          ErpErrorKeys.requiredAttributesMissing,
        );
      }
      expect(map('ERP16', 'PRODUCT_TYPE_LOCKED'), isA<PermissionFailure>());
    },
  );
  for (final width in [360.0, 600.0, 900.0, 1200.0]) {
    for (final rtl in [true, false]) {
      testWidgets('layout $width rtl=$rtl', (tester) async {
        await pumpScreenMatrix(
          tester,
          width: width,
          direction: rtl ? TextDirection.rtl : TextDirection.ltr,
          dark: rtl,
          home: Scaffold(
            body: SingleChildScrollView(
              child: InlineBanner(
                messageKey: map('ERP28', 'PRODUCT_TYPE_LOCKED').messageKey,
                variant: InlineBannerVariant.error,
              ),
            ),
          ),
        );
      });
    }
  }
}
