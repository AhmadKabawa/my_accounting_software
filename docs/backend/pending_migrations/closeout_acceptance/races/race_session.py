"""Helpers for a local, disposable PostgreSQL clone. No network targets."""

import json
import os
import re
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from uuid import UUID

import psycopg


class CheckFailed(Exception):
    """Only raise with fixed labels, never SQL or fixture values."""


def check(ok, label):
    if not ok:
        raise CheckFailed(label)


def required(name):
    value = os.environ.get("VAUDE_RACE_" + name, "")
    check(bool(value), "missing " + name)
    return value


def fixture_id(name):
    value = required(name)
    check(re.fullmatch(r"[1-9][0-9]{0,17}", value), "invalid " + name)
    return int(value)


def row(db, sql, args=()):
    result = db.execute(sql, args).fetchmany(2)
    check(len(result) == 1, "expected exactly one row")
    return result[0]


def connect(stack):
    name = required("DATABASE")
    check(re.fullmatch(r"vaude_race_[a-z0-9]{12,32}", name), "unsafe database name")
    check(required("CONFIRM") == "commit-isolated:" + name, "missing isolation confirmation")
    socket = Path(required("SOCKET"))
    check(socket.is_absolute() and socket.is_dir() and "," not in str(socket), "invalid socket directory")
    check(not any(os.environ.get(k) for k in ("PGHOSTADDR", "PGSERVICE", "PGPASSWORD")),
          "connection overrides forbidden")
    port = fixture_id("PORT")
    check(port <= 65535, "invalid port")
    db = psycopg.connect(host=str(socket), dbname=name, user=required("USER"), port=port,
                         connect_timeout=5, autocommit=True, prepare_threshold=None)
    stack.callback(db.close)
    check(row(db, """select current_database()=%s and inet_server_addr() is null
                       and not pg_is_in_recovery()""", (name,))[0], "local isolation check")
    db.execute("set statement_timeout='20s'")
    db.execute("set lock_timeout='8s'")
    db.execute("set idle_in_transaction_session_timeout='45s'")
    db.execute("set search_path=pg_catalog,public")
    return db


def begin(db, actor):
    db.execute("begin isolation level read committed")
    if actor is not None:
        db.execute("set local role authenticated")
        claims = json.dumps({"sub": str(actor), "role": "authenticated"})
        row(db, """select set_config('request.jwt.claim.sub',%s,true),
                          set_config('request.jwt.claims',%s,true)""", (str(actor), claims))
        check(row(db, "select auth.uid()=%s and current_user='authenticated'", (actor,))[0],
              "actor selection failed")


def actor_id(db):
    actor = UUID(required("ACTOR"))
    check(row(db, """select exists (select 1 from public.users u where u.id=%s and u.is_active)
                      and not exists (select 1 from public.user_roles ur join public.roles r on r.id=ur.role_id
                       where ur.user_id=%s and r.code='SUPER_ADMIN')""", (actor, actor))[0],
          "requires an active non-admin test actor")
    return actor


def overlap(connections, first, second, *, abort, expected=None, detail=None):
    """Run A and B on different backends. Only the coordinator can commit B."""
    a, b, monitor = connections
    a_pid, b_pid = a.info.backend_pid, b.info.backend_pid
    check(len({a_pid, b_pid, monitor.info.backend_pid}) == 3, "backend identity collision")
    begin(a, first[0])
    a_value = first[1](a)
    begin(b, second[0])
    with ThreadPoolExecutor(max_workers=1) as pool:
        future = pool.submit(second[1], b)
        try:
            end = time.monotonic() + 5
            blocked = False
            while time.monotonic() < end and not future.done():
                blocked = row(monitor, """select exists (
                  select 1 from pg_stat_activity where pid=%s and wait_event_type='Lock'
                  and %s=any(pg_blocking_pids(pid)))""", (b_pid, a_pid))[0]
                if blocked:
                    break
                time.sleep(0.04)
            check(blocked, "missing A-to-B lock wait")
            a.execute("rollback" if abort else "commit")
            try:
                b_value = future.result(timeout=22)
            except psycopg.Error as error:
                b.execute("rollback")
                if expected is None or error.sqlstate != expected:
                    raise
                check(detail is None or error.diag.message_detail == detail, "wrong error detail")
                return a_value, None
            check(expected is None, "missing expected denial")
            b.execute("commit")
            return a_value, b_value
        finally:
            if a.info.transaction_status != psycopg.pq.TransactionStatus.IDLE:
                a.execute("rollback")
            # Closing the connection also aborts an uncommitted B on failure.


def fingerprints(db, targets):
    for signature, expected in targets.items():
        check(row(db, "select md5(pg_get_functiondef(to_regprocedure(%s)))=%s",
                  (signature, expected))[0], "candidate fingerprint mismatch")
