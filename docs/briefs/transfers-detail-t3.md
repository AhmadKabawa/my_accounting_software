# T3 — Screen Design Brief: تفاصيل التحويل / Transfer detail

Status: proposed, pre-Dart. /finance/transfers/:id; entity detail, stable route/pageKey tied to id. [Recipe](../ui/recipes/detail.md), [card](../ui/templates/entity_detail.md), [SQL 58](../backend/applied_migrations/2026-12-25/migrations/58_fx_phase_0_policy_settings_transfer_integrity.sql), [schema](../backend/DATA_MODEL.md#money_transfers). S33.
Read finance.view OR finance.manage OR accounting.view, with OR-of-account RLS. One related account can be masked; show unavailable explicitly. Party link only when visible by parties.view. Preserve native amounts and currency independently; if associated currency is hidden, do not pretend amount is denominated in other currency.

## Data & actions
money_transfers.id, status, transfer_date, from/to_account_id + nullable name/currency, from/to_amount, exchange_rate nullable, related_party_id, notes, reversal_of_id; query reverse discovery by reversal_of_id exact with RLS and unique index. Link original/reversal only when read proven and not leaked via hidden relation. No persisted fx_difference_base in table; RPC response only after posting, don't reconstruct historical gain/loss.
DRAFT: shared T2 edit; confirm post via same use case; finance.manage plus both account operation scopes, re-read status; unknown scope denies write. Cancel: S33 says allowed, schema protects non-DRAFT/direct post but effective DRAFT->CANCELLED transition/RLS unproven; omit action pending exact SQL/API proof.
POSTED: no edit/delete; reverse_money_transfer(p_transfer_id,p_reason) documented and S33 claims accounting.post, but SQL definition/ACL not found; omit button until effective permission/branch/state/cause contract proven. No direct REVERSED update. Reversed/or reversal record read-only with link/identity when allowed. Cancelled read-only. No action on unknown status or inaccessible counterpart.
No mutation on load; reconcile pending post by known ID; retain entered reason on error once permitted. Translated state and ERP errors.

## Layout & capabilities
Desktop [breadcrumb] [#id | status] [sent + currency | received + currency | permitted actions] → [Source | Destination] [Rate | Date] [Related party | Notes] → [Original/reversal link(s)].
Phone same order, two amount groups stack/wrap; labels immediately above values, main prior to relation history. DetailPageTemplate/AppDetailHeader/AppPageSection/AppDetailFields; AppMoneyDisplayBatch/AppBatchedMoneyText.resolved, O/T editor reuse, one scrolling page. No extra summary cards, side attachments, tabs, print/export, generic editor or fake FX equivalent. Breadcrumb parent T1.
States: loading/not found/denied/error retry, unavailable linked rows, readOnly and busy guard, stale scope resets authorized view; preserve header while independent linkage loads only when still authorized.
Tests: direct-link ID, permissions all statuses, hidden account and party, both currencies correct, original/reversal link guard, timeout re-read, cancel/reverse absent without proven contract; matrix 360/600/900/1200 RTL/LTR themes loading/empty/no related/denied/error/readOnly/busy/dirty editor. Not run.
