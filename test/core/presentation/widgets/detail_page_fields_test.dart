import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import '../../../helpers/localized_app.dart';

void main() {
  for (final width in [360.0, 1200.0]) {
    testWidgets('detail template groups fields and aside at $width', (
      tester,
    ) async {
      useTranslations(const Locale('en'));
      setScreenSize(tester, Size(width, 800));
      await tester.pumpWidget(
        buildTestApp(
          direction: TextDirection.ltr,
          home: const Scaffold(
            body: DetailPageTemplate(
              titleKey: CommonKeys.confirm,
              detailHeader: AppDetailHeader(
                titleKey: CommonKeys.confirm,
                amount: Text('Amount'),
                status: Text('Status'),
              ),
              sections: [
                AppPageSection(
                  children: [
                    AppDetailFields(
                      fields: [
                        AppDetailField(CommonKeys.save, Text('First')),
                        AppDetailField(CommonKeys.cancel, Text('Second')),
                      ],
                    ),
                  ],
                ),
              ],
              sideSections: [
                AppPageSection(children: [Text('Attachments and events')]),
              ],
            ),
          ),
        ),
      );
      final first = tester.getTopLeft(find.text('First'));
      final second = tester.getTopLeft(find.text('Second'));
      final aside = tester.getTopLeft(find.text('Attachments and events'));
      if (width == 1200) {
        expect(first.dy, second.dy);
        expect(aside.dx, greaterThan(second.dx));
      } else {
        expect(second.dy, greaterThan(first.dy));
        expect(aside.dy, greaterThan(second.dy));
      }
      expect(find.text('Amount'), findsOneWidget);
      expect(find.text('Status'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
