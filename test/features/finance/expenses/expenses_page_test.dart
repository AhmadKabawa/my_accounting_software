import 'package:flutter/material.dart';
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

void main() {
  for (final width in [360.0, 600.0, 900.0, 1200.0]) {
    for (final direction in TextDirection.values) {
      for (final dark in [false, true]) {
        testWidgets('expenses $width $direction dark=$dark', (tester) async {
          useTranslations(Locale(direction == TextDirection.rtl ? 'ar' : 'en'));
          final access = await expenseAccess();
          final repo = ExpensesFake();
          sl.registerFactory<FlashMessages>(FlashMessages.new);
          sl.registerSingleton<AppSettingsManager>(AppSettingsManager(storage: MemoryStorage()));
          addTearDown(() async { await access.close(); await sl.reset(); });
          await pumpScreenMatrix(tester, width: width, direction: direction, dark: dark,
            home: Scaffold(body: ExpensesPage(repository: repo, access: access)));
          expect(find.byType(CrudListScreen), findsOneWidget);
        });
        testWidgets('expense detail $width $direction dark=$dark', (tester) async {
          useTranslations(Locale(direction == TextDirection.rtl ? 'ar' : 'en'));
          final access = await expenseAccess();
          final repo = ExpensesFake();
          final api = ExpenseApiFake();
          addTearDown(access.close);
          await pumpScreenMatrix(tester, width: width, direction: direction, dark: dark,
            home: Scaffold(body: ExpenseDetailPage(id: 8, access: access, repository: repo,
              receipts: ExpenseReceipts(api, StorageImageUploader(api)))));
          expect(find.byType(ExpenseDetailPage), findsOneWidget);
        });
      }
    }
  }
}
