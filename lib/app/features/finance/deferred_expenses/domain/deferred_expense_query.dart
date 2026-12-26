import 'package:accounting_software/app/features/finance/shared/domain/finance_record_query.dart';

enum DeferredExpenseSort { date, document, status }

enum DeferredExpenseFilter { open, settled }

typedef DeferredExpenseQuery =
    FinanceRecordQuery<DeferredExpenseSort, DeferredExpenseFilter>;
