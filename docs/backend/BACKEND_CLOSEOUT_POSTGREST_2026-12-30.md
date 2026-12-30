# Backend closeout PostgREST evidence — 2026-12-30

Actual requests from a hosted client to the approved test project `mgtkjmkaydqrugvhplci`. The client used the project's publishable API key and did not send an authenticated user token. The target was the deployed schema. Invalid synthetic IDs were used for all requests, and no request succeeded. No API keys or tokens are recorded here.

| Route | UTC | HTTP | PostgreSQL |
| --- | --- | --- | --- |
| `POST rpc/save_party_role` | 12:27:31 | 401 | 42501 |
| `POST rpc/post_payment` | 12:27:31 | 401 | 42501 |
| `POST rpc/post_stock_adjustment` | 12:27:31 | 401 | 42501 |
| `POST rpc/reverse_money_transfer` | 12:27:31 | 401 | 42501 |
| `POST rpc/purchase_return_quote` | 12:27:36 | 401 | 42501 |
| `POST rpc/get_or_create_purchase_return_refund_draft` | 12:27:36 | 401 | 42501 |
| `POST rpc/product_missing_required` | 12:27:36 | 401 | 42501 |
| `POST rpc/attach_product_image` | 12:27:36 | 401 | 42501 |
| `POST rpc/attach_color_image` | 12:27:39 | 401 | 42501 |
| `GET v_financial_account_balances` | 12:27:39 | 401 | 42501 |

These results prove rejection by the anonymous database role. Signed Auth and PostgREST results for allowed, denied and branch-limited actors, replay and the unregistered 118–122 candidates remain pending. See the [earlier signed cases](JWT_MATRIX_2026-12-29.md) and [execution plan](BACKEND_CLOSEOUT_EXECUTION_PLAN.md).
