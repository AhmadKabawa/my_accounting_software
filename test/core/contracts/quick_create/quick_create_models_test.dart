import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/contracts/quick_create/quick_create_models.dart';
import 'package:accounting_software/app/core/contracts/quick_create/quick_create_specs.dart';

void main() {
  test(
    'draft and result copy extras, expose immutable maps and include props',
    () {
      final source = <String, Object?>{'parentId': 12};
      final draft = QuickCreateDraft(name: 'Child', extras: source);
      source['parentId'] = 99;

      expect(draft.extras['parentId'], 12);
      expect(() => draft.extras['parentId'] = 20, throwsUnsupportedError);
      expect(draft, QuickCreateDraft(name: 'Child', extras: {'parentId': 12}));

      final result = QuickCreateResult(
        id: 2,
        name: 'Child',
        extras: {'parentId': 12},
      );
      expect(result.props, contains(result.extras));
      expect(() => result.extras.clear(), throwsUnsupportedError);
    },
  );

  test('central product type spec declares its labels and no extra fields', () {
    expect(QuickCreateSpecs.productType.key, 'productType');
    expect(QuickCreateSpecs.productType.extraFields, isEmpty);
  });
}
