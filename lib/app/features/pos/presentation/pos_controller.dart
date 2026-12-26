import 'dart:async';
import 'dart:convert';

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

part 'pos_controller_refresh.dart';
part 'pos_controller_scan.dart';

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
  List<PosJson> sessions = [];
  PosJson? shift;
  PosBasket? basket;
  PosJson? draft;
  PosLine? removed;
  AppKey? notice;
  Decimal? capPercent;
  PosJson? customerContext;
  bool busy = false, online = true, sound = true;
  late final String _user = access.state.snapshot!.userId;
  int? get session => shift?['id'] as int?;
  bool get allowed => access.canOperate(const Permission('pos.session'));
  bool can(String code) => access.canOperate(Permission(code));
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
    if (!allowed && !can('pos.manage')) {
      notice = PosKeys.noPermission;
      return;
    }
    await checkNetwork();
    final list = await repo.currencies();
    currencies.addEntries(list.map((j) => MapEntry(j['id'] as int, j)));
    sessions = await repo.sessions(_user, manager: can('pos.manage'));
  });
  Future<void> open(int terminal, List<PosJson> opening, String uuid) =>
      perform(() async {
        final result = await repo.rpc('pos_open_shift', {
          'p_terminal': terminal,
          'p_uuid': uuid,
          'p_opening': opening,
        });
        sessions = await repo.sessions(_user, manager: can('pos.manage'));
        if (can('sales.create'))
          await _select(
            sessions.firstWhere((s) => s['id'] == result['session_id']),
          );
      });
  Future<void> select(PosJson value) => perform(() => _select(value));
  Future<void> _select(PosJson value) async {
    if (value['cashier_user_id'] != _user) throw StateError('Not cashier');
    final branchId = (value['pos_terminals'] as Map)['branch_id'] as int;
    if (branchId != access.state.selectedBranchId)
      throw StateError('Wrong branch');
    shift = value;
    final terminal = value['pos_terminal_id'] as int;
    final branch = (value['pos_terminals'] as Map)['branch_id'] as int;
    priceLists
      ..clear()
      ..addAll(await repo.lists(branch, terminal));
    if (priceLists.isEmpty) throw StateError('No permitted price list');
    final saved = await storage.read<String>(_storageKey);
    if (saved != null) {
      basket = PosBasket.fromJson(
        Map<String, dynamic>.from(jsonDecode(saved) as Map),
      );
    } else {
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
    final value = jsonEncode(basket!.toJson());
    final next = _persistTail.then((_) => storage.write(key, value));
    _persistTail = next.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    return next;
  }

  Future<void> _update(PosBasket next) async {
    basket = next;
    draft = null;
    changed();
    await persist();
  }

  Future<void> replaceVariant(int index, PosVariant variant) async {
    if (!editable || variant.price == null) return;
    final lines = basket!.lines.toList();
    final old = lines[index];
    if (old.variant.id == variant.id) return;
    final existing = lines.indexWhere((l) => l.variant.id == variant.id);
    final quantity =
        old.quantity + (existing < 0 ? Decimal.zero : lines[existing].quantity);
    if (quantity > variant.available) {
      notice = PosKeys.lowStock;
      changed();
      return;
    }
    final discount =
        old.discount + (existing < 0 ? Decimal.zero : lines[existing].discount);
    final next = PosLine(
      variant: variant,
      quantity: quantity,
      discount: discount,
    );
    if (next.total.isNegative) {
      notice = PosKeys.invalidAmount;
      changed();
      return;
    }
    if (existing < 0) {
      lines[index] = next;
    } else {
      lines[existing] = next;
      lines.removeAt(index);
    }
    _barcodeCache.clear();
    await _update(basket!.change(lines: lines));
  }

  Future<void> quantity(int index, Decimal value) async {
    if (!editable || value <= Decimal.zero) return;
    final lines = basket!.lines.toList();
    if (value > lines[index].variant.available) {
      notice = PosKeys.lowStock;
      changed();
      return;
    }
    final next = lines[index].change(quantity: value);
    if (next.total.isNegative) {
      notice = PosKeys.invalidAmount;
      changed();
      return;
    }
    lines[index] = next;
    await _update(basket!.change(lines: lines));
  }

  Future<void> remove(int index) async {
    if (!editable) return;
    final lines = basket!.lines.toList();
    removed = lines.removeAt(index);
    await _update(basket!.change(lines: lines));
  }

  Future<void> undo() async {
    final line = removed;
    if (!editable || line == null) return;
    final lines = basket!.lines.toList();
    final existing = lines.indexWhere((l) => l.variant.id == line.variant.id);
    if (existing >= 0) {
      final quantity = lines[existing].quantity + line.quantity;
      if (quantity > line.variant.available) {
        notice = PosKeys.lowStock;
        changed();
        return;
      }
      lines[existing] = lines[existing].change(
        quantity: quantity,
        discount: lines[existing].discount + line.discount,
      );
    } else {
      lines.add(line);
    }
    removed = null;
    await _update(basket!.change(lines: lines));
  }

  Decimal gross({int? index}) {
    if (index != null)
      return basket!.lines[index].variant.price!.amount *
          basket!.lines[index].quantity;
    return basket!.lines.fold(
      Decimal.zero,
      (sum, l) => sum + l.variant.price!.amount * l.quantity,
    );
  }

  Decimal discountAllowance({int? index}) {
    final current = basket!;
    final allDiscount =
        current.lines.fold(Decimal.zero, (sum, l) => sum + l.discount) +
        posDecimal(current.discount);
    final existing = index == null
        ? posDecimal(current.discount)
        : current.lines[index].discount;
    final limit = capPercent == null || can('discount.exceptional')
        ? gross()
        : gross() * capPercent! * Decimal.parse('0.01');
    final remaining = limit - allDiscount + existing;
    final rowLimit = index == null
        ? gross() -
              current.lines.fold(Decimal.zero, (sum, l) => sum + l.discount)
        : gross(index: index) *
              (capPercent == null || can('discount.exceptional')
                  ? Decimal.one
                  : capPercent! * Decimal.parse('0.01'));
    final result = remaining < rowLimit ? remaining : rowLimit;
    return result < Decimal.zero ? Decimal.zero : result;
  }

  Future<void> discount(Decimal amount, {int? index}) async {
    if (!editable || !can('sales.discount') || amount < Decimal.zero) return;
    if (amount > discountAllowance(index: index)) {
      notice = PosKeys.discountCap;
      changed();
      return;
    }
    final lines = basket!.lines.toList();
    if (index != null) {
      final next = lines[index].change(discount: amount);
      if (next.total.isNegative) {
        notice = PosKeys.invalidAmount;
        changed();
        return;
      }
      lines[index] = next;
      await _update(basket!.change(lines: lines));
    } else {
      await _update(basket!.change(discount: amount.toString()));
    }
  }

  Future<void> customer(int? id, String? name) async {
    if (basket?.pending != null || !can('sales.create')) return;
    final branch = (shift!['pos_terminals'] as Map)['branch_id'] as int;
    final lists = await repo.lists(
      branch,
      shift!['pos_terminal_id'] as int,
      customer: id,
    );
    priceLists
      ..clear()
      ..addAll(lists);
    customerContext = id == null
        ? null
        : await repo.customerContext(session!, id, basket!.currency);
    await _update(
      basket!.change(
        customerId: id,
        customerName: name,
        clearCustomer: id == null,
      ),
    );
  }

  Future<void> changeList(
    PosJson list, {
    int? invoiceCurrency,
  }) => perform(() async {
    if (basket?.pending != null) return;
    final currency = invoiceCurrency ?? list['currency_id'] as int;
    final changedCurrency = currency != basket!.currency;
    final next = basket!.change(
      listId: list['price_list_id'] as int,
      currency: currency,
      discount: changedCurrency ? '0' : null,
      lines: changedCurrency
          ? basket!.lines.map((l) => l.change(discount: Decimal.zero)).toList()
          : null,
    );
    if (next.lines.isEmpty) {
      await _update(next);
      return;
    }
    final result = await repo.rpc('pos_save_draft', {
      'p_session': session,
      'p_uuid': next.uuid,
      'p_header': next.header,
      'p_items': next.items.map((line) => line..remove('unit_price')).toList(),
    });
    _barcodeCache.clear();
    await _update(PosBasket.fromDraft(result));
    if (basket!.customerId != null)
      customerContext = await repo.customerContext(
        session!,
        basket!.customerId!,
        basket!.currency,
      );
  });
  Future<void> resumeHeld(String uuid, {bool refresh = false}) =>
      perform(() async {
        if (basket?.pending != null || basket!.lines.isNotEmpty) return;
        var result = await repo.rpc('pos_read_draft', {
          'p_session': session,
          'p_uuid': uuid,
        });
        if (refresh) {
          final response = await repo.rpc('pos_refresh_draft_prices', {
            'p_session': session,
            'p_uuid': uuid,
          });
          result = response['draft'] as PosJson;
        }
        await _update(PosBasket.fromDraft(result));
        _barcodeCache.clear();
      });
  Future<void> clear() => perform(() async {
    if (basket?.pending != null) return;
    if (basket?.updatedAt != null) await repo.discard(session!, basket!.uuid);
    await newSale();
  });
  Future<void> newSale() async {
    final previous = basket!;
    removed = null;
    customerContext = null;
    _barcodeCache.clear();
    await _update(
      PosBasket(
        uuid: posUuid(),
        listId: previous.listId,
        currency: previous.currency,
      ),
    );
  }

  Future<void> save() async {
    await scans.drained;
    draft = null;
    draft = await repo.save(session!, basket!);
    basket = PosBasket.fromDraft(draft!);
    if (basket!.customerId != null) {
      try {
        customerContext = await repo.customerContext(
          session!,
          basket!.customerId!,
          basket!.currency,
        );
      } catch (_) {
        customerContext = null;
      }
    }
    await persist();
    changed();
  }

  Future<void> hold() => perform(() async {
    if (basket?.pending != null || basket!.lines.isEmpty) return;
    await save();
    await newSale();
  });
  Future<void> submit(PosJson request) => perform(() async {
    if (!await network.isConnected) {
      online = false;
      notice = PosKeys.offline;
      return;
    }
    if (basket!.pending != null) return;
    basket = basket!.change(pending: request);
    await persist();
    final recovery = PosCheckoutRecovery(
      status: repo.status,
      submit: repo.checkout,
    );
    try {
      await _acceptReceipt(await recovery.first(request));
    } on PosCheckoutRejected catch (e) {
      basket = basket!.change(clearPending: true);
      await persist();
      report(e.failure);
    } catch (e) {
      notice = PosKeys.uncertain;
      changed();
      if (e is Failure) report(e);
    }
  });
  Future<void> recover() => perform(() async {
    final pending = basket!.pending;
    if (pending == null) return;
    if (!await network.isConnected) {
      online = false;
      notice = PosKeys.offline;
      return;
    }
    await persist();
    final recovery = PosCheckoutRecovery(
      status: repo.status,
      submit: repo.checkout,
    );
    try {
      await _acceptReceipt(await recovery.retry(pending));
    } on PosCheckoutRejected catch (e) {
      basket = basket!.change(clearPending: true);
      await persist();
      report(e.failure);
    }
  });
  Future<void> _acceptReceipt(PosJson receipt) async {
    if (receipt['status'] != 'POSTED')
      throw StateError('Invalid receipt state');
    basket = basket!.change(receipt: receipt, clearPending: true);
    _barcodeCache.clear();
    await persist();
    changed();
  }
}
