import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_result.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_list_query.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/get_products_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/localization/products_keys.dart';
class ProductsListCubit extends PagedListCubit<Product, ProductListQuery, PagedMutationKind> {
  ProductsListCubit({required GetProductsUseCase getProducts, required FlashMessages flashMessages}) : _getProducts = getProducts, super(initialQuery: const ProductListQuery(), flashMessages: flashMessages);
  final GetProductsUseCase _getProducts;
  @override Future<Either<Failure, PagedResult<Product>>> fetch(ProductListQuery query) async => (await _getProducts(query)).map((page) => page);
  @override Future<Either<Failure, Unit>> deleteItem(Product item) async => const Left(PermissionFailure());
  @override AppKey get deletedMessageKey => ProductsKeys.deleted;
  @override PagedMutationKind buildMutationEffect(PagedMutationKind kind) => kind;
  Future<void> setStatus(ProductStatusFilter status) => applyQueryAndLoad(state.query.copyWith(status: status, page: 1));
  Future<void> setProductType(int? id) => applyQueryAndLoad(state.query.copyWith(productTypeId: id, clearProductType: id == null, page: 1));
  Future<void> setBrand(int? id) => applyQueryAndLoad(state.query.copyWith(brandId: id, clearBrand: id == null, page: 1));
  Future<void> setSort(ProductSortField field, bool ascending) => applyQueryAndLoad(state.query.copyWith(sortField: field, sortAscending: ascending, page: 1));
}
