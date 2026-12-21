import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/parties/domain/party_models.dart';
import 'package:accounting_software/app/features/parties/domain/party_children.dart';

class PartyDetailState extends Equatable {
  const PartyDetailState({
    this.loading = false,
    this.role,
    this.failure,
    this.busy = false,
    this.writeFailure,
    this.balances = const [],
    this.balanceFailure,
    this.addresses,
    this.notes,
    this.childrenLoading = false,
    this.childrenFailure,
    this.noteStatus,
    this.childPage = 1,
    this.childPageSize = 25,
    this.noteCounts = const {},
    this.noteCountsLoading = false,
  });
  final bool loading;
  final PartyRole? role;
  final Failure? failure;
  final bool busy;
  final Failure? writeFailure;
  final List<PartyBalance> balances;
  final Failure? balanceFailure;
  final PaginatedResult<CustomerAddress>? addresses;
  final PaginatedResult<SupplierNote>? notes;
  final bool childrenLoading;
  final Failure? childrenFailure;
  final SupplierNoteStatus? noteStatus;
  final int childPage;
  final int childPageSize;
  final Map<String, int?> noteCounts;
  final bool noteCountsLoading;

  PartyDetailState copyWith({
    bool? busy,
    PartyRole? role,
    Failure? writeFailure,
    bool clearWriteFailure = false,
    List<PartyBalance>? balances,
    Failure? balanceFailure,
    PaginatedResult<CustomerAddress>? addresses,
    PaginatedResult<SupplierNote>? notes,
    bool? childrenLoading,
    Failure? childrenFailure,
    bool clearChildren = false,
    bool clearChildrenFailure = false,
    SupplierNoteStatus? noteStatus,
    bool changeStatus = false,
    int? childPage,
    int? childPageSize,
    Map<String, int?>? noteCounts,
    bool? noteCountsLoading,
  }) => PartyDetailState(
    loading: loading,
    role: role ?? this.role,
    failure: failure,
    busy: busy ?? this.busy,
    writeFailure: clearWriteFailure ? null : writeFailure ?? this.writeFailure,
    balances: balances ?? this.balances,
    balanceFailure: balanceFailure ?? this.balanceFailure,
    addresses: clearChildren ? addresses : addresses ?? this.addresses,
    notes: clearChildren ? notes : notes ?? this.notes,
    childrenLoading: childrenLoading ?? this.childrenLoading,
    childrenFailure: clearChildren || clearChildrenFailure ? childrenFailure :
        childrenFailure ?? this.childrenFailure,
    noteStatus: changeStatus ? noteStatus : this.noteStatus,
    childPage: childPage ?? this.childPage,
    childPageSize: childPageSize ?? this.childPageSize,
    noteCounts: noteCounts ?? this.noteCounts,
    noteCountsLoading: noteCountsLoading ?? this.noteCountsLoading,
  );

  @override
  List<Object?> get props => [
    loading, role, failure, busy, writeFailure, balances, balanceFailure,
    addresses, notes, childrenLoading, childrenFailure, noteStatus, childPage, childPageSize, noteCounts, noteCountsLoading,
  ];
}
