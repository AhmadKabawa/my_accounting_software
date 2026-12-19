import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/error/mappers/exception_mapper.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import '../domain/size_suggestion_resolver.dart';
import '../domain/sizes_repository.dart';
import '../domain/sizes_section_data.dart';
import 'sizes_remote_data_source.dart';

class SizesRepositoryImpl implements SizesRepository {
  const SizesRepositoryImpl(this._remote);
  final SizesRemoteDataSource _remote;

  @override
  Future<Either<Failure, List<SizeGroupSuggestionLink>>> getSuggestionLinks(
    int productTypeId,
  ) async {
    final result = await _remote.getSuggestionLinks(productTypeId);
    return result.when(
      success: (data) => Right(data),
      failure: (exception) => Left(ExceptionMapper.map(exception)),
    );
  }

  @override
  Future<Either<Failure, SizesSectionData>> load(int productId) async {
    final result = await _remote.load(productId);
    return result.when(
      success: (data) => Right(data),
      failure: (exception) => Left(ExceptionMapper.map(exception)),
    );
  }
}
