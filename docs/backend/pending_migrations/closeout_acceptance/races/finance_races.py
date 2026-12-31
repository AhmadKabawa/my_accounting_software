"""Run one candidate suite against an explicitly authorized disposable clone."""

import argparse
import json
from contextlib import ExitStack
from uuid import uuid4

import psycopg
from psycopg.types.json import Jsonb
from race_session import (CheckFailed, actor_id, begin, check, connect, fingerprints,
                          fixture_id, overlap, row)


def passed(case):
    print(json.dumps({"case": case, "lock_observed": True, "effects_verified": True}), flush=True)


def transfer(connections, actor):
    db = connections[2]
    fingerprints(db, {
        "public.cancel_money_transfer_draft(uuid,bigint,uuid,timestamptz)": "5c3768ce40ffdc9ea2c7c9ed33aca4e3",
        "public.post_money_transfer(bigint)": "ab82e4b1e9547a1dfc0a75c00f1caa53",
    })
    check(row(db, """select md5(row_to_json(p)::text)='3fc4fcffa616e3c0a061237e5cf0a0d7'
            from pg_policies p where schemaname='public' and tablename='money_transfers'
            and policyname='money_transfer_draft_update_only'""")[0], "transfer policy mismatch")
    src, dst = fixture_id("FROM_BANK"), fixture_id("TO_BANK")
    check(row(db, """select count(*)=2 and count(distinct gl_account_id)=2
        from public.financial_accounts where id in (%s,%s) and is_active and type='BANK'
          and currency_id=erp.base_currency_id() and branch_id is not null""", (src, dst))[0],
          "requires two isolated base-currency banks")
    for mode, abort in (("cancel", False), ("post", False), ("cancel", True),
                        ("post", True), ("duplicate", False)):
        key, tag = uuid4(), uuid4().hex
        begin(db, actor)
        draft = row(db, """select public.save_money_transfer_draft(
            %s,%s,%s,4,4,now(),null,%s)""", (uuid4(), src, dst, tag))[0]
        tid = draft["transfer_id"]
        identity, version = row(db, """select uuid,updated_at from public.money_transfers
            where id=%s and created_by=%s and status='DRAFT' and notes=%s""", (tid, actor, tag))
        db.execute("commit")

        def cancel(c):
            return row(c, "select public.cancel_money_transfer_draft(%s,%s,%s,%s)",
                       (key, tid, identity, version))[0]

        def post(c):
            return row(c, "select public.post_money_transfer(%s)", (tid,))[0]

        first = post if mode == "post" else cancel
        second = post if mode == "cancel" else cancel
        deny = None if abort or mode == "duplicate" else "ERP02"
        result_a, result_b = overlap(connections, (actor, first), (actor, second),
                                     abort=abort, expected=deny)
        if mode == "duplicate":
            check(result_a["replayed"] is False and result_b == {**result_a, "replayed": True},
                  "duplicate cancellation mismatch")
        posted = (second if abort else first) is post
        effects = row(db, """select t.status,
          (select count(*) from erp.money_transfer_cancel_receipts x where x.transfer_id=t.id),
          (select count(*) from public.financial_transactions x where x.source_money_transfer_id=t.id),
          (select count(*) from public.financial_transactions x where x.source_money_transfer_id=t.id
             and x.amount=4 and ((x.direction='OUT' and x.financial_account_id=t.from_account_id)
             or (x.direction='IN' and x.financial_account_id=t.to_account_id))),
          (select count(distinct direction) from public.financial_transactions x where x.source_money_transfer_id=t.id),
          (select count(*) from public.journal_entries j where j.source_type='MONEY_TRANSFER' and j.source_id=t.id),
          (select count(*) from public.journal_entries j where j.source_type='MONEY_TRANSFER' and j.source_id=t.id
             and j.status='POSTED'),
          (select count(*) from public.money_transfers m where m.reversal_of_id=t.id)
          from public.money_transfers t where t.id=%s and t.uuid=%s""", (tid, identity))
        expected = ("POSTED", 0, 2, 2, 2, 1, 1, 0) if posted else ("CANCELLED", 1, 0, 0, 0, 0, 0, 0)
        check(effects == expected, "transfer state or monetary effects mismatch")
        passed(f"transfer-{mode}-{'abort' if abort else 'commit'}")


def invoice(connections, actor):
    db = connections[2]
    fingerprints(db, {
        "erp.capture_invoice_creation()": "ba18aab4ada9694fca4b7bd42ecfa659",
        "public.create_purchase_invoice_draft_once(uuid,jsonb,jsonb)": "800ec595793a585dad00c6673ad86c3d",
        "public.get_purchase_invoice_draft_receipt(uuid,jsonb,jsonb)": "a8166bc8a106e8146b4ec76b4417b3c8",
        "public.save_purchase_invoice_draft(bigint,jsonb,jsonb)": "886fe758a3e48f85ddca5e144adf08eb",
    })
    currency, date = row(db, "select erp.base_currency_id(),erp.local_date()::text")
    for mode in ("commit", "abort", "conflict"):
        key, tag = uuid4(), uuid4().hex
        header = {"branch_id": fixture_id("BRANCH"), "supplier_id": fixture_id("SUPPLIER"),
                  "currency_id": currency, "invoice_date": date, "notes": tag, "exchange_rate": 1}
        line = {"warehouse_id": fixture_id("WAREHOUSE"), "variant_id": fixture_id("VARIANT"),
                "quantity": 2, "unit_cost": 3}

        def create(c, changed=False):
            lines = [{**line, "quantity": 3}] if changed else [line]
            return row(c, "select public.create_purchase_invoice_draft_once(%s,%s,%s)",
                       (key, Jsonb(header), Jsonb(lines)))[0]

        first, second = overlap(connections, (actor, create), (actor, lambda c: create(c, mode == "conflict")),
                                abort=mode == "abort", expected="ERP22" if mode == "conflict" else None,
                                detail="INVOICE_REQUEST_CONFLICT")
        check(first["replayed"] is False, "unexpected first replay")
        if mode == "commit":
            check(second == {**first, "replayed": True}, "invoice identity not recovered")
        if mode == "abort":
            check(second["replayed"] is False, "aborted receipt survived")
        begin(db, actor)
        receipt = row(db, "select public.get_purchase_invoice_draft_receipt(%s)", (key,))[0]
        check(receipt == {**(second if mode == "abort" else first), "replayed": True},
              "committed invoice receipt mismatch")
        db.execute("commit")
        result = row(db, """select i.id,i.doc_status,i.total_amount,i.invoice_number,
              (select count(*) from public.purchase_invoice_items l where l.purchase_invoice_id=i.id),
              (select count(*) from erp.invoice_creation_receipts r where r.actor_id=%s
                and r.request_id=%s and r.invoice_id=i.id and r.invoice_uuid=i.uuid)
              from public.purchase_invoices i where i.notes=%s and i.created_by=%s""",
                     (actor, key, tag, actor))
        check(result == (receipt["invoice_id"], "DRAFT", 6, None, 1, 1), "invoice effects mismatch")
        passed("invoice-" + mode)


def owner(connections, actor):
    db = connections[2]
    fingerprints(db, {
        "public.post_payment(bigint)": "31849ee5c55f059db4d6a5965e056635",
        "erp.post_payment_core(bigint)": "54c71796398bbd540843c4a18cf0697c",
    })
    owner_id, bank = fixture_id("OWNER"), fixture_id("OWNER_BANK")
    party, branch, currency = row(db, """select o.party_id,a.branch_id,a.currency_id
          from public.owners o join public.parties p on o.party_id=p.id cross join public.financial_accounts a
          where o.id=%s and o.is_active and p.is_active and a.id=%s and a.type='BANK' and a.is_active
           and a.currency_id=erp.base_currency_id() and a.branch_id is not null""", (owner_id, bank))
    for mode, abort in (("disable", False), ("post", False), ("disable", True), ("post", True)):
        tag = "race_" + uuid4().hex[:15]
        begin(db, None)
        reason = row(db, """insert into public.payment_reasons(code,name,applies_to,payment_type,gl_account_id,is_active)
          select %s,%s,'PAYMENT','OWNER_CONTRIBUTION',r.gl_account_id,true from public.payment_reasons r
          where r.id=%s and r.applies_to='PAYMENT' and r.payment_type='OWNER_CONTRIBUTION'
            and r.is_active and r.gl_account_id is not null returning id""",
                     (tag, tag, fixture_id("REASON_TEMPLATE")))[0]
        db.execute("commit")
        begin(db, actor)
        draft = row(db, """select public.save_owner_payment_draft(
           %s,%s,%s,%s,'OWNER_CONTRIBUTION',now(),%s,%s,%s,4,'BANK_TRANSFER',null,%s)""",
                    (uuid4(), owner_id, party, branch, reason, bank, currency, tag))[0]
        payment = draft["payment_id"]
        check(draft["status"] == "DRAFT" and draft["replayed"] is False, "not a fresh owner draft")
        db.execute("commit")

        def disable(c):
            return row(c, """update public.payment_reasons set is_active=false
                       where id=%s and code=%s and is_active returning id""", (reason, tag))[0]

        def post(c):
            return row(c, "select public.post_payment(%s)", (payment,))[0]

        actions = [(None, disable), (actor, post)]
        if mode == "post":
            actions.reverse()
        reject = mode == "disable" and not abort
        overlap(connections, *actions, abort=abort, expected="ERP17" if reject else None,
                detail="OWNER_REASON_UNAVAILABLE")
        posted = (mode == "post") != abort
        state = row(db, """select p.status,r.is_active,
             (select count(*) from public.payment_lines l where l.payment_id=p.id),
             (select count(*) from public.financial_transactions f join public.payment_lines l
                on l.id=f.source_payment_line_id where l.payment_id=p.id),
             (select count(*) from public.financial_transactions f where f.source_payment_line_id=%s
                and f.amount=4 and f.direction='IN' and f.financial_account_id=%s),
             (select count(*) from public.journal_entries j where j.source_type='PAYMENT' and j.source_id=p.id),
             (select count(*) from public.journal_entries j where j.source_type='PAYMENT' and j.source_id=p.id
                and j.status='POSTED')
             from public.payments p join public.payment_reasons r on r.id=p.reason_id
             where p.id=%s and r.id=%s and r.code=%s""", (draft["payment_line_id"], bank, payment, reason, tag))
        check(state == (("POSTED" if posted else "DRAFT"), mode == "disable" and abort, 1,
                        int(posted), int(posted), int(posted), int(posted)), "owner posting effects mismatch")
        passed(f"owner-{mode}-{'abort' if abort else 'commit'}")


if __name__ == "__main__":
    suites = {"owner": owner, "invoice": invoice, "transfer": transfer}
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("suite", choices=suites)
    args = parser.parse_args()
    try:
        with ExitStack() as stack:
            sessions = tuple(connect(stack) for _ in range(3))
            suites[args.suite](sessions, actor_id(sessions[2]))
    except CheckFailed as exc:
        raise SystemExit("FAILED: " + str(exc)) from None
    except Exception as exc:
        code = exc.sqlstate if isinstance(exc, psycopg.Error) else None
        raise SystemExit("FAILED: " + (code or type(exc).__name__)) from None
