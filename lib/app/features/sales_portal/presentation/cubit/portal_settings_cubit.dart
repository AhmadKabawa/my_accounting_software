import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/portal_settings_models.dart';
import '../../domain/portal_settings_repository.dart';
import '../localization/portal_keys.dart';

typedef PolicyState = ({
  PortalSettings? policy,
  Map<String, Object> edits,
  bool busy,
  bool stale,
  PortalKeys? notice,
});

class PortalSettingsCubit extends Cubit<PolicyState> {
  PortalSettingsCubit(this.repository, this.branch)
    : super((policy: null, edits: const {}, busy: false, stale: true, notice: null));

  final PortalSettingsRepository repository;
  final int branch;

  Map<String, Object> get fields => {
    ...?state.policy?.values.changesFrom(null),
    ...state.edits,
  };

  PortalSettingsValues get draft {
    final f = fields;
    return PortalSettingsValues(
      stockDisplay: PortalStockDisplay.values.byName(f['stock_display'] as String),
      customerModeStock: PortalStockDisplay.values.byName(f['customer_mode_stock'] as String),
      customerModePrice: f['customer_mode_price'] as bool,
      otherBranches: f['other_branches'] as bool,
      showUnavailable: f['show_unavailable'] as bool,
      lowStockThreshold: int.tryParse('${f['low_stock_threshold']}') ?? -1,
      orderExpiryHours: int.tryParse('${f['order_expiry_hours']}') ?? -1,
    );
  }

  void edit(String key, Object value) {
    final p = state.policy;
    if (p == null || !p.canEdit || state.busy || state.stale) return;
    final edits = {...state.edits, key: value};
    if (p.values.changesFrom(null)[key].toString() == value.toString()) {
      edits.remove(key);
    }
    emit((policy: p, edits: edits, busy: false, stale: false, notice: null));
  }

  void discard() {
    if (state.busy) return;
    emit((policy: state.policy, edits: const {}, busy: false, stale: state.stale, notice: null));
  }

  Future<void> read() async {
    if (state.busy) return;
    _busy();
    await _refresh();
  }

  void _busy() => emit((
    policy: state.policy, edits: state.edits, busy: true,
    stale: state.stale, notice: null,
  ));

  Future<void> _refresh() async {
    final result = await repository.settings(branch);
    if (isClosed) return;
    final p = result.fold((_) => null, (value) => value);
    if (p == null || p.branchId != branch) {
      emit((policy: state.policy, edits: state.edits, busy: false,
        stale: true, notice: PortalKeys.unavailable));
      return;
    }
    final actual = p.values.changesFrom(null);
    final edits = {...state.edits}..removeWhere(
      (key, value) => actual[key].toString() == value.toString(),
    );
    emit((policy: p, edits: edits, busy: false, stale: false,
      notice: state.edits.isEmpty ? null :
          edits.isEmpty ? PortalKeys.savedPolicy : PortalKeys.reviewPolicy));
  }

  Future<void> save() async {
    final p = state.policy;
    if (state.busy || state.stale || p == null || !p.canEdit ||
        !draft.valid || draft.changesFrom(p.values).isEmpty) {
      return;
    }
    _busy();
    final result = await repository.save(
      branch, draft, original: p.values, expectedUpdatedAt: p.updatedAt,
    );
    if (isClosed) return;
    final saved = result.fold((_) => null, (value) => value);
    if (saved == null || saved.branchId != branch ||
        saved.updatedAt == null || draft.changesFrom(saved.values).isNotEmpty) {
      await _refresh();
      return;
    }
    emit((policy: saved, edits: const {}, busy: false,
      stale: false, notice: PortalKeys.savedPolicy));
  }
}
