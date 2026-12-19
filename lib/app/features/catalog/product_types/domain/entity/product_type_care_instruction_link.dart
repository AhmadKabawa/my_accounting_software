import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/features/catalog/care_instructions/domain/entity/care_instruction.dart';

/// Read-only projection of a care instruction linked to a product type.
class ProductTypeCareInstructionLink extends Equatable {
  const ProductTypeCareInstructionLink({
    required this.careInstruction,
    required this.isRequired,
    required this.sortOrder,
  });

  final CareInstruction careInstruction;
  final bool isRequired;
  final int sortOrder;

  @override
  List<Object?> get props => [careInstruction, isRequired, sortOrder];
}
