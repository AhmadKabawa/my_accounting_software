import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';

class PriceRuleMutatedEffect {
  const PriceRuleMutatedEffect(this.kind);
  final PagedMutationKind kind;
  factory PriceRuleMutatedEffect.fromPaged(PagedMutationKind kind) =>
      PriceRuleMutatedEffect(kind);
}
