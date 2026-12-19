import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';

class PriceListMutatedEffect {
  const PriceListMutatedEffect(this.kind);
  final PagedMutationKind kind;
  factory PriceListMutatedEffect.fromPaged(PagedMutationKind kind) =>
      PriceListMutatedEffect(kind);
}
