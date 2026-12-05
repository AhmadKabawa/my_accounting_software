import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/contracts/quick_create/quick_create_specs.dart';
import 'package:accounting_software/app/localization/key_registry.dart';

void main() {
  test('every QuickCreateSpec localization key is registered in allKeys', () {
    final registeredKeys = allKeys.map((key) => key.key).toSet();

    for (final spec in QuickCreateSpecs.values) {
      final requiredKeys = <String>[
        spec.titleKey,
        spec.nameLabelKey,
        spec.codeLabelKey,
        for (final extraField in spec.extraFields) extraField.labelKey,
      ];

      for (final key in requiredKeys) {
        expect(
          registeredKeys.contains(key),
          isTrue,
          reason:
              'QuickCreateSpec "${spec.key}" references "$key", but it is '
              'missing from allKeys in lib/app/localization/key_registry.dart.',
        );
      }
    }

    expect(registeredKeys, contains('producttypes.nameLabel'));
    expect(registeredKeys, contains('producttypes.codeLabel'));
  });
}
