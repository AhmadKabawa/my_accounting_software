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
import '../domain/pos_portal_models.dart';
import '../domain/pos_portal_repository.dart';
import 'localization/pos_floor_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';

part 'pos_controller_refresh.dart';
part 'pos_controller_floor.part.dart';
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
  PosPortalRepository? portal;
  FlashMessages? floorMessages;
  final _floorOrders = <String,(String,int)>{};
  final _floorAttempts = <String,PosBasket>{};
  final _floorClaims = <String,PosPortalClaim>{};
  bool floorScopeLost = false;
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
  PosJson? lastReceipt;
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
      shift != null &&
      shift!.branchId == access.state.selectedBranchId &&
      basket != null &&
      basket?.pending == null &&
      basket?.receipt == null &&
      can('sales.create');
  bool get canPay =>
      editable &&
      online &&
      can('sales.post') &&
      can('finance.payments') &&
      (basket?.lines.isNotEmpty ?? false);
  StorageKey _storageKeyFor(int? session) => StorageKey('pos.v57.$_user.$session');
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
    await scans.drained;
    if (isClosed) return;
    _requireShiftScope(value);
    final lists = await repo.lists(value.branchId, value.terminalId);
    if (lists.isEmpty) throw StateError('No permitted price list');
    final key = _storageKeyFor(value.id);
    await _persistTail;
    final saved = await storage.read<String>(key);
    final PosBasketSnapshot next;
    if (saved != null) {
      next = PosBasketSnapshot.decode(saved);
    } else {
      final list = lists.firstWhere(
        (p) => p['is_default'] == true,
        orElse: () => lists.first,
      );
      final initial = PosBasket(
        uuid: posUuid(),
        listId: list['price_list_id'] as int,
        currency: list['currency_id'] as int,
      );
      next = PosBasketSnapshot([initial], 0);
    }
    final discountCap = await repo.saleDiscountCapPercent(value.id);
    final context = await _loadBasketCustomer(value, next.active);
    if (isClosed) return;
    _requireShiftScope(value);
    await _persistSnapshot(key, next);
    if (isClosed) return;
    _requireShiftScope(value);
    lastReceipt = next.lastReceipt;
    shift = value;
    floorScopeLost = false;
    _floorAttempts.clear();
    _floorClaims.clear();
    _floorOrders..clear()..addAll(next.floorOrders);
    priceLists
      ..clear()
      ..addAll(lists);
    basketTabs
      ..clear()
      ..addAll(next.tabs);
    activeBasketTab = next.activeIndex;
    basket = next.active;
    capPercent = discountCap;
    customerContext = context;
    _barcodeCache.clear();
    draft = null;
    removed = null;
  }

  void _requireShiftScope(PosShiftSession value) {
    final state = access.state;
    if (!state.isReady ||
        state.snapshot?.userId != _user ||
        value.branchId != state.selectedBranchId) {
      throw const PermissionFailure();
    }
  }

  Future<PosJson?> _loadBasketCustomer(PosShiftSession value, PosBasket basket) async {
    _requireShiftScope(value);
    final customer = basket.customerId;
    return customer == null
        ? null
        : await repo.customerContext(value.id, customer, basket.currency);
  }

  Future<void> _persistTail = Future<void>.value();
  Future<void> persist() {
    _saveActiveTab();
    return _persistSnapshot(
      _storageKeyFor(session),
      PosBasketSnapshot(List.of(basketTabs), activeBasketTab, lastReceipt: lastReceipt, floorOrders: _floorOrders),
    );
  }

  Future<void> _persistSnapshot(StorageKey key, PosBasketSnapshot snapshot) {
    final value = snapshot.encode();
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
