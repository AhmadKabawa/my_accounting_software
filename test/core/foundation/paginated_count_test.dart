import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_parser.dart';

void main() {
  test('page length fallback is not an exact server count', () {
    const parser = PaginatedParserPresets.supabase;
    final fallback = parser.parse<int>([1], (item) => item as int);
    expect(fallback.totalCount, 1);
    expect(fallback.totalIsExact, isFalse);
    expect(fallback.copyWith().totalIsExact, isFalse);
    final exact = parser.parse<int>([1], (item) => item as int,
      totalFromHeader: 150);
    expect(exact.totalCount, 150);
    expect(exact.totalIsExact, isTrue);
  });
}
