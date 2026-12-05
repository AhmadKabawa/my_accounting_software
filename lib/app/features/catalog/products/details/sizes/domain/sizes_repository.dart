import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'size_suggestion_resolver.dart';
import 'sizes_section_data.dart';

abstract interface class SizesRepository {
  Future<Either<Failure, SizesSectionData>> load(int productId);

  Future<Either<Failure, List<SizeGroupSuggestionLink>>> getSuggestionLinks(
    int productTypeId,
  );
}
