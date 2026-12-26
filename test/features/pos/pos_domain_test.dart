import 'dart:async';
import 'dart:convert';

import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/keys/erp_error_keys.dart';
import 'package:accounting_software/app/features/pos/domain/pos_checkout_recovery.dart';
import 'package:accounting_software/app/features/pos/domain/pos_models.dart';

void main() {
  test('Arabic digits and keyboard fallback preserve raw candidate', () {
    expect(posBarcodeCandidates('١٢٣'), ['123']);
    expect(posBarcodeCandidates('شلا١٢'), ['شلا12','ab12']);
    expect(posNumber('١٬٢٣٤٫٥٠'), '1234.50');
  });
  test('UUID has RFC 4122 version and variant and is not reused', () {
    final a=posUuid(),b=posUuid();
    expect(a,matches(RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$')));
    expect(a,isNot(b));
  });
  test('queued scans preserve order even if lookup fails', () async {
    final queue=PosScanQueue(),gate=Completer<void>();
    final seen=<int>[];
    final first=queue.add(()async{await gate.future;seen.add(1);throw StateError('unknown');});
    final failure=expectLater(first,throwsStateError);
    final second=queue.add(()async{seen.add(2);});
    final third=queue.add(()async{seen.add(3);});
    expect(seen,isEmpty);
    gate.complete();
    await failure;
    await Future.wait([second,third]);
    expect(seen,[1,2,3]);
  });
  test('100-line basket uses decimal, persisted payload retains UUID', () {
    final lines=List.generate(100,(i)=>PosLine(
      variant:PosVariant({'variant_id':i,'warehouse_id':1,'currency_id':2,'unit_price':'0.10','available':'12'}),
      quantity:Decimal.fromInt(3),discount:Decimal.parse('0.01')));
    final basket=PosBasket(uuid:posUuid(),listId:4,currency:2,lines:lines,discount:'1');
    expect(basket.estimate.amount,Decimal.parse('28'));
    final pending={'p_uuid':basket.uuid,'p_items':basket.items};
    final restored=PosBasket.fromJson(jsonDecode(jsonEncode(basket.change(pending:pending).toJson())) as PosJson);
    expect(restored.pending,pending);
    expect(restored.estimate,basket.estimate);
    expect(restored.lines.length,100);
  });
  test('timeout after commit returns receipt; no resubmission', ()async {
    var submits=0;
    final request={'p_uuid':posUuid()};
    final recovery=PosCheckoutRecovery(status:(_)async=>{'status':'POSTED','invoice_number':'S-1'},
      submit:(_)async{submits++;throw TimeoutException('lost response');});
    expect((await recovery.first(request))['invoice_number'],'S-1');
    expect((await recovery.retry(request))['invoice_number'],'S-1');
    expect(submits,1);
  });
  test('retry checks status and resends identical payload only when not found', ()async {
    final request={'p_uuid':posUuid(),'p_items':[{'quantity':'2'}]};
    final order=<String>[];
    final recovery=PosCheckoutRecovery(status:(_)async{order.add('status');return {'status':'NOT_FOUND'};},
      submit:(actual)async{order.add('submit');expect(identical(actual,request),isTrue);return {'status':'POSTED'};});
    expect((await recovery.retry(request))['status'],'POSTED');
    expect(order,['status','submit']);
  });
  test('ERP rejection with verified NOT_FOUND unlocks only the rejected request', () async {
    final recovery=PosCheckoutRecovery(status:(_)async=>{'status':'NOT_FOUND'},
      submit:(_)async=>throw ValidationFailure(messageKey:ErpErrorKeys.fromCode('ERP26')));
    await expectLater(recovery.first({'p_uuid':posUuid()}),throwsA(isA<PosCheckoutRejected>()));
  });
  test('unavailable status never triggers a retry', () async {
    final recovery=PosCheckoutRecovery(status:(_)async=>throw TimeoutException('status'),
      submit:(_)async=>fail('must not resubmit'));
    await expectLater(recovery.retry({'p_uuid':posUuid()}),throwsA(isA<TimeoutException>()));
  });
}
