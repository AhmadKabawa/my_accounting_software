import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/domain/entities/basic_sections_data.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/domain/get_basic_sections_use_case.dart';

/// Page-scoped memoized loader shared by the header and categories sections.
class BasicSectionsLoader {
  BasicSectionsLoader({
    required int productId,
    required GetBasicSectionsUseCase getSections,
  }) : _productId = productId,
       _getSections = getSections;

  final int _productId;
  final GetBasicSectionsUseCase _getSections;
  Future<Either<Failure, BasicSectionsData>>? _pending;

  Future<Either<Failure, BasicSectionsData>> load() =>
      _pending ??= _getSections(_productId);

  Future<Either<Failure, BasicSectionsData>> reload() {
    _pending = _getSections(_productId);
    return _pending!;
  }
}
