import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/products/details/images/presentation/sections/product_blocks.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/presentation/sections/product_blocks.dart';
import '../../../../../helpers/localized_app.dart';
import '../../../../../helpers/screen_matrix.dart';

void main() {
  for (final locale in const [Locale('en'), Locale('ar')]) {
    for (final width in const [390.0, 768.0, 1366.0]) {
      for (final direction in [TextDirection.ltr, TextDirection.rtl]) {
        for (final dark in [false, true]) {
          testWidgets(
            'image and review placeholders fit width=$width locale=$locale direction=$direction dark=$dark',
            (tester) async {
              useTranslations(locale);
              await pumpScreenMatrix(
                tester,
                width: width,
                direction: direction,
                dark: dark,
                home: const Scaffold(
                  body: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [ImagesBlock(), ReviewBlock()],
                    ),
                  ),
                ),
              );

              expect(find.byType(ImagesBlock), findsOneWidget);
              expect(find.byType(ReviewBlock), findsOneWidget);
              expect(tester.takeException(), isNull);
            },
          );
        }
      }
    }
  }
}
