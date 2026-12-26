import 'package:accounting_software/app/features/inventory/reorder_levels/domain/reorder_level.dart';
import 'package:accounting_software/app/features/inventory/reorder_levels/domain/reorder_query.dart';
import 'package:accounting_software/app/features/inventory/reorder_levels/presentation/reorder_draft.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'reorder_fixtures.dart';

void main(){
  test('numeric precision, negatives, explicit zero, blank and Arabic input',(){
    for(final value in ['-1','1.00001','abc','99999999999999999','NaN','1e2']){
      expect(LevelInput(value).valid,isFalse,reason:value);
    }
    expect(const LevelInput('0').value,Decimal.zero);
    expect(const LevelInput('٠٫١٢٣٤').value,Decimal.parse('0.1234'));
    expect(const LevelInput('').valid,isTrue);
    expect(const LevelInput('').value,isNull);
    final edit=LevelEdit.fromRow(row(order:'3'))
      ..minText='';
    expect(edit.valid,isFalse);
    edit.reorderText='';
    expect(edit.deletes,isTrue);
    expect(edit.valid,isTrue);
    final unset=LevelEdit.fromRow(row(min:null,below:false));
    expect(unset.changed,isFalse);
    unset.minText='0';
    expect(unset.changed,isTrue);
    expect(unset.deletes,isFalse);
  });
  test('copy preview missing-only and replace compare exact quantities',(){
    final source=[StoredLevel(1,Decimal.one,null),StoredLevel(2,Decimal.zero,Decimal.one),
      StoredLevel(3,Decimal.one,null)];
    final target=[StoredLevel(1,Decimal.zero,null),StoredLevel(3,Decimal.one,null)];
    final missing=LevelCopy.preview(source,target,replace:false);
    expect(missing.additions,1);expect(missing.updates,0);
    expect(missing.edits.single.variantId,2);
    final replace=LevelCopy.preview(source,target,replace:true);
    expect(replace.additions,1);expect(replace.updates,1);
    expect(replace.edits.map((e)=>e.variantId),[1,2]);
  });
  test('draft changes keyed by variant survive unrelated page rows and revert',(){
    final draft=ReorderDraft();
    addTearDown(draft.dispose);
    draft.change(row(),minimum:'0');
    draft.change(row(id:2),reorder:'9');
    expect(draft.edits.length,2);
    expect(draft.of(1)!.min.value,Decimal.zero);
    draft.change(row(),minimum:'5.0');
    expect(draft.of(1),isNull);
    expect(draft.of(2)!.order.value,Decimal.fromInt(9));
    draft.discard();expect(draft.dirty,isFalse);
  });
  test('required warehouse persists clear and paging, permissions fail closed',(){
    final q=ReorderQuery(warehouse:1,category:3,search:'sku',status:ReorderStatus.low);
    expect(q.withPage(2).warehouse,1);
    expect(q.cleared().warehouse,1);
    expect(q.cleared().hasActiveFilters,isFalse);
    final scope=fixtureScope();
    expect(scope.warehouses.map((w)=>w.id),[1,4,2]);
    expect(scope.writes(1),isTrue);expect(scope.writes(2),isFalse);
    expect(scope.reads(3),isFalse);expect(fixtureScope(manage:false).writes(1),isFalse);
    expect(fixtureScope(read:false).warehouses,isEmpty);
  });
  test('purchase proposal explicit reorder quantity or net positive shortage',(){
    expect(row(order:'8').proposedQuantity,Decimal.fromInt(8));
    expect(row().proposedQuantity,Decimal.fromInt(2));
    expect(row(order:'0').proposedQuantity,isNull);
    expect(row(incoming:'4').proposedQuantity,isNull);
    expect(row(below:false).proposedQuantity,isNull);
    expect(row(active:false).proposedQuantity,isNull);
    expect(row(min:null).proposedQuantity,isNull);
  });
}
