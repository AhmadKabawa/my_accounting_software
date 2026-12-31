# Draft two-session acceptance harness

These two Python scripts were prepared during the closeout pause. They are preserved for review. No database execution or successful race is claimed for any of the three proposals. Syntax validation alone is not operational acceptance.

Run only after authorized installation of the relevant candidate in a disposable local PostgreSQL clone, never against the shared test project or production. The harness requires psycopg 3, a Unix-domain socket, a database named vaude_race_ followed by 12–32 lowercase alphanumeric characters, and explicit isolation confirmation. It requires a local database operator who can switch to authenticated, inspect waiters and read the private receipts. Use only synthetic fixtures and a scoped non-admin business actor.

Required environment variables (prefix each with VAUDE_RACE_):
- DATABASE, SOCKET, PORT, USER, ACTOR (UUID) and CONFIRM (commit-isolated: followed by the database name).
- transfer: FROM_BANK and TO_BANK (distinct base-currency isolated accounts).
- invoice: BRANCH, SUPPLIER, WAREHOUSE and VARIANT.
- owner: OWNER, OWNER_BANK and REASON_TEMPLATE.

Use `python3 finance_races.py transfer`, `invoice` or `owner` in this directory after configuring the corresponding variables. The harness commits synthetic records in the clone and preserves them. It observes separate backend PIDs and A-to-B lock waits before releasing A. Each scenario requires review of committed state and effects. The scripts use local simulated claims and require a separate signed HTTP acceptance exercise after deployment. Recheck candidate fingerprints and fixture prerequisites on every run. Do not execute automatically from CI or migrations.
