import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum CountFailureKeys implements AppKey {
  missingCost(ar: 'بلا تكلفة', en: 'Missing cost'),
  stockChanged(
    ar: 'تغيّر الرصيد؛ راجع المتوقع القديم والجديد قبل الترحيل.',
    en: 'Stock changed; review old and new balances before posting.',
  ),
  versionConflict(
    ar: 'عُدلت المسودة من جهة أخرى. أعد فتحها.',
    en: 'The draft was edited elsewhere. Reopen it.',
  );

  const CountFailureKeys({required this.ar, required this.en});
  @override
  final String ar, en;
  @override
  String get key => 'stockAdjustment.$name';
}

class CountStockChanged extends Failure {
  const CountStockChanged(this.variants)
    : super(messageKey: CountFailureKeys.stockChanged);
  final Set<int> variants;
  @override
  List<Object?> get props => [...super.props, variants];
}

class CountMissingCost extends Failure {
  const CountMissingCost(this.variant)
    : super(messageKey: CountFailureKeys.missingCost);
  final int variant;
  @override
  List<Object?> get props => [...super.props, variant];
}
