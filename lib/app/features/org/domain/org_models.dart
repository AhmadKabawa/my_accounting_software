import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/foundation/types/paged_query.dart';
import 'package:accounting_software/app/core/foundation/types/sort_criteria.dart';

enum WarehouseType {
  general('GENERAL'),
  shopFloor('SHOP_FLOOR'),
  central('CENTRAL'),
  returns('RETURNS'),
  damaged('DAMAGED');

  const WarehouseType(this.code);
  final String code;

  bool get forcedNonSellable => this == returns || this == damaged;

  static WarehouseType parse(String? value) =>
      values.firstWhere((type) => type.code == value);
}

enum OrgSortField { name, code }

class OrgQuery extends Equatable implements PagedQuery<OrgQuery> {
  const OrgQuery({
    this.search = '',
    this.page = 1,
    this.pageSize = 25,
    this.sort = const SortCriteria.single(OrgSortField.name),
    this.active,
    this.warehouseType,
    this.sellable,
  });

  @override
  final String search;
  @override
  final int page;
  @override
  final int pageSize;
  final SortCriteria<OrgSortField> sort;
  final bool? active;
  final WarehouseType? warehouseType;
  final bool? sellable;

  OrgQuery copyWith({
    String? search,
    int? page,
    int? pageSize,
    SortCriteria<OrgSortField>? sort,
    bool? active,
    bool clearActive = false,
    WarehouseType? warehouseType,
    bool clearWarehouseType = false,
    bool? sellable,
    bool clearSellable = false,
  }) => OrgQuery(
    search: search ?? this.search,
    page: page ?? this.page,
    pageSize: pageSize ?? this.pageSize,
    sort: sort ?? this.sort,
    active: clearActive ? null : active ?? this.active,
    warehouseType: clearWarehouseType
        ? null
        : warehouseType ?? this.warehouseType,
    sellable: clearSellable ? null : sellable ?? this.sellable,
  );

  @override
  OrgQuery withSearch(String value) => copyWith(search: value, page: 1);

  @override
  OrgQuery withPage(int value) => copyWith(page: value);

  @override
  OrgQuery cleared() => copyWith(
    search: '',
    page: 1,
    clearActive: true,
    clearWarehouseType: true,
    clearSellable: true,
  );

  @override
  bool get hasActiveFilters =>
      search.isNotEmpty ||
      active != null ||
      warehouseType != null ||
      sellable != null;

  @override
  List<Object?> get props => [
    search,
    page,
    pageSize,
    sort,
    active,
    warehouseType,
    sellable,
  ];
}

class Branch extends Equatable {
  const Branch({
    required this.id,
    required this.code,
    required this.name,
    this.address,
    this.phone,
    required this.isActive,
  });

  final int id;
  final String code;
  final String name;
  final String? address;
  final String? phone;
  final bool isActive;

  @override
  List<Object?> get props => [id, code, name, address, phone, isActive];
}

class Warehouse extends Equatable {
  const Warehouse({
    required this.id,
    this.branchId,
    required this.code,
    required this.name,
    required this.type,
    required this.isSellable,
    required this.isOnlineFulfillment,
    required this.isActive,
    this.address,
  });

  final int id;
  final int? branchId;
  final String code;
  final String name;
  final WarehouseType type;
  final bool isSellable;
  final bool isOnlineFulfillment;
  final bool isActive;
  final String? address;

  @override
  List<Object?> get props => [
    id,
    branchId,
    code,
    name,
    type,
    isSellable,
    isOnlineFulfillment,
    isActive,
    address,
  ];
}

class BranchDraft extends Equatable {
  const BranchDraft({
    required this.code,
    required this.name,
    this.address,
    this.phone,
  });

  final String code;
  final String name;
  final String? address;
  final String? phone;

  bool get isValid =>
      _validText(code, 50) &&
      _validText(name, 150) &&
      (phone?.trim().length ?? 0) <= 50;

  @override
  List<Object?> get props => [code, name, address, phone];
}

class WarehouseDraft extends Equatable {
  const WarehouseDraft({
    this.branchId,
    required this.code,
    required this.name,
    required this.type,
    required this.isSellable,
    required this.isOnlineFulfillment,
    this.address,
  });

  final int? branchId;
  final String code;
  final String name;
  final WarehouseType type;
  final bool isSellable;
  final bool isOnlineFulfillment;
  final String? address;

  bool get isValid =>
      _validText(code, 50) &&
      _validText(name, 150) &&
      (type == WarehouseType.central ? branchId == null : branchId != null);

  bool get effectiveSellable => !type.forcedNonSellable && isSellable;

  @override
  List<Object?> get props => [
    branchId,
    code,
    name,
    type,
    isSellable,
    isOnlineFulfillment,
    address,
  ];
}

bool _validText(String value, int max) =>
    value.trim().isNotEmpty && value.trim().length <= max;
