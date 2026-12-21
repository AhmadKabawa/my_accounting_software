import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/features/org/domain/org_models.dart';
import 'package:accounting_software/app/features/org/domain/org_repository.dart';
import 'package:accounting_software/app/features/org/presentation/org_access.dart';

typedef WarehouseCountFilter = ({WarehouseType? type, bool? active});

class WarehouseCountsCubit extends Cubit<Map<WarehouseCountFilter, int?>?> {
  WarehouseCountsCubit(this.repository, this.access, this.branchId)
    : super(null);

  final OrgRepository repository;
  final OrgAccess access;
  final int? branchId;
  int _request = 0;

  List<WarehouseCountFilter> get filters => [
    (type: null, active: true),
    (type: null, active: false),
    for (final type in WarehouseType.values)
      if ((type == WarehouseType.central) == (branchId == null))
        (type: type, active: null),
  ];

  Future<void> load() async {
    if (isClosed) return;
    final request = ++_request;
    emit(null);
    if (!access.scope(branchId)) return;
    final entries = await Future.wait([
      for (final filter in filters)
        repository
            .warehouseCount(
              branchId: branchId,
              type: filter.type,
              active: filter.active,
            )
            .then(
              (result) => MapEntry(
                filter,
                result.fold<int?>((_) => null, (count) => count),
              ),
            ),
    ]);
    if (!isClosed && request == _request && access.scope(branchId)) {
      emit(Map.fromEntries(entries));
    }
  }
}
