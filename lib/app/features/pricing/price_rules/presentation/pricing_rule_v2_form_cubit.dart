import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/pricing/price_rules/domain/pricing_rule_v2.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_repository.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_failure_keys.dart';
import 'package:accounting_software/app/features/pricing/shared/presentation/localization/pricing_keys.dart';

class PricingRuleV2FormState extends Equatable {
  const PricingRuleV2FormState({this.isSaving = false, this.failure});
  final bool isSaving;
  final Failure? failure;
  @override
  List<Object?> get props => [isSaving, failure];
}

class PricingRuleV2FormCubit extends Cubit<PricingRuleV2FormState> {
  PricingRuleV2FormCubit(this._repository)
    : super(const PricingRuleV2FormState());
  final PricingRepository _repository;

  Future<Either<Failure, PricingRule>> save(PricingRule rule) async {
    if (state.isSaving) {
      return Left(
        const ValidationFailure(messageKey: PricingKeys.ruleServerError),
      );
    }
    final validation = _validate(rule);
    if (validation != null) return Left(validation);
    emit(const PricingRuleV2FormState(isSaving: true));
    final result = await _repository.savePricingRule(rule);
    if (isClosed) return result;
    result.fold(
      (failure) => emit(PricingRuleV2FormState(failure: failure)),
      (_) => emit(const PricingRuleV2FormState()),
    );
    return result;
  }

  Failure? _validate(PricingRule rule) {
    if (!rule.isSystem && rule.name.trim().isEmpty) {
      return const ValidationFailure(messageKey: PricingFailureKeys.required);
    }
    if (!rule.isSystem &&
        rule.validFrom != null &&
        rule.validTo != null &&
        !rule.validTo!.isAfter(rule.validFrom!)) {
      return const ValidationFailure(
        messageKey: PricingKeys.ruleDateValidation,
      );
    }
    for (final line in rule.lines) {
      if (line.priceListId <= 0 ||
          line.percentage < 0 ||
          (line.calculationMethod == 'margin' && line.percentage >= 100)) {
        return const ValidationFailure(
          messageKey: PricingKeys.ruleLineValidation,
        );
      }
    }
    if (!rule.isSystem &&
        rule.status == 'active' &&
        (rule.targets.isEmpty || !rule.lines.any((line) => line.isActive))) {
      return const ValidationFailure(
        messageKey: PricingKeys.ruleValidationActive,
      );
    }
    return null;
  }
}
