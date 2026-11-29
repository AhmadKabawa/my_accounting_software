import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/presentation/state_management/base_cubit.dart';
import 'package:accounting_software/app/features/catalog/size_systems/systems/domain/entity/size_system_stats.dart';
import 'package:accounting_software/app/features/catalog/size_systems/systems/presentation/cubit/size_system_stats/size_system_stats_state.dart';

class SizeScopedStatsCubit extends BaseCubit<SizeSystemStatsState, Never> {
  SizeScopedStatsCubit({required this.loadStats})
    : super(const SizeSystemStatsState());

  final Future<Either<Failure, SizeSystemStats>> Function() loadStats;
  int _version = 0;

  Future<void> load() async {
    if (isClosed) return;
    final version = ++_version;
    if (state.stats == null) {
      emit(
        state.copyWith(
          status: SizeSystemStatsStatus.loading,
          clearFailure: true,
        ),
      );
    }
    final result = await loadStats();
    if (isClosed || version != _version) return;
    result.fold(
      (failure) => emit(
        state.copyWith(status: SizeSystemStatsStatus.failed, failure: failure),
      ),
      (stats) => emit(
        state.copyWith(status: SizeSystemStatsStatus.ready, stats: stats),
      ),
    );
  }

  Future<void> refresh() => load();

  @override
  Future<void> close() {
    _version++;
    return super.close();
  }
}
