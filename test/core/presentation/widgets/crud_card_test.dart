import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_card.dart';
import '../../../helpers/localized_app.dart';
import '../../../helpers/test_key.dart';

const _label = TestKey('test.crudCard.sku');

void main() {
  setUp(() => useTranslations(const Locale('en')));

  testWidgets('applies an explicit subtitle direction in RTL layouts', (tester) async {\n    await tester.pumpWidget(\n      buildTestApp(\n        direction: TextDirection.rtl,\n        home: Scaffold(\n          body: CrudCard(\n            title: 'EU',\n            subtitle: 'EU-42',\n            subtitleDirection: TextDirection.ltr,\n          ),\n        ),\n      ),\n    );\n\n    final subtitle = find.text('EU-42');\n    expect(subtitle, findsOneWidget);\n    expect(\n      tester.widget<Directionality>(\n        find.ancestor(of: subtitle, matching: find.byType(Directionality)).first,\n      ).textDirection,\n      TextDirection.ltr,\n    );\n  });\n\n  testWidgets('renders title, subtitle, image, status and metadata', (
    tester,
  ) async {
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: CrudCard(
            title: 'Nike',
            subtitle: 'Sportswear',
            image: const Icon(Icons.image),
            status: const Text('Active'),
            info: const [CrudCardInfo(label: _label, value: 'NK-01')],
          ),
        ),
      ),
    );

    expect(find.text('Nike'), findsOneWidget);
    expect(find.text('Sportswear'), findsOneWidget);
    expect(find.text('Active'), findsOneWidget);
    expect(find.text('test.crudCard.sku: NK-01'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
