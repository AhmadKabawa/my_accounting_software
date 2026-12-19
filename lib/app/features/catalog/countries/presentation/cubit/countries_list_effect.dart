import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';

enum CountriesMutationKind { created, updated, statusChanged, deleted }

class CountriesMutatedEffect {
  const CountriesMutatedEffect(this.kind);
  final CountriesMutationKind kind;

  factory CountriesMutatedEffect.fromPaged(PagedMutationKind kind) =>
      CountriesMutatedEffect(switch (kind) {
        PagedMutationKind.created => CountriesMutationKind.created,
        PagedMutationKind.updated => CountriesMutationKind.updated,
        PagedMutationKind.statusChanged => CountriesMutationKind.statusChanged,
        PagedMutationKind.deleted => CountriesMutationKind.deleted,
      });
}
