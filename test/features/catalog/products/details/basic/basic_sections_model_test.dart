import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/data/models/basic_sections_model.dart';

void main() {
  test('maps embedded header names, categories, genders and lock counts', () {
    final data = BasicSectionsModel.fromJson({
      'id': 91,
      'name': 'Training shirt',
      'slug': 'training-shirt',
      'model_code': 'TS-01',
      'description': 'Training',
      'authenticity_status': 'original',
      'product_type_id': 4,
      'brand_id': 7,
      'origin_country_id': 3,
      'product_types': {'name': 'Shirt'},
      'brands': {'name': 'VAUDE', 'slug': 'vaude'},
      'countries': {'name': 'Germany'},
      'product_categories': [
        {
          'category_id': 11,
          'is_primary': true,
          'categories': {'id': 11, 'name': 'Clothing', 'parent_id': null},
        },
        {
          'category_id': 12,
          'is_primary': false,
          'categories': {'id': 12, 'name': 'Shirts', 'parent_id': 11},
        },
      ],
      'product_genders': [
        {
          'gender_id': 21,
          'genders': {'id': 21, 'name': 'Men'},
        },
      ],
      'product_variants': [
        {'count': 1},
      ],
      'product_attribute_values': [
        {'count': 0},
      ],
      'product_option_values': [
        {'count': 2},
      ],
    });

    expect(data.productTypeName, 'Shirt');
    expect(data.brandName, 'VAUDE');
    expect(data.brandSlug, 'vaude');
    expect(data.originCountryName, 'Germany');
    expect(data.categories.map((item) => item.name), ['Clothing', 'Shirts']);
    expect(data.categories.last.parentId, 11);
    expect(data.genders.single.name, 'Men');
    expect(data.primaryCategoryId, 11);
    expect(data.isProductTypeLocked, isTrue);
  });
}
