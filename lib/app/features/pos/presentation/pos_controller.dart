import 'dart:async';

import 'package:decimal/decimal.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/network/network_info/network_info.dart';
import 'package:accounting_software/app/core/storage/storage_key.dart';
import 'package:accounting_software/app/core/storage/storage_service.dart';
import '../data/pos_repository.dart';
import '../domain/pos_checkout_recovery.dart';
import '../domain/pos_keys.dart';
import '../domain/pos_models.dart';
import 'pos_basket_snapshot.dart';

part 'pos_controller_refresh.dart';
part 'pos_controller_scan.dart';
part 'pos_controller_basket.part.dart';
part 'pos_controller_checkout.part.dart';
part 'pos_controller_tabs.part.dart';

class PosController extends Cubit<int> {
  PosController({
    required this.repo,
    required this.access,
    required this.storage,
    required this.network,
  }) : super(0);
  final PosRepository repo;
  final AccessCubit access;
  final StorageService storage;
  final NetworkInfo network;
  final PosScanQueue scans = PosScanQueue();
  final Map<String, (PosVariant, DateTime)> _barcodeCache = {};
  final Map<int, PosJson> currencies = {};
  final List<PosJson> priceLists = [];
  List<PosShiftSession> sessions = [];
  PosShiftSession? shift;
  PosBasket? basket;
  final List<PosBasket> basketTabs = [];
  int activeBasketTab = 0;
  PosJson? draft;
  PosLine? removed;
  AppKey? notice;
  Decimal? capPercent;
  PosJson? customerContext;
  bool busy = false, online = true, sound = true;
  late final String _user = access.state.snapshot!.userId;
  int? get session => shift?.id;
  bool get allowed => access.canOperate(const Permission('pos.session'));
  bool can(String code) => access.canOperate(Permission(code));
  bool get canManageBalances => can('pos.manage') || can('accounting.post');
  bool canViewShiftBalances(PosShiftSession session) =>
      canManageBalances &&
      session.cashierUserId != _user &&
      session.branchId == access.state.selectedBranchId;
  bool get editable =>
      !busy &&
      basket?.pending == null &&
      basket?.receipt == null &&
      can('sales.create');
  bool get canPay =>
      editable &&
      online &&
      can('sales.post') &&
      can('finance.payments') &&
      (basket?.lines.isNotEmpty ?? false);
  StorageKey get _storageKey => StorageKey('pos.v57.$_user.$session');
  void changed() {
    if (!isClosed) emit(state + 1);
  }

  void report(Object e) {
    if (e is NetworkFailure) online = false;
    notice = e is Failure ? e.messageKey : PosKeys.error;
    changed();
  }

  Future<void> checkNetwork() async {
    try {
      online = await network.isConnected;
    } catch (_) {
      online = false;
    }
    changed();
  }

  Future<void> perform(Future<void> Function() work) async {
    if (busy) return;
    busy = true;
    notice = null;
    changed();
    try {
      await work();
    } catch (e) {
      report(e);
    } finally {
      busy = false;
      changed();
    }
  }

  Future<void> load() => perform(() async {
    if (!allowed && !canManageBalances) {
      notice = PosKeys.noPermission;
      return;
    }
    await checkNetwork();
    final list = await repo.currencies();
    currencies.addEntries(list.map((j) => MapEntry(j['id'] as int, j)));
    sessions = await repo.sessions(_user, manager: canManageBalances);
  });
  Future<void> open(int terminal, List<PosJson> opening, String uuid) =>
      perform(() async {
        final result = await repo.openShift(terminal, opening, uuid);
        sessions = await repo.sessions(_user, manager: canManageBalances);
        if (can('sales.create'))
          await _select(sessions.firstWhere((s) => s.id == result.sessionId));
      });
  Future<void> select(PosShiftSession value) => perform(() => _select(value));
  Future<void> _select(PosShiftSession value) async {
    if (value.cashierUserId != _user) throw StateError('Not cashier');
    final branchId = value.branchId;
    if (branchId != access.state.selectedBranchId)
      throw StateError('Wrong branch');
    shift = value;
    final terminal = value.terminalId;
    final branch = value.branchId;
    priceLists
      ..clear()
      ..addAll(await repo.lists(branch, terminal));
    if (priceLists.isEmpty) throw StateError('No permitted price list');
    final saved = await storage.read<String>(_storageKey);
    if (saved != null) {
      final restored = PosBasketSnapshot.decode(saved);
      basketTabs
        ..clear()
        ..addAll(restored.tabs);
      activeBasketTab = restored.activeIndex;
      basket = restored.active;
    } else {
      basketTabs.clear();
      activeBasketTab = 0;
      final list = priceLists.firstWhere(
        (p) => p['is_default'] == true,
        orElse: () => priceLists.first,
      );
      basket = PosBasket(
        uuid: posUuid(),
        listId: list['price_list_id'] as int,
        currency: list['currency_id'] as int,
      );
    }
    final policy = await repo.rpc('pos_sale_policy', {'p_session': session});
    capPercent = policy['discount_cap_percent'] == null
        ? null
        : posDecimal(policy['discount_cap_percent']);
    customerContext = null;
    if (basket!.customerId != null)
      customerContext = await repo.customerContext(
        session!,
        basket!.customerId!,
        basket!.currency,
      );
    _barcodeCache.clear();
    draft = null;
    await persist();
    changed();
  }

  Future<void> _persistTail = Future<void>.value();
  Future<void> persist() {
    final key = _storageKey;
    _saveActiveTab();
    final value = PosBasketSnapshot(
      List.of(basketTabs),
      activeBasketTab,
    ).encode();
    final next = _persistTail.then((_) => storage.write(key, value));
    _persistTail = next.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    return next;
  }

  Future<void> _update(PosBasket next) async {
    basket = next;
    _saveActiveTab();
    draft = null;
    changed();
    await persist();
  }
}
