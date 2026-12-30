# Backend Security Advisor and Edge caller follow-up

Supabase Security Advisor was rerun on `mgtkjmkaydqrugvhplci` on 2026-12-30. It reported 181 authenticated definer function findings, four definer-view findings, 19 internal RLS-without-policy notices, and one leaked password protection warning.

- The 19 tables are in the `erp` schema. The [catalog probe](tests/b37_internal_no_policy_acl.sql) checked all 19 for both client roles and found zero with table or column privileges. The lack of a policy is consistent with denying client access to internal tables. This is catalog evidence only.
- The four cost views were `v_sale_items_costs`, `v_stock_movements_costs`, `v_purchase_items_costs`, and `v_transfer_costs`. Prior SQL tested behavior under claims; signed role tests are still open.
- Inspection of deployed Edge sources confirmed the previously unresolved password reset caller and identified the JSON-branches provisioning overload and permission preflight. The [signature inventory](SECURITY_DEFINER_INVENTORY.md) records the evidence. No Auth administrative operation was invoked and no access changed.
- Leaked Password Protection still warns. The available Supabase connector can read the Advisor and does not expose an Auth settings change. Enable it on the approved test project through authorized Auth administration if the project's plan supports it, then rerun the Advisor. No plan limitation was verified. [Supabase password security](https://supabase.com/docs/guides/auth/password-security#password-strength-and-leaked-password-protection)
