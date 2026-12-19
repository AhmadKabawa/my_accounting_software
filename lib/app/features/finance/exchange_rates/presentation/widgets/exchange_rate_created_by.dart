import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/entity/exchange_rate.dart';

/// Displays the existing short UUID until a user-name lookup is available.
class ExchangeRateCreatedBy extends StatelessWidget {
  const ExchangeRateCreatedBy(this.rate, {super.key});

  final ExchangeRate rate;

  @override
  Widget build(BuildContext context) {
    final id = rate.createdBy;
    if (id == null || id.isEmpty) return const AppText(CommonKeys.noValue);
    return AppText.raw(id.length > 8 ? id.substring(0, 8) : id);
  }
}
