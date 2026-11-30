import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/network/postgrest_helpers.dart';

void main() {
  group('PostgrestValue.escapeLike', () {
    test('removes user-supplied PostgREST wildcards', () {
      expect(PostgrestValue.escapeLike('*'), isEmpty);
      expect(PostgrestValue.escapeLike('a*b'), 'ab');
    });

    test('escapes LIKE metacharacters before PostgREST quoting', () {
      expect(PostgrestValue.escapeLike('50%'), r'50\\%');
      expect(PostgrestValue.escapeLike('a_b'), r'a\\_b');
      expect(PostgrestValue.escapeLike('a"b'), r'a\"b');
      expect(PostgrestValue.escapeLike(r'a\b'), r'a\\\\b');
    });

    test('preserves Arabic text and empty input', () {
      expect(PostgrestValue.escapeLike('لون أزرق'), 'لون أزرق');
      expect(PostgrestValue.escapeLike(''), isEmpty);
    });
  });
}
