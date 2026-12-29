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
  final List<PosJson> _walkInLists = [];
  List<PosShiftSession> sessions = [];
  PosShiftSession? shift;
  PosBasket? basket;
  final List<PosBasket> basketTabs = [];
  int activeBasketTab = 0;
  PosJson? draft, lastReceipt;
  // Never serialize this intent into the server request or replay it on restart.
  ({String uuid, bool enabled, int width, bool gift})? printIntent;
  PosLine? removed;
  int? addedVariant;
  AppKey? notice;
  Decimal? capPercent;
  PosJson? customerContext;
  bool busy = false, online = true, sound = true;
  late final String _user = access.state.snapshot!.userId;
  bool isOpenDraft(String uuid) =>
      basket?.uuid == uuid || basketTabs.any((t) => t.uuid == uuid);
  int? get session => shift?.id;
  bool get allowed => access.canOperate(const Permission('pos.session'));
  bool can(String code) => access.canOperate(Permission(code));
  bool get canManageBalances => can('pos.manage') || can('accounting.post');
  bool canViewShiftBalances(PosShiftSession session) =>
      canManageBalances &&
      session.cashierUserId != _user &&
      session.branchId == access.state.selectedBranchId;
  bool owns(PosShiftSession value) =>
      !isClosed &&
      access.state.isReady &&
      access.state.snapshot?.userId == _user &&
      value.cashierUserId == _user &&
      access.state.selectedBranchId == value.branchId &&
      allowed &&
      can('sales.create');
  bool get inScope => shift != null && owns(shift!);
  bool get editable =>
      inScope &&
      basket != null &&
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
    await scans.drained;
    if (!owns(value) || basket?.pending != null) {
      notice = PosKeys.noPermission;
      return;
    }
    await _persistTail;
    final key = StorageKey('pos.v57.$_user.${value.id}');
    final saved = await storage.read<String>(key);
    final restored = saved == null ? null : PosBasketSnapshot.decode(saved);
    final walkIn = await repo.lists(value.branchId, value.terminalId);
    final lists =
        restored?.active.customerId == null ||
            restored?.active.pending != null ||
            restored?.active.receipt != null
        ? walkIn
        : await repo.lists(
            value.branchId,
            value.terminalId,
            customer: restored!.active.customerId,
          );
    if (lists.isEmpty) throw StateError('No permitted price list');
    final list = lists.firstWhere(
      (p) => p['is_default'] == true,
      orElse: () => lists.first,
    );
    final next =
        restored ??
        PosBasketSnapshot([
          PosBasket(
            uuid: posUuid(),
            listId: list['price_list_id'] as int,
            currency: list['currency_id'] as int,
          ),
        ], 0);
    final policy = await repo.rpc('pos_sale_policy', {'p_session': value.id});
    final cap = policy['discount_cap_percent'];
    final limit = cap == null ? null : posDecimal(cap);
    final customer = await _contextFor(value.id, next.active);
    if (!owns(value)) throw StateError('Session changed');
    await _enqueue(key, next.encode());
    if (!owns(value)) throw StateError('Session changed');
    _walkInLists
      ..clear()
      ..addAll(walkIn);
    printIntent = null;
    lastReceipt = next.active.receipt;
    shift = value;
    capPercent = limit;
    _publish(next, lists, customer);
  }

  Future<PosJson?> _contextFor(int id, PosBasket target) async {
    if (target.customerId == null ||
        target.pending != null ||
        target.receipt != null)
      return null;
    return repo.customerContext(id, target.customerId!, target.currency);
  }

  void _publish(
    PosBasketSnapshot next,
    List<PosJson> lists,
    PosJson? customer,
  ) {
    basketTabs
      ..clear()
      ..addAll(next.tabs);
    activeBasketTab = next.activeIndex;
    basket = next.active;
    priceLists
      ..clear()
      ..addAll(lists);
    customerContext = customer;
    _barcodeCache.clear();
    draft = null;
    removed = null;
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
    return _enqueue(key, value);
  }

  Future<void> _enqueue(StorageKey key, String value) {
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
