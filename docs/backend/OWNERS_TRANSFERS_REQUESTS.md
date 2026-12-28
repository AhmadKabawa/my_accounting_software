# Owner / transfer backend requests (open)

Pre-Dart; no SQL executed or live Supabase writes. Sources in the seven [briefs](../briefs/owners-list-o1.md). Decisions request approval, not deployment.

| Request | Recommendation | Backend effect / acceptance required |
|---|---|---|
| O-B1 owner+party atomically | extend existing save_party_role with OWNER branch in a separate pending migration, not a Flutter two-step | invoker RLS, owner.transactions and parties.manage for create/update party, unique party_id, percentage Decimal scale/range, expected version conflict, preserve CUSTOMER/SUPPLIER/address behavior; rollback and tests. Existing party only until approved. |
| O-B2 owner aggregate | scoped exact counts and active ownership sum incl missing count | aggregate over complete eligible rows, no page-based total; nullable percentage completeness; no enforced 100% constraint. |
| O-B3 owner list RLS and search | verify many-to-one PostgREST order by party name and related name/phone filter; keep parties.view independent | RLS can hide party identity even with owners read; if needed dedicated invoker read projection with explicit grants; no access broadening by client. |
| O-B4 owner payment legitimacy | require finance.payments + owner.transactions + branch on server; check active owners.party_id at post and guard reason/direction | SQL53 core shows generic permission and reason/line checks; no active owner predicate observed. Verify public wrapper and current grants; positive/negative RLS tests. |
| O-B5 POS drawer cash | bank-only proposed until migration72 attribution covers OWNER_* or server identifies an authorized non-POS cash account safely | trigger currently links CUSTOMER_RECEIPT/SUPPLIER_PAYMENT/EMPLOYEE_PAYMENT only (not SALE_RECEIPT); test owner withdraw/contribute, count invalidation, reversal and shared drawer. Do not silently link cash to wrong cashier. |
| O-B6 owner payments recovery | atomic draft header+line or verified durable request key for retry | avoid ambiguous INSERT after timeout and partial rows; same request ID replays same result. Existing post uses known ID and read-first reconciliation; test no duplicate movement. |
| O-B7 movement history | paginated authorized payment history with reason/account/currency; aggregate by currency only if requested later | no owner balance projection; owner type mappings and reversal state, RLS for payment header/line and linked accounts. |
| T-B1 transfer unknown insert | stable request key/transaction contract; until supported, pending state and no blind retry | ensure deduplicated create and safe re-read; known ID post status reconciliation. |
| T-B2 transfer lifecycle | prove DRAFT->CANCELLED and reverse_money_transfer definition, grants, branch checks, allowable status/reversal link and reason | S33 claims accounting.post; actual reverse SQL not found via GitHub code search. Hide both uncertain operations, never direct posted update. |
| T-B3 balances and RLS | verify authorized balance scope incl finance.manage-only | invoker v_financial_account_balances depends on financial_transactions RLS, which lacks finance.manage alone according to DATA_MODEL; avoid false zero and unauthorized balances. |
| T-B4 reason/FX | no reason field until reason type/FK contract approved; server FX difference only | migration53 derives exchange_rate, 58 returns fx_difference_base; verify base currency and historical response, not stored on money_transfers. |
| Roles — lender | defer until approved | role table referencing parties, loan contract, principal/interest/liability postings, permissions and RLS. |
| Roles — sales broker | defer until approved | role + commission agreement/accrual and settlement, sales attribution and RLS. |
| Roles — carrier | defer until approved | carrier/service or provider role, shipment linkage, payable/service accounting and RLS. |
| Roles — landlord | defer until approved | lessor role, lease obligation/expense and settlement contract, RLS. |
| Roles — government entity | defer until approved | role and tax/fee obligations, references, settlement/authority and RLS. |

Backend rows are proposals, none deployed. The Flutter implementation consumes the proposed read-only aggregate and falls back to unavailable until the server supplies it. No assumptions of backend deployment or REST/JWT acceptance.

## Proposed repairs for backend review
- [91 OWNER expansion of B75](pending_migrations/91_owner_party_role.sql), [rollback](pending_migrations/91_owner_party_role_rollback.sql), [92 active-owner posting guard](pending_migrations/92_owner_payment_guard.sql), [rollback](pending_migrations/92_owner_payment_guard_rollback.sql), [acceptance handoff and limitations](pending_migrations/91_92_owner_contract.md). These are concrete proposals, not installed. [93 active-owner percentage aggregate](pending_migrations/93_owner_active_share.sql) and [rollback](pending_migrations/93_owner_active_share_rollback.sql) use invoker RLS; backend acceptance must prove eligible roles see the complete organization-wide owners relation (no partial sum). Cash attribution, reversal/cancel and durable request IDs remain backend-owned open work; no permission requested to run live SQL.
