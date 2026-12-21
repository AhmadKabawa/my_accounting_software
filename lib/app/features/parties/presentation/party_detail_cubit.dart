import 'dart:async';
import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/config/app_config.dart';
import 'package:accounting_software/app/features/parties/domain/party_models.dart';
import 'package:accounting_software/app/features/parties/domain/party_children.dart';
import 'package:accounting_software/app/features/parties/domain/parties_repository.dart';
import 'package:accounting_software/app/features/parties/presentation/party_access.dart';
import 'package:accounting_software/app/features/parties/presentation/party_detail_state.dart';

class PartyDetailCubit extends Cubit<PartyDetailState> {
  PartyDetailCubit(this.repository, this.access, this.kind, {int? roleId})
      : _roleId = roleId, super(const PartyDetailState());
  final PartiesRepository repository;
  final PartyAccess access;
  final PartyKind kind;
  int? _roleId;
  int _readSequence = 0;
  int _childSequence = 0;

  Future<void> load() async {
    final sequence = ++_readSequence;
    _childSequence++;
    if (!access.read(kind)) {
      emit(const PartyDetailState(failure: PermissionFailure()));
      return;
    }
    final id = _roleId;
    if (id == null) return;
    emit(const PartyDetailState(loading: true));
    final result = await repository.role(kind, id);
    if (isClosed || sequence != _readSequence) return;
    result.fold(
      (failure) => emit(PartyDetailState(failure: failure)),
      (role) => emit(role.draft.kind != kind || role.id != id
          ? const PartyDetailState(failure: UnexpectedFailure())
          : PartyDetailState(role: role)),
    );
    final row = state.role;
    if (row == null || !access.read(kind)) return;
    await Future.wait([_loadBalances(row, sequence), loadChildren()]);
  }

  Future<void> _loadBalances(PartyRole row, int sequence) async {
    if (!access.balancesRead) return;
    final response = await repository.balances([row.partyId]);
    if (isClosed || sequence != _readSequence || !access.read(kind)) return;
    response.fold(
      (failure) => emit(state.copyWith(balanceFailure: failure)),
      (items) => emit(state.copyWith(balances: items)),
    );
  }

  Future<void> loadChildren({
    int page = 1, int? pageSize, SupplierNoteStatus? status, bool changeStatus = false,
    bool append = false,
  }) async {
    final role = state.role;
    if (role == null || !access.read(kind)) return;
    if (append && state.childrenLoading) return;
    final oldAddresses = append ? state.addresses : null;
    final sequence = ++_childSequence;
    final nextStatus = changeStatus ? status : state.noteStatus;
    final size = AppConfig.resolvePageSize(pageSize ?? state.childPageSize);
    emit(state.copyWith(
      childrenLoading: true, clearChildren: !append, clearChildrenFailure: true, childPage: page,
      childPageSize: size,
      changeStatus: true, noteStatus: nextStatus,
    ));
    if (kind == PartyKind.customer) {
      final response = await repository.addresses(role.id, page, pageSize: size);
      if (isClosed || sequence != _childSequence || !access.read(kind)) return;
      response.fold(
        (failure) => emit(state.copyWith(
          childrenLoading: false, childrenFailure: failure,
        )),
        (items) => emit(state.copyWith(childrenLoading: false,
          addresses: oldAddresses == null ? items : PaginatedResult(
            items: [...oldAddresses.items, ...items.items.where(
              (a) => !oldAddresses.items.any((old) => old.id == a.id))],
            totalCount: items.totalCount, currentPage: items.currentPage,
            totalPages: items.totalPages, totalIsExact: items.totalIsExact,
          ))),
      );
    } else if (access.notesRead) {
      final request = repository.notes(role.id, nextStatus, page, pageSize: size);
      unawaited(_loadNoteCounts(role.id, sequence));
      final response = await request;
      if (isClosed || sequence != _childSequence || !access.read(kind) ||
          !access.notesRead) return;
      response.fold(
        (failure) => emit(state.copyWith(
          childrenLoading: false, childrenFailure: failure,
        )),
        (items) => emit(state.copyWith(childrenLoading: false, notes: items)),
      );
    } else {
      emit(state.copyWith(
        childrenLoading: false, childrenFailure: const PermissionFailure(),
      ));
    }
  }

  Future<void> loadMoreAddresses() async {
    final rows = state.addresses;
    if (rows == null || !rows.hasNextPage) return;
    await loadChildren(page: rows.currentPage + 1, append: true);
  }

  Future<void> _loadNoteCounts(int supplierId, int sequence) async {
    emit(state.copyWith(noteCountsLoading: true, noteCounts: const {}));
    final entries = await Future.wait({
      'all': null,
      'open': SupplierNoteStatus.open,
      'resolved': SupplierNoteStatus.resolved,
    }.entries.map((entry) async {
      try {
        final result = await repository.notes(supplierId, entry.value, 1, pageSize: 1);
        return MapEntry(entry.key, result.fold<int?>(
          (_) => null, (rows) => rows.totalIsExact ? rows.totalCount : null,
        ));
      } catch (_) {
        return MapEntry<String, int?>(entry.key, null);
      }
    }));
    if (isClosed || sequence != _childSequence || !access.read(kind) ||
        !access.notesRead) return;
    emit(state.copyWith(noteCountsLoading: false,
      noteCounts: Map.unmodifiable(Map.fromEntries(entries))));
  }

  Future<T?> _write<T>(
    bool allowed, Future<Either<Failure, T>> Function() action,
  ) async {
    if (isClosed || state.busy) return null;
    if (!allowed) {
      emit(state.copyWith(writeFailure: const PermissionFailure()));
      return null;
    }
    emit(state.copyWith(busy: true, clearWriteFailure: true));
    final result = await action();
    if (isClosed) return null;
    return result.fold(
      (failure) {
        emit(state.copyWith(busy: false, writeFailure: failure));
        return null;
      },
      (value) {
        emit(state.copyWith(busy: false));
        return value;
      },
    );
  }

  void clearFailure() => emit(state.copyWith(clearWriteFailure: true));

  Future<PartyRole?> save(PartySaveRequest request) async {
    final saved = await _write(
      request.role.kind == kind && access.write(kind) &&
          (request.party == null || access.manage) &&
          (request.partyId != null || access.manage) &&
          (_roleId == null || request.roleId == _roleId),
      () => repository.save(request),
    );
    if (saved != null && !isClosed) {
      _roleId = saved.id;
      emit(state.copyWith(role: saved));
    }
    return saved;
  }

  Future<void> toggleActive() async {
    final row = state.role;
    if (row == null) return;
    final saved = await _write(
      access.write(kind),
      () => repository.setActive(kind, row.id, !row.active),
    );
    if (saved != null && !isClosed) emit(state.copyWith(role: saved));
  }

  Future<CustomerAddress?> saveAddress(
    CustomerAddressDraft draft, {int? id}
  ) async {
    final role = state.role;
    if (role == null) return null;
    final saved = await _write(
      kind == PartyKind.customer && access.manage,
      () => repository.saveAddress(role.id, draft, addressId: id),
    );
    if (!isClosed) await loadChildren();
    return saved;
  }

  Future<SupplierNote?> saveNote(
    SupplierNoteDraft draft, {int? id}
  ) async {
    final role = state.role;
    if (role == null) return null;
    final saved = await _write(
      kind == PartyKind.supplier && access.notesWrite,
      () => repository.saveNote(role.id, draft, noteId: id),
    );
    if (!isClosed) await loadChildren();
    return saved;
  }

  Future<void> noteStatus(SupplierNote note) async {
    final role = state.role;
    if (role == null || note.supplierId != role.id) return;
    await _write(
      kind == PartyKind.supplier && access.notesWrite,
      () => repository.setNoteStatus(
        role.id, note.id, note.status == SupplierNoteStatus.open
            ? SupplierNoteStatus.resolved : SupplierNoteStatus.open,
      ),
    );
    if (!isClosed) await loadChildren(page: state.childPage);
  }
}
