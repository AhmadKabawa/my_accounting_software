import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/countries/data/models/country_model.dart';

void main() {
  test('maps the countries table projection to a country model', () {
    final model = CountryModel.fromJson({
      'id': 81,
      'name': 'Japan',
      'code': 'JPN',
      'is_active': false,
    });

    expect(model.id, 81);
    expect(model.name, 'Japan');
    expect(model.code, 'JPN');
    expect(model.isActive, isFalse);
    expect(model.toEntity().code, 'JPN');
  });

  test('rejects invalid ids and missing required text fields', () {
    expect(
      () => CountryModel.fromJson({
        'id': 'not-an-id',
        'name': 'Japan',
        'code': 'JPN',
      }),
      throwsFormatException,
    );
    expect(
      () => CountryModel.fromJson({'id': 81, 'name': 'Japan'}),
      throwsFormatException,
    );
  });
}
