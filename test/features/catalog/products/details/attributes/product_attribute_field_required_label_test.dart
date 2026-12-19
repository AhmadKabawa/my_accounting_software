import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/products/details/attributes/data/datasources/product_attributes_remote_data_source_impl.dart';
import 'package:accounting_software/app/features/catalog/products/details/attributes/data/repositories/product_attributes_repository_impl.dart';
import 'package:accounting_software/app/features/catalog/products/details/attributes/domain/entities/product_attributes_data.dart';
import 'package:accounting_software/app/features/catalog/products/details/attributes/presentation/cubit/product_attributes_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/attributes/presentation/sections/product_attribute_field.dart';
import '../../../support/fake_catalog_api_client.dart';
import '../../../../../helpers/localized_app.dart';

void main() {
  testWidgets('required attribute label and unit suffix render separately', (
    tester,
  ) async {
    useTranslations(const Locale('en'));
    final section = ProductAttributesSection(
      productId: 91,
      repository: ProductAttributesRepositoryImpl(
        ProductAttributesRemoteDataSourceImpl(FakeCatalogApiClient()),
      ),
    );
    final controller = TextEditingController();
    final focusNode = FocusNode();
    addTearDown(controller.dispose);
    addTearDown(focusNode.dispose);

    await tester.pumpWidget(
      buildTestApp(
        direction: TextDirection.ltr,
        home: Scaffold(
          body: ProductAttributeField(
            section: section,
            definition: const AttributeDefinition(
              id: 1,
              name: 'Weight',
              code: 'weight',
              dataType: 'number',
              isRequired: true,
              optionSetId: null,
              unitLabel: 'kg',
            ),
            controller: controller,
            focusNode: focusNode,
            readOnly: false,
          ),
        ),
      ),
    );

    expect(find.text('Weight *'), findsOneWidget);
    expect(find.text('kg'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
