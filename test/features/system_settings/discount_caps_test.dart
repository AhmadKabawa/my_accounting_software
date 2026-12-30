import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../../helpers/screen_matrix.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/system_settings/domain/repositories/discount_caps.dart';
import 'package:accounting_software/app/features/system_settings/presentation/widgets/discount_cap_card.dart';

class _Repo implements DiscountCaps {
  int writes = 0;
  @override
  Future<void> set(int? branch, String? value) async {
    writes++;
    if (branch == 9) throw const NetworkFailure();
  }
}

void main() {
  test('cap guards, duplicate, reset and remote errors', () async {
    final repo = _Repo();
    final change = ChangeDiscountCap(repo, (id) => id != 8);
    await expectLater(change(8, '0'), throwsA(isA<PermissionFailure>()));
    for (final input in [null, '101', '-1', 'x']) {
      await expectLater(change(null, input), throwsA(isA<ValidationFailure>()));
    }
    expect(await Future.wait([change(null, '100'), change(null, '0')]), [
      true,
      false,
    ]);
    expect(repo.writes, 1);
    expect(await change(1, null), isTrue);
    await expectLater(change(9, '1.5'), throwsA(isA<NetworkFailure>()));
  });
  for (final width in [360.0, 600.0, 900.0, 1200.0]) {
    for (final rtl in [true, false]) {
      testWidgets('layout $width rtl=$rtl', (tester) async {
        await pumpScreenMatrix(
          tester,
          width: width,
          direction: rtl ? TextDirection.rtl : TextDirection.ltr,
          dark: rtl,
          home: Scaffold(
            body: SingleChildScrollView(
              child: DiscountCapCard(
                branch: 1,
                value: '12.5',
                saving: false,
                onSave: (_) {},
              ),
            ),
          ),
        );
      });
    }
  }
}
