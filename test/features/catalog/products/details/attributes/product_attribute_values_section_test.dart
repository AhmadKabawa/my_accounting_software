import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/products/details/attributes/presentation/localization/attributes_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/attributes/presentation/sections/product_attribute_values_section.dart';
import '../../../support/fake_catalog_api_client.dart';

void main() {
  test(
    'attribute section validates required values and builds typed payload',
    () {
      final section = ProductAttributesSection(
        productId: 91,
        api: FakeCatalogApiClient(),
      );
      section.definitions = const [
        AttributeDefinition(
          id: 11,
          name: 'Size label',
          code: 'size_label',
          dataType: 'text',
          isRequired: true,
          optionSetId: null,
        ),
        AttributeDefinition(
          id: 12,
          name: 'Fit',
          code: 'fit',
          dataType: 'option',
          isRequired: false,
          optionSetId: 21,
        ),
      ];

      expect(
        section.validate().single.messageKey,
        ProductAttributesKeys.requiredValue,
      );

      section.update(11, 'Regular');
      section.update(12, 31);
      expect(section.validate(), isEmpty);
      expect(section.buildPayload(), {
        'attributes': [
          {'attribute_id': 11, 'value_text': 'Regular'},
          {'attribute_id': 12, 'option_id': 31},
        ],
        'option_values': [
          {'option_set_id': 21, 'option_id': 31, 'sort_order': 0},
        ],
      });
    },
  );
}
