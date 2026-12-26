import 'package:flutter/material.dart';
import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/finance/expenses/data/expense_review_repository.dart';
import 'package:accounting_software/app/features/finance/expenses/domain/expense_review.dart';
import 'package:accounting_software/app/features/finance/expenses/presentation/expense_review_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/network/storage/storage_image_uploader.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_screen.dart';
import 'package:accounting_software/app/core/storage/shared_preferences/app_settings_manager.dart';
import 'package:accounting_software/app/features/finance/expenses/data/expense_receipts.dart';
import 'package:accounting_software/app/features/finance/expenses/presentation/expense_detail_page.dart';
import 'package:accounting_software/app/features/finance/expenses/presentation/expenses_page.dart';
import '../../../helpers/localized_app.dart';
import '../../../helpers/memory_storage.dart';
import '../../../helpers/screen_matrix.dart';
import 'expense_test_support.dart';

class _ReviewRepository extends ExpenseReviewRepository {
  _ReviewRepository() : super(ExpenseApiFake());
  @override
  Future<Either<Failure, PaginatedResult<ExpenseReview>>> list(
    int branch,
    ReviewQuery query,
  ) async => Right(
    PaginatedResult(
      items: [
        ExpenseReview(
          id: 8,
          branch: branch,
          cashierId: 'cashier',
          cashier: 'Very long cashier name for review',
          category: 'Very long category label for expenses',
          money: expenseMoney,
          currency: expenseCurrency,
          date: DateTime(2026, 12, 25),
          reviewed: query.reviewed,
        ),
      ],
      totalCount: 1,
      totalPages: 1,
      currentPage: query.page,
    ),
  );
}

void main() {
  for (final width in [360.0, 600.0, 900.0, 1200.0]) {
    for (final direction in TextDirection.values) {
      for (final dark in [false, true]) {
        testWidgets('expenses $width $direction dark=$dark', (tester) async {
          useTranslations(Locale(direction == TextDirection.rtl ? 'ar' : 'en'));
          final access = await expenseAccess();
          final repo = ExpensesFake();
          sl.registerFactory<FlashMessages>(FlashMessages.new);
          sl.registerSingleton<AppSettingsManager>(
            AppSettingsManager(storage: MemoryStorage()),
          );
          addTearDown(() async {
            await access.close();
            await sl.reset();
          });
          await pumpScreenMatrix(
            tester,
            width: width,
            direction: direction,
            dark: dark,
            home: Scaffold(
              body: ExpensesPage(
                repository: repo,
                access: access,
                flashMessages: FlashMessages(),
                receipts: ExpenseReceipts(
                  repo.api,
                  StorageImageUploader(repo.api),
                ),
              ),
            ),
          );
          expect(
            find.byWidgetPredicate((w) => w is CrudListScreen),
            findsOneWidget,
          );
        });
        testWidgets('expense review $width $direction dark=$dark', (
          tester,
        ) async {
          useTranslations(Locale(direction == TextDirection.rtl ? 'ar' : 'en'));
          final access = await expenseAccess();
          sl.registerFactory<FlashMessages>(FlashMessages.new);
          sl.registerSingleton<AppSettingsManager>(
            AppSettingsManager(storage: MemoryStorage()),
          );
          addTearDown(() async {
            await access.close();
            await sl.reset();
          });
          await pumpScreenMatrix(
            tester,
            width: width,
            direction: direction,
            dark: dark,
            home: Scaffold(
              body: ExpenseReviewPage(
                flashMessages: FlashMessages(),
                access: access,
                repository: _ReviewRepository(),
                expenses: ExpensesFake(),
              ),
            ),
          );
          expect(
            find.byWidgetPredicate((w) => w is CrudListScreen),
            findsOneWidget,
          );
        });
        testWidgets('expense detail $width $direction dark=$dark', (
          tester,
        ) async {
          useTranslations(Locale(direction == TextDirection.rtl ? 'ar' : 'en'));
          final access = await expenseAccess();
          final repo = ExpensesFake();
          final api = ExpenseApiFake();
          addTearDown(access.close);
          await pumpScreenMatrix(
            tester,
            width: width,
            direction: direction,
            dark: dark,
            home: Scaffold(
              body: ExpenseDetailPage(
                id: 8,
                access: access,
                repository: repo,
                receipts: ExpenseReceipts(api, StorageImageUploader(api)),
              ),
            ),
          );
          expect(find.byType(ExpenseDetailPage), findsOneWidget);
        });
      }
    }
  }
}
