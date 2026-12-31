import 'dart:async';
import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import '../domain/pos_portal_models.dart';
import 'pos_controller.dart';

const floorPollInterval = Duration(seconds: 20);

final class PosFloorCubit
    extends PagedListCubit<PosPortalInboxRow, PosPortalInboxQuery, Unit> {
  PosFloorCubit(this.controller)
    : super(
        initialQuery: const PosPortalInboxQuery(limit: 25),
        flashMessages: controller.floorMessages!,
      ) {
    _timer = Timer.periodic(floorPollInterval, (_) {
      if (controller.floorAllowed && !controller.busy && !reviewing) refresh();
    });
  }

  final PosController controller;
  late final Timer _timer;
  int? sent;
  bool reviewing = false;

  @override
  Future<void> refresh() async {
    if (!isClosed && !state.isRefreshing && !state.isInitialLoading)
      await super.refresh();
  }

  @override
  Future<void> close() {
    _timer.cancel();
    return super.close();
  }

  void resize(int size) =>
      applyQueryAndLoad(state.query.withPageSize(size > 60 ? 50 : size));

  void sort(String? key, bool? ascending) => applyQueryAndLoad(
    state.query.copyWith(
      sort: key == null
          ? PosPortalSort.sentAt
          : PosPortalSort.values.byName(key),
      ascending: ascending ?? true,
      offset: 0,
    ),
  );

  @override
  Future<Either<Failure, PaginatedResult<PosPortalInboxRow>>> fetch(
    PosPortalInboxQuery query,
  ) async {
    try {
      final result = await controller.floorInbox(query);
      if (!isClosed && identical(state.query, query)) sent = result.sentCount;
      return Right(
        PaginatedResult(
          items: result.items,
          totalCount: result.total,
          currentPage: query.page,
          totalPages: (result.total / query.limit).ceil(),
        ),
      );
    } on Failure catch (failure) {
      return Left(failure);
    } catch (_) {
      return const Left(ServerFailure());
    }
  }

  @override
  Future<Either<Failure, Unit>> deleteItem(PosPortalInboxRow item) async =>
      const Left(PermissionFailure());
  @override
  AppKey get deletedMessageKey => ErrorKeys.permission;
  @override
  Unit buildMutationEffect(PagedMutationKind kind) => unit;
}
