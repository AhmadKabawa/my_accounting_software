import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/option_sets/domain/entity/option_set.dart';

void main() {
  OptionSet optionSet({required int? optionCount, required int? usageCount}) =>
      OptionSet(
        id: 1,
        name: 'Size',
        code: 'SIZE',
        selectionType: OptionSelectionType.single,
        isActive: true,
        options: const [],
        optionCount: optionCount,
        usageCount: usageCount,
      );

  test(
    'option set deletion fails closed when any relationship count is unknown',
    () {
      expect(optionSet(optionCount: 0, usageCount: 0).canDelete, isTrue);
      expect(optionSet(optionCount: 2, usageCount: 0).canDelete, isFalse);
      expect(optionSet(optionCount: 0, usageCount: 1).canDelete, isFalse);
      expect(optionSet(optionCount: 0, usageCount: null).canDelete, isFalse);
      expect(optionSet(optionCount: null, usageCount: 0).canDelete, isFalse);
    },
  );
}
