# Pricing rules backend API — PR01–PR10

Project: `test vaude store with claude` (`mgtkjmkaydqrugvhplci`), schemas `public` and `erp`.

## Current model and winner selection

- `price_rules` is the rule header; `price_rule_lines` contains one calculation per price list; `price_rule_targets` contains zero or more polymorphic targets.
- Target kinds are `product`, `category`, `tag`, `brand`, and `product_type`. Targets within one rule are OR: matching any target qualifies the rule. If several targets match, the smallest specificity number wins: product=1, category=2, tag=3, brand=4, product_type=5. No targets means global (specificity=6).
- Ordinary rules rank by specificity, then smaller `priority`, then smaller rule id. Forced rules rank before ordinary rules, by smaller `priority`, then smaller rule id.
- `erp.price_rule_candidates` is the shared candidate/ranking implementation. `erp.pick_price_rule` returns its winner. `public.get_product_applicable_rules`, `erp.resolve_price_core` (through `public.resolve_price`), and `public.get_product_rule_pricing` consume the same winner path.
- Only active rules, active lines, and rules within `valid_from` / `valid_to` are candidates. `valid_from` is inclusive; `valid_to` is exclusive.
- The fixed rule (`is_system=true`, currently id 9) cannot be deleted, disabled, or assigned targets.

## RPC contracts

All RPCs below are in `public` unless the name starts with `erp.`. Permission failures use `ERP16`; invalid state, invalid inputs, and missing records generally use `ERP22`.

### `save_pricing_rule(p_rule jsonb) returns jsonb`

Requires `pricing.manage`. Inserts or updates a rule and returns `{rule, lines, targets}`.

Accepted header keys:
- `id` (optional on create; required to update)
- `code` (optional; generated when omitted)
- `name` (required)
- `status` (`draft`, `active`, `disabled`)
- `priority` (integer)
- `is_forced` (boolean)
- `valid_from`, `valid_to` (timestamp or null; end must be after start)
- `notes`

`lines[]` keys:
- `price_list_id` (must reference an active price list)
- `calculation_method` (`markup` or `margin`)
- `percentage`
- `cost_basis` (`last_purchase` or `average`)
- `rounding_increment` (optional positive numeric)
- `is_active` (boolean; defaults true)

`targets[]` keys:
- `target_type` (`product`, `category`, `tag`, `brand`, `product_type`)
- `target_id`

Replacement semantics are important:
- Omitting `lines` or `targets` preserves that group.
- Passing an empty array clears that group.
- Duplicate targets in one payload are de-duplicated.
- An unknown or inactive target, an inactive price list, duplicate price-list line, invalid calculation, invalid status/date, or duplicate rule code is rejected with `ERP22`.
- Activating a non-system rule requires at least one active, complete line and at least one target. The system rule is exempt from those activation checks.

Example payload:

```json
{
  "id": 3,
  "code": "TEST-CAP-MU20",
  "name": "هامش 20% على التكلفة - قبعات الاختبار",
  "status": "active",
  "priority": 1,
  "is_forced": false,
  "valid_from": null,
  "valid_to": null,
  "notes": null,
  "lines": [
    {
      "price_list_id": 2,
      "calculation_method": "markup",
      "percentage": 20,
      "cost_basis": "last_purchase",
      "rounding_increment": null,
      "is_active": true
    },
    {
      "price_list_id": 4,
      "calculation_method": "markup",
      "percentage": 20,
      "cost_basis": "last_purchase",
      "rounding_increment": null,
      "is_active": true
    }
  ],
  "targets": [
    { "target_type": "product", "target_id": 11 }
  ]
}
```

### `set_pricing_rule_status(p_rule_id bigint, p_status text) returns jsonb`

Requires `pricing.manage`. Accepts `draft`, `active`, or `disabled`; returns the detail JSON. `ERP22` for unknown rule/invalid state, fixed system rule disable attempt, or activation without active complete lines and a target. Updates `status` and its compatibility mirror `is_active` together.

### `delete_pricing_rule(p_rule_id bigint) returns jsonb`

Requires `pricing.manage`. Returns `{"deleted":true,"rule_id":...}`. `ERP22` if the rule is missing or is the fixed system rule.

### `get_pricing_rule_detail(p_rule_id bigint) returns jsonb`

Requires `pricing.manage` or `costs.view`. Returns:
- `rule`: id, code, name, status, priority, is_forced, is_system, valid_from, valid_to, notes, updated_at
- `lines[]`: id, price_list_id, price_list_code, calculation_method, percentage, cost_basis, rounding_increment, is_active
- `targets[]`: id, target_type, target_id, target_name, is_active

`ERP22` when the rule does not exist; `ERP16` on permission failure.

### `list_pricing_rules(p_status text, p_price_list_id bigint, p_search text, p_limit integer, p_offset integer)`

Defaults: `NULL, NULL, NULL, 100, 0`. Requires `pricing.manage` or `costs.view`. Returns rows with:
`rule_id, code, name, status, priority, is_forced, is_system, valid_from, valid_to, notes, lines_count, active_lines_count, price_list_ids, targets_count, targets_summary, updated_at, total_count`.
`targets_summary` is a JSON object mapping target kind to count; `price_list_ids` is an ordered bigint array; `total_count` is the filtered count before pagination. Invalid status is `ERP22`; permission failure is `ERP16`.

### `add_rule_target(p_rule_id bigint, p_target_type text, p_target_id bigint) returns jsonb`

Requires `pricing.manage`. Adds an active existing target; duplicate calls are idempotent and return `already_existed=true`. Returns target id, rule id, target type/id, and `already_existed`. `ERP22` for missing rule, fixed system rule, invalid/inactive target or type.

### `remove_rule_target(p_rule_id bigint, p_target_type text, p_target_id bigint) returns jsonb`

Requires `pricing.manage`. Returns `removed=true` with the rule and target identity. `ERP22` for missing rule/target, fixed system rule, or removing the last target from an active rule.

### `get_product_applicable_rules(p_product_id bigint, p_price_list_id bigint)`

Requires `pricing.manage` or `costs.view`. Returns ordered candidates:
`rule_id, rule_name, rule_method, rule_percentage, priority, rank, is_winning, scope_type, rule_cost_basis`.
`scope_type` is the strongest matching target kind (or `global`). `ERP16` on permission failure; `ERP22` for missing product or inactive/missing price list.

### `get_product_rule_pricing(p_product_id bigint, p_price_list_id bigint)`

Requires `catalog.manage`, `pricing.manage`, or `costs.view`. Returns one row per product variant:
`variant_id, rule_id, rule_name, rule_method, rule_percentage, rule_cost_basis, base_cost, rule_price, rule_status`.
Possible statuses include `NO_RULE`, `NO_COST`, `NO_RATE`, and `OK`. Cost details are hidden unless the caller has `pricing.manage` or `costs.view`. The selected rule comes from `erp.pick_price_rule`.

### `resolve_price(p_variant bigint, p_price_list bigint, p_display_currency bigint, p_at timestamptz)`

Returns `amount, currency_id, source`. It resolves a manual variant price first, then calls `erp.resolve_price_core`; rule sources are `RULE:<rule_id>:<method>` for authorized pricing/cost readers (otherwise redacted to `RULE`). The rule winner is selected by `erp.pick_price_rule`, not by the retired columns on `price_rules`.

### Internal resolver contracts

- `erp.price_rule_candidates(p_product_id bigint,p_price_list_id bigint,p_at timestamptz)`: ordered candidate rows including `scope_type`, `specificity`, `win_rank`, `is_winning`, and `reason`.
- `erp.pick_price_rule(p_product_id bigint,p_price_list_id bigint,p_at timestamptz)`: same winner row contract, restricted to `is_winning`.
- `erp.resolve_price_core(p_variant bigint,p_price_list bigint,p_display_currency bigint,p_at timestamptz)`: authoritative price computation used by `public.resolve_price`.

## Live detail JSON examples (captured 2026-12-13)

### Rule 3

```json
{
  "rule": {
    "id": 3,
    "code": "TEST-CAP-MU20",
    "name": "هامش 20% على التكلفة - قبعات الاختبار",
    "notes": null,
    "status": "active",
    "priority": 1,
    "valid_to": null,
    "is_forced": false,
    "is_system": false,
    "updated_at": "2026-12-13T21:53:04.258549+00:00",
    "valid_from": null
  },
  "lines": [
    {"id":5,"is_active":true,"cost_basis":"last_purchase","percentage":20,"price_list_id":2,"price_list_code":"RETAIL","calculation_method":"markup","rounding_increment":null},
    {"id":7,"is_active":true,"cost_basis":"last_purchase","percentage":20,"price_list_id":4,"price_list_code":"WHOLESALE","calculation_method":"markup","rounding_increment":null}
  ],
  "targets": [
    {"id":4,"is_active":true,"target_id":11,"target_name":"قبعة اختبار للتسعير","target_type":"product"}
  ]
}
```

### Rule 4

```json
{
  "rule": {
    "id": 4,
    "code": "ج",
    "name": "ادوات",
    "notes": "دُمجت فيها القاعدة 12 في pr07b",
    "status": "active",
    "priority": 0,
    "valid_to": null,
    "is_forced": false,
    "is_system": false,
    "updated_at": "2026-12-13T22:19:13.604858+00:00",
    "valid_from": null
  },
  "lines": [
    {"id":8,"is_active":true,"cost_basis":"last_purchase","percentage":50,"price_list_id":2,"price_list_code":"RETAIL","calculation_method":"markup","rounding_increment":null}
  ],
  "targets": [
    {"id":5,"is_active":true,"target_id":12,"target_name":"بوركيني","target_type":"product_type"}
  ]
}
```

### Rule 9 (fixed global rule)

```json
{
  "rule": {
    "id": 9,
    "code": "SYSTEM-GLOBAL",
    "name": "القاعدة العامة",
    "notes": "قاعدة ثابتة لا تُحذف ولا تُعطَّل. أسطرها (النسبة لكل قائمة أسعار) يحددها المالك؛ قبل ذلك تُرجَع حالة NO_RULE للمنتجات غير المغطاة.",
    "status": "active",
    "priority": 0,
    "valid_to": null,
    "is_forced": false,
    "is_system": true,
    "updated_at": "2026-12-13T21:53:04.258549+00:00",
    "valid_from": null
  },
  "lines": [],
  "targets": []
}
```

### Sample list row (rule 9)

```json
{
  "code": "SYSTEM-GLOBAL",
  "name": "القاعدة العامة",
  "notes": "قاعدة ثابتة لا تُحذف ولا تُعطَّل. أسطرها (النسبة لكل قائمة أسعار) يحددها المالك؛ قبل ذلك تُرجَع حالة NO_RULE للمنتجات غير المغطاة.",
  "status": "active",
  "rule_id": 9,
  "priority": 0,
  "valid_to": null,
  "is_forced": false,
  "is_system": true,
  "updated_at": "2026-12-13T21:53:04.258549+00:00",
  "valid_from": null,
  "lines_count": 0,
  "total_count": 3,
  "targets_count": 0,
  "price_list_ids": [],
  "targets_summary": {},
  "active_lines_count": 0
}
```

## Multi-target test examples

A single rule may carry all five target kinds. The following fixture shape is OR-matched; a product that matches the category target qualifies even when it does not match the other four targets:

```json
{
  "targets": [
    {"target_type":"product","target_id":101},
    {"target_type":"category","target_id":201},
    {"target_type":"tag","target_id":301},
    {"target_type":"brand","target_id":401},
    {"target_type":"product_type","target_id":501}
  ]
}
```

When a product matches more than one target in that rule, the smallest specificity number determines `scope_type`. Regression tests also cover category over tag, tag over brand, ordinary specificity over priority, forced precedence, `valid_from`/`valid_to`, and agreement between `get_product_applicable_rules` and the `RULE:<id>:<method>` source from `resolve_price` across ten products and both active lists. The rollback-only SQL suite is `pr10a_multi_target_tests.sql`.

**Model constraint to keep explicit:** a non-system rule cannot be activated without at least one target, while a targetless rule is global. Therefore a *forced global* rule is not creatable through the supported `save_pricing_rule` / status RPCs. The forced-global precedence branch is tested with a synthetic row inside a rolled-back transaction only; no production rule was added. This preserves the required targetless-activation rejection.

## Legacy columns guard

The following nine columns remain in `public.price_rules` for compatibility with historical data, but are retired from the pricing engine:
`price_list_id`, `calculation_method`, `percentage`, `cost_basis`, `product_id`, `category_id`, `brand_id`, `product_type_id`, `target_currency_id`.

The `BEFORE INSERT OR UPDATE` trigger `trg_price_rules_legacy_columns_guard` raises `ERP22` with:
“واجهة قواعد التسعير القديمة لم تعد مدعومة، استعمل save_pricing_rule”.
It rejects inserts with any of those columns non-NULL; on update it rejects changes to any retired column and rejects a mismatch between `is_active` and `status='active'`. Historical non-NULL values are deliberately retained: an update through `save_pricing_rule` is allowed when those old values remain unchanged. `save_pricing_rule` and `set_pricing_rule_status` maintain `is_active` and `status` together.

The retired `cost_basis` column had a default of `last_purchase`, which made the insert guard reject the supported RPC even when the RPC omitted the legacy column. PR10 removes only that default (existing values are untouched); the column itself remains. Catalogued function writers of `price_rules` are `save_pricing_rule`, `set_pricing_rule_status`, and `delete_pricing_rule`; no additional function/view writer was found.

## PR10 execution notes

- `pr10a_fix_forced_rule_order` corrects forced ordering without changing function signatures: forced rules rank by priority then id; ordinary rules rank by specificity, priority, id.
- `pr10b_legacy_columns_guard` installs the legacy write guard.
- `pr10b_fix_legacy_cost_basis_default` removes the retired column default that otherwise blocked the supported insert path.
- No columns, price lists, prices, exchange rates, or existing rule records were deleted or rewritten by these changes.

## Applied migration export and PRICE-3 review

The exact SQL statement text for each applied migration was exported from `supabase_migrations.schema_migrations.statements` (the database's stored migration statements), not reconstructed from current schema. Files are under `docs/backend/pricing_migrations/`, one file per registered PR migration:
`pr01_rules_schema`, `pr02_rules_data_migration`, `pr03_pick_rule_engine`, `pr04_rule_rpcs`, `pr05_discounts_tag_priority`, `pr06_variant_price_source`, `pr06b_fix_resolve_price_core_unassigned_record`, `pr07b_price_lists_merge`, `pr08_price_alerts`, `pr09_drop_pricing_baseline`, `pr09_fk_indexes`, `pr10b_legacy_columns_guard`, `pr10a_fix_forced_rule_order`, and `pr10b_fix_legacy_cost_basis_default`. The rollback-only test script is kept separately at `docs/backend/pending_migrations/pr10a_multi_target_tests.sql`; it is not registered as a schema migration.

### Review of pending files 13 and 14 (read only; neither was applied)

- **13_market_cost.sql is not wholly obsolete.** The append-only `variant_market_costs` history, `last_purchase_cost_at` event timestamp, and market-cost-over-last-purchase resolver concept remain useful independently of accounting valuation. The timestamp backfill from `updated_at` is explicitly approximate and should remain labelled as such. Its `erp.resolve_pricing_cost` concept can be adapted, but it must be integrated *inside* the current shared resolver path.
- **14_pricing_rules_market_cost.sql is obsolete as written and must not be applied.** It creates `erp.resolve_product_pricing_rule` and rewrites `public.get_product_applicable_rules` using the retired `price_rules` header columns (`is_active`, `price_list_id`, `calculation_method`, `percentage`, `product_id`, `category_id`, `brand_id`, `product_type_id`). Its target predicates combine populated scopes with AND, unlike the live `price_rule_targets` OR model. It does not implement the current forced/system, valid-period, or specificity ordering. It therefore creates a second winner selector that disagrees with `erp.price_rule_candidates`.
- The live `public.resolve_price` is now a wrapper around `erp.resolve_price_core`, which selects a rule through `erp.pick_price_rule`; the live `public.get_product_rule_pricing` also calls `erp.pick_price_rule`. Migration 14's guarded text replacement expects the former legacy SQL blocks to exist in those functions, so it will abort on the current source rather than safely patch it. Removing that guard or forcing the replacement would reintroduce split-brain rule selection.
- **Safe extraction path:** preserve the data model and append-only semantics from 13 if market cost is resumed; adapt `erp.resolve_pricing_cost` to current columns/timestamps; then change only the cost-basis lookup inside `erp.resolve_price_core` and `public.get_product_rule_pricing`, leaving winner selection delegated to `erp.pick_price_rule`. Do not apply 14 in its present form.

Neither pending file 13 nor 14 was applied by PR10. No price lists, prices, exchange rates, or accounting valuation records were modified.
