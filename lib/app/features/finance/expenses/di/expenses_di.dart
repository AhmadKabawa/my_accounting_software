import 'package:accounting_software/app/core/storage/shared_preferences/prefs_storage_service.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/storage/storage_image_uploader.dart';
import 'package:accounting_software/app/features/finance/expenses/data/expenses_repository.dart';
import 'package:accounting_software/app/features/finance/expenses/data/expense_receipts.dart';

import 'package:accounting_software/app/features/finance/expenses/data/expense_review_repository.dart';

void initExpensesDI() {
  sl.registerLazySingleton<ExpenseReviewRepository>(
    () => ExpenseReviewRepository(sl<IApiClient>()),
  );
  sl.registerLazySingleton<ExpensesRepository>(
    () => ExpensesRepository(
      sl<IApiClient>(),
      preferences: sl.isRegistered<PrefsStorageService>()
          ? sl<PrefsStorageService>()
          : null,
    ),
  );
  sl.registerLazySingleton<ExpenseReceipts>(
    () => ExpenseReceipts(sl<IApiClient>(), sl<StorageImageUploader>()),
  );
}
