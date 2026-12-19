import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';

class CostsListEffect {
  const CostsListEffect(this.kind);
  final PagedMutationKind kind;
}
