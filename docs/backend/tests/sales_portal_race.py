"""Only run in a new isolated PG cluster. No external connection strings."""
import os
import pathlib
import subprocess
import sys
import time

if not os.environ.get("RUNNER_TEMP") or os.getenv("PGHOST") != os.environ["RUNNER_TEMP"] + "/portal-pg":
    sys.exit("Requires isolated PG")

def sql(query, error=None):
    proc = subprocess.run(
        ["psql", "-XAtq", "-v", "ON_ERROR_STOP=1"], input=query,
        text=True, capture_output=True, timeout=15,
    )
    if error:
        assert proc.returncode and error in proc.stderr, proc.stderr
    elif proc.returncode:
        raise RuntimeError(proc.stderr)
    return proc.stdout.strip()

def race(statement, other, error=None):
    # Hold the first transaction until a second session has actually blocked.
    cmd = ["psql", "-XAtq", "-v", "ON_ERROR_STOP=1"]
    first = subprocess.Popen(cmd, stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                             text=True)
    first.stdin.write("begin; " + statement + "; select 'ready';\n")
    first.stdin.flush()
    assert first.stdout.readline().strip() == "ready"
    second = subprocess.Popen(cmd, stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                              stderr=subprocess.PIPE, text=True)
    second.stdin.write("set application_name='portal_racer'; " + other + ";\n")
    second.stdin.close()
    try:
        for _ in range(60):
            if sql("select count(*) from pg_stat_activity where application_name='portal_racer' and wait_event_type='Lock'") == "1":
                break
            time.sleep(0.05)
        else:
            raise RuntimeError("no concurrent lock wait")
    finally:
        first.communicate("commit;\n", timeout=10)
    assert first.returncode == 0
    second.wait(timeout=10)
    detail = second.stderr.read()
    if error:
        assert second.returncode and error in detail, detail
    else:
        assert second.returncode == 0, detail

root = pathlib.Path(sys.argv[1])
migration = (root / "135_portal_hardening.sql").read_text()
sync = (root / "134_portal_carts.sql").read_text()
sql("""
create role anon;
create role authenticated;
create schema erp;
create function erp.portal_rule(text) returns void language plpgsql as $$
begin raise exception '%', $1 using errcode='ERP22'; end $$;
create table public.sales_carts(
 uuid uuid primary key, status text, branch_id bigint, claimed_session_id bigint,
 claimed_sale_uuid uuid unique, claimed_by uuid, claimed_at timestamptz,
 sale_id bigint, updated_at timestamptz);
create table public.sales(id bigint generated always as identity, uuid uuid unique,
 branch_id bigint, pos_session_id bigint,doc_status text);
create table public.pos_sessions(id bigint primary key,status text);
insert into public.pos_sessions values(1,'OPEN'),(2,'OPEN');
""" + sync[sync.index("create function erp.portal_sale_sync"):sync.index("revoke all on function erp.portal_currency")] +
    "begin; " + migration[migration.index("create table erp.portal_sale_keys"):] + "commit;")

def uid(i):
    return "'00000000-0000-0000-0000-%012d'" % i

def setup(i):
    sql(f"insert into sales_carts(uuid,status,branch_id) values({uid(i)},'SENT',1);"
        f"update sales_carts set status='CLAIMED',claimed_sale_uuid={uid(i)},claimed_session_id=1 where uuid={uid(i)}")

shift = "select id from pos_sessions where id=1 for update"
def save(i):
    return (f"{shift}; select pg_advisory_xact_lock(hashtextextended('pos-sale:'||{uid(i)},0)); "
            f"insert into sales(uuid,branch_id,pos_session_id,doc_status) values({uid(i)},1,1,'DRAFT')")

def release(i, status):
    return (f"{shift}; update sales_carts set status='{status}',claimed_sale_uuid=null,"
            f"claimed_session_id=null where uuid={uid(i)} and status='CLAIMED'")

for i, status in enumerate(["SENT", "RETURNED"], 1):
    setup(i)
    # First session output must be only the synchronization token.
    def quiet(query):
        return "do $$ begin " + query.replace("select id from", "perform id from").replace("select pg_", "perform pg_") + "; end $$"
    race(quiet(save(i)), release(i, status), "SALE_STILL_LINKED")
    race(quiet(shift + f"; update sales set doc_status='POSTED' where uuid={uid(i)}"),
         release(i, status))
    assert sql(f"select status from sales_carts where uuid={uid(i)}") == "CONVERTED"
    setup(i+10)
    race(quiet(release(i+10, status)), save(i+10), "SALE_KEY_INVALID")

setup(30)
race(quiet(save(30)), "update pos_sessions set status='CLOSED' where id=1", "SALE_STILL_LINKED")
assert sql("select status from pos_sessions where id=1") == "OPEN"
assert sql("select count(*) from sales where doc_status='POSTED'") == "2"
print("PASS: save, post, release, return, shift close and late retries")
