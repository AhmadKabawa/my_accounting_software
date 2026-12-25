import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stat_card/app_stat_card.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_list_query.dart';
import 'package:accounting_software/app/features/catalog/products/domain/repositories/products_repository.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/get_products_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/cubit/product_catalog_stats_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/widgets/product_catalog_stats.dart';
import '../../../../helpers/localized_app.dart';

class _ProductsRepository implements ProductsRepository {
  @override
  Future<Either<Failure, PaginatedResult<Product>>> getProducts(
    ProductListQuery query,
  ) async {
    final count = switch (query.status) {
      ProductStatusFilter.all => 18,
      ProductStatusFilter.draft => 5,
      ProductStatusFilter.published => 10,
      ProductStatusFilter.archived => 3,
    };
    return Right(
      PaginatedResult<Product>(
        items: const [],
        totalCount: count,
        currentPage: 1,
        totalPages: 1,
      ),
    );
  }
}

void main() {
  setUpAll(() => useTranslations(const Locale('en')));

  test(
    'loads total and per-status counts independently of the current page',
    () async {
      final cubit = ProductCatalogStatsCubit(
        getProducts: GetProductsUseCase(_ProductsRepository()),
      );

      await cubit.load();

      expect(cubit.state.loading, isFalse);
      expect(cubit.state.total, 18);
      expect(cubit.state.drafts, 5);
      expect(cubit.state.published, 10);
      expect(cubit.state.archived, 3);
      expect(cubit.state.hasError, isFalse);

      await cubit.close();
    },
  );

  testWidgets('renders product metrics with shared informational stat cards', (
    tester,
  ) async {
    final cubit = ProductCatalogStatsCubit(
      getProducts: GetProductsUseCase(_ProductsRepository()),
    );
    await cubit.load();

    await tester.pumpWidget(
      buildTestApp(
        theme: AppTheme.light(),
        home: BlocProvider.value(
          value: cubit,
          child: const Scaffold(body: ProductCatalogStats()),
        ),
      ),
    );

    expect(find.byType(AppStatCard), findsNWidgets(4));
    expect(find.text('18'), findsOneWidget);
    expect(find.text('5'), findsOneWidget);
    expect(find.text('10'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(
      tester
          .widgetList<AppStatCard>(find.byType(AppStatCard))
          .every((card) => card.onTap == null && !card.selected),
      isTrue,
    );

    await cubit.close();
  });
}
