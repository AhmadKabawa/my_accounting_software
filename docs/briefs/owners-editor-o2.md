# O2 — Screen Design Brief: محرر المالك / Owner editor

Status: proposed, pre-Dart. Add/edit entity editor is a compositional capability of O1/O3, not separate screen type. [Editor contract](../ui/editors.md), [CRUD template](../ui/templates/crud_list.md), [picker](../ui/entity_picker.md), [B75 SQL](../backend/applied_migrations/2026-12-19/migrations/b75_01_save_party_role.sql), [owners schema](../backend/DATA_MODEL.md#owners).
Single shared owner editor launcher from O1/O3; owner ID on edit; no duplicate/lifecycle fork.

## Contract
Create existing party only: server search parties(id,name,phone,party_type) with parties.view; selected ID rehydration, retry, clear/search x; existing owner check when selection changes plus unique constraint party_id on owner INSERT; map unique violation (23505) to translated existing owner message. No row duplication, no mutation to parties.
Nullable ownership_percentage Decimal 0..100 up to 4 places, nullable not zero, validated before save. is_active bool defaults true on creation (schema default); edit preserves existing value. party_id read-only on edit; PATCH only percentage/is_active. Unknown party labels remain unknown; require an eligible selected existing party for create.
Write owner.transactions; independent parties.view required to select party. RLS and constraint authoritative. A new party + owner is not atomic; save_party_role B75 supports CUSTOMER/SUPPLIER, not OWNER. No quick add; pending migration proposal requires approved contract.
Concurrency: no owner version RPC proven; avoid silent overwrite if updated_at conditional PATCH can be proven; if conflict/refetch fails, preserve draft. On timeout, re-read by unique party_id and compare normalized payload before any retry; if uncertain block retry.

## Layout
Desktop: [localized mode title] → [Party selector (full row)] → [Ownership % (optional) | Active switch] → [Cancel | Save].
Phone: same sections stacked; labels above controls, inline explanation percent optional and company total warning not validation. No preview chart/stat cards.
Use shared showAppFormDialog + EntityEditor/EntityEditorConfig, FormSection/FormFieldRow/AppFieldShell, CoreEntityPickerField.fromSource and Core decimal field/switch; edit uses current loaded state, no blank editable fallback. Core manages dirty, save/busy, close, errors. No duplicate/clear of identity in edit; reset only to initial if enabled, no extra steps or custom footer. Use shared state effects / AppKey.
Tests: input boundaries/scale/null, duplicate from precheck and server, normalized dirty change/restore, retry and pending reconciliation, equivalent access update versus real permission loss; 360/600/900/1200 RTL/LTR light/dark states (loading/no options/no results/denied/error/readOnly/busy/dirty). Not yet run.
