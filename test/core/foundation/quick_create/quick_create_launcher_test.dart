import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/foundation/quick_create/quick_create_launcher.dart';

class _FakeQuickCreateLauncher implements QuickCreateLauncher {
  QuickCreateKind? lastKind;
  @override
  Future<int?> launch(QuickCreateKind kind, {String? initialName}) async {
    lastKind = kind;
    return 42;
  }
}

void main() {
  test(
    'returns the created reference id without depending on a feature',
    () async {
      final launcher = _FakeQuickCreateLauncher();
      final id = await launcher.launch(QuickCreateKind.brand);
      expect(id, 42);
      expect(launcher.lastKind, QuickCreateKind.brand);
      expect(
        QuickCreateKind.values,
        containsAll([
          QuickCreateKind.category,
          QuickCreateKind.color,
          QuickCreateKind.country,
          QuickCreateKind.gender,
          QuickCreateKind.productType,
          QuickCreateKind.unit,
          QuickCreateKind.material,
          QuickCreateKind.fabricType,
          QuickCreateKind.ageGroup,
          QuickCreateKind.season,
          QuickCreateKind.collection,
          QuickCreateKind.sport,
          QuickCreateKind.tag,
          QuickCreateKind.careInstruction,
        ]),
      );
    },
  );
}
