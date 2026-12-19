import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/presentation/state_management/base_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/pricing_rule.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/pricing_rules_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/pricing_rule_sorter.dart';

enum PricingRulesEffect { saved, deleted, statusChanged }

class PricingRulesState extends Equatable {
  const PricingRulesState({
    this.loading = false,
    this.saving = false,
    this.rules = const [],
    this.failure,
    this.applicableOnly = true,
  });
  final bool loading, saving, applicableOnly;
  final List<PricingRule> rules;
  final Failure? failure;

  PricingRulesState copyWith({
    bool? loading,
    bool? saving,
    List<PricingRule>? rules,
    Failure? failure,
    bool clearFailure = false,
    bool? applicableOnly,
  }) => PricingRulesState(
    loading: loading ?? this.loading,
    saving: saving ?? this.saving,
    rules: rules ?? this.rules,
    failure: clearFailure ? null : failure ?? this.failure,
    applicableOnly: applicableOnly ?? this.applicableOnly,
  );

  @override
  List<Object?> get props => [loading, saving, rules, failure, applicableOnly];
}

class PricingRulesCubit
    extends BaseCubit<PricingRulesState, PricingRulesEffect> {
  PricingRulesCubit(this._repository) : super(const PricingRulesState());
  final PricingRulesRepository _repository;
  int _generation = 0;
  int? _productId;

  Future<void> load({int? productId}) async {
    _productId = productId ?? _productId;
    final generation = ++_generation;
    emit(state.copyWith(loading: true, clearFailure: true));
    final result = await _repository.list(productId: _productId);
    if (isClosed || generation != _generation) return;
    result.fold(
      (failure) => emit(state.copyWith(loading: false, failure: failure)),
      (rules) {
        final sorted = [...rules]..sort(comparePricingRules);
        emit(state.copyWith(loading: false, rules: sorted));
      },
    );
  }

  Future<void> refresh() => load(productId: _productId);

  void setApplicableOnly(bool value) =>
      emit(state.copyWith(applicableOnly: value));

  Future<bool> save(PricingRuleDraft draft) async {
    if (state.saving) return false;
    emit(state.copyWith(saving: true, clearFailure: true));
    final result = await _repository.save(draft);
    if (isClosed) return false;
    final saved = result.fold(
      (failure) {
        emit(state.copyWith(saving: false, failure: failure));
        return false;
      },
      (rule) {
        final rows = [...state.rules.where((item) => item.id != rule.id), rule]
          ..sort(comparePricingRules);
        emit(state.copyWith(saving: false, rules: rows));
        emitEffect(PricingRulesEffect.saved);
        return true;
      },
    );
    return saved;
  }

  Future<bool> setStatus(PricingRule rule, String status) async {
    if (rule.isSystem || state.saving) return false;
    emit(state.copyWith(saving: true, clearFailure: true));
    final result = await _repository.setStatus(rule.id, status);
    if (isClosed) return false;
    return result.fold(
      (failure) {
        emit(state.copyWith(saving: false, failure: failure));
        return false;
      },
      (updated) {
        final rows = [
          ...state.rules.where((item) => item.id != updated.id),
          updated,
        ]..sort(comparePricingRules);
        emit(state.copyWith(saving: false, rules: rows));
        emitEffect(PricingRulesEffect.statusChanged);
        return true;
      },
    );
  }

  Future<bool> delete(PricingRule rule) async {
    if (rule.isSystem || state.saving) return false;
    emit(state.copyWith(saving: true, clearFailure: true));
    final result = await _repository.delete(rule.id);
    if (isClosed) return false;
    return result.fold(
      (failure) {
        emit(state.copyWith(saving: false, failure: failure));
        return false;
      },
      (_) {
        emit(
          state.copyWith(
            saving: false,
            rules: state.rules.where((item) => item.id != rule.id).toList(),
          ),
        );
        emitEffect(PricingRulesEffect.deleted);
        return true;
      },
    );
  }
}
