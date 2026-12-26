import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:decimal/decimal.dart';

class ReorderScope {
  const ReorderScope(this.snapshot);
  final AccessSnapshot? snapshot;
  static const read = Permission('inventory.view');
  static const manage = Permission('catalog.manage');
  static const purchase = Permission('purchasing.create');
  static const selection = Permission('catalog.manage|purchasing.create');
  bool can(Permission permission) =>
      snapshot?.permissions.any((p) => p.covers(permission)) ?? false;
  List<AccessWarehouse> get warehouses => !can(read) ? [] :
      snapshot!.warehouses.where((w) => w.branchId == null || w.type == 'CENTRAL'
        ? can(const Permission('warehouse.central.access'))
        : snapshot!.viewableBranches.any((b) => b.id == w.branchId)).toList()
      ..sort((a,b) { final c = a.name.compareTo(b.name); return c == 0 ? a.id.compareTo(b.id) : c; });
  bool reads(int id) => warehouses.any((w) => w.id == id);
  bool operates(int id) => warehouses.any((w) => w.id == id &&
      (w.branchId == null || w.type == 'CENTRAL' ||
        snapshot!.branches.any((b) => b.id == w.branchId && b.canOperate)));
  bool writes(int id) => can(manage) && operates(id);
  String name(int id) => warehouses.where((w) => w.id == id).firstOrNull?.name ?? '';
}

class ReorderLevel {
  const ReorderLevel({required this.variantId, required this.warehouseId,
    required this.productId, required this.product, required this.sku,
    required this.variant, required this.onHand, required this.reserved,
    required this.available, required this.incoming, required this.below,
    this.color, this.size, this.minimum, this.reorder, this.active = true});
  final int variantId, warehouseId, productId;
  final String product, sku, variant;
  final String? color, size;
  final Decimal onHand, reserved, available, incoming;
  final Decimal? minimum, reorder;
  final bool below, active;
  static Decimal? quantity(Object? value) =>
      value == null ? null : Decimal.parse(value.toString());
  factory ReorderLevel.fromJson(Map<String,dynamic> j) => ReorderLevel(
    variantId:j['variant_id'] as int, warehouseId:j['warehouse_id'] as int,
    productId:j['product_id'] as int, product:j['product_name'] as String,
    sku:j['sku'] as String, variant:j['variant_name'] as String? ?? '',
    color:j['color_name'] as String?, size:j['size_name'] as String?,
    onHand:quantity(j['quantity_on_hand'])!, reserved:quantity(j['quantity_reserved'])!,
    available:quantity(j['quantity_available'])!, incoming:quantity(j['quantity_incoming'])!,
    minimum:quantity(j['min_quantity']), reorder:quantity(j['reorder_quantity']),
    below:j['below_min'] as bool, active:j['variant_active'] as bool);
  Decimal? get proposedQuantity {
    if (!active || !below || minimum == null) return null;
    final value = reorder ?? (minimum! - available - incoming);
    return value > Decimal.zero ? value : null;
  }
}

/// Parse exact numeric(20,4) input without binary floating point or rounding.
/// Empty is a distinct, permitted value; invalid is checked independently.
class LevelInput {
  const LevelInput(this.text);
  final String text;
  String get normalized {
    var value = text.trim().replaceAll('٫','.');
    for (var i=0;i<10;i++) {
      value=value.replaceAll('٠١٢٣٤٥٦٧٨٩'[i],'$i')
        .replaceAll('۰۱۲۳۴۵۶۷۸۹'[i],'$i');
    }
    return value;
  }
  bool get empty => normalized.isEmpty;
  bool get valid => empty || RegExp(r'^\d{1,16}(\.\d{1,4})?$').hasMatch(normalized);
  Decimal? get value => valid && !empty ? Decimal.parse(normalized) : null;
}

class LevelEdit {
  LevelEdit(this.variantId,{required this.originalMin,required this.originalReorder,
    required this.minText,required this.reorderText});
  factory LevelEdit.fromRow(ReorderLevel r) => LevelEdit(r.variantId,
    originalMin:r.minimum,originalReorder:r.reorder,
    minText:r.minimum?.toString()??'',reorderText:r.reorder?.toString()??'');
  final int variantId;
  final Decimal? originalMin,originalReorder;
  String minText,reorderText;
  LevelInput get min => LevelInput(minText);
  LevelInput get order => LevelInput(reorderText);
  bool get valid => min.valid && order.valid && (!min.empty || order.empty);
  bool get deletes => min.empty && order.empty && originalMin != null;
  bool get changed => !valid || min.value != originalMin || order.value != originalReorder;
  Map<String,Object?> payload(int warehouse) => {
    'variant_id':variantId,'warehouse_id':warehouse,
    'min_quantity':min.value?.toString(),'reorder_quantity':order.value?.toString(),
  };
}

class StoredLevel {
  const StoredLevel(this.variantId,this.minimum,this.reorder);
  final int variantId;
  final Decimal minimum;
  final Decimal? reorder;
  factory StoredLevel.fromJson(Map<String,dynamic> j) => StoredLevel(j['variant_id'] as int,
    ReorderLevel.quantity(j['min_quantity'])!, ReorderLevel.quantity(j['reorder_quantity']));
}

class LevelCopy {
  const LevelCopy(this.edits,this.additions,this.updates);
  final List<LevelEdit> edits;
  final int additions,updates;
  factory LevelCopy.preview(List<StoredLevel> source,List<StoredLevel> target,{required bool replace}) {
    final existing={for(final row in target)row.variantId:row};
    final edits=<LevelEdit>[];
    var additions=0,updates=0;
    for(final row in source) {
      final old=existing[row.variantId];
      if(old!=null && (!replace || (old.minimum==row.minimum && old.reorder==row.reorder))) continue;
      if(old==null){additions++;}else{updates++;}
      edits.add(LevelEdit(row.variantId,originalMin:old?.minimum,originalReorder:old?.reorder,
        minText:row.minimum.toString(),reorderText:row.reorder?.toString()??''));
    }
    return LevelCopy(edits,additions,updates);
  }
}
