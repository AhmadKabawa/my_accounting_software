import 'package:accounting_software/app/core/foundation/request_id.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('each request gets a fresh UUID v4', () {
    final id = newRequestId();
    expect(
      id,
      matches(
        RegExp(
          r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
        ),
      ),
    );
    expect(newRequestId(), isNot(id));
  });
}
