import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/care_instructions/domain/entity/care_instruction.dart';
import 'package:accounting_software/app/features/catalog/care_instructions/domain/entity/care_instruction_list_query.dart';

void main() {
  group('CareInstructionListQuery', () {
    test('sorts by name, type and status', () {
      const query = CareInstructionListQuery();
      final sorted = query.withSorts(const [
        CareInstructionSort(CareInstructionSortField.type, false),
        CareInstructionSort(CareInstructionSortField.status, true),
      ]);
      expect(sorted.sorts, const [
        CareInstructionSort(CareInstructionSortField.type, false),
        CareInstructionSort(CareInstructionSortField.status, true),
      ]);
      expect(
        CareInstructionSortField.tryParse('name'),
        CareInstructionSortField.name,
      );
      expect(CareInstructionSortField.tryParse('invalid'), isNull);
    });
    test('care type remains typed and status filters are independent', () {
      const query = CareInstructionListQuery(
        careType: CareType.drying,
        status: CareInstructionStatusFilter.active,
      );
      expect(query.careType, CareType.drying);
      expect(query.hasActiveFilters, isTrue);
      final cleared = query.cleared();
      expect(cleared.careType, isNull);
      expect(cleared.status, CareInstructionStatusFilter.all);
    });
  });
}
