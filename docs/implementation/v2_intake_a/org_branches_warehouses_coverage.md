# S04 A2 — field coverage (review)

| Object/field | Type / DB constraints | Create | Edit | Display / filters | Integration |
|---|---|---|---|---|---|
| branches.id | i8 identity | server | fixed | route | branch scope |
| branches.code | varchar(50), unique, required | yes | locked I-16 | yes/search/sort | document numbers |
| branches.name | varchar(150), required | yes | yes | yes/search/sort | branch selection |
| branches.address | text nullable | yes | yes | yes | reference |
| branches.phone | varchar(50) nullable | yes | yes | yes | reference |
| branches.is_active | bool default true | server default | activate/deactivate | badge/filter | intake scope |
| warehouses.id | i8 identity | server | fixed | row identity | transfers |
| warehouses.branch_id | nullable FK | selected branch or central | fixed context | nested server query | RLS |
| warehouses.code | varchar(50), unique, required | yes | yes | yes/search/sort | warehouse lookup |
| warehouses.name | varchar(150), required | yes | yes | yes/search/sort | warehouse lookup |
| warehouses.warehouse_type | varchar(30), CHECK, GENERAL default | constrained | constrained | translated badge | receive_transfer |
| warehouses.is_sellable | bool true default | yes, force false for RETURNS/DAMAGED | yes except prohibited | yes | sales later |
| warehouses.is_online_fulfillment | bool false default | yes | yes | yes | online fulfillment later |
| warehouses.address | text nullable | yes | yes | yes | reference |
| warehouses.is_active | bool true default | server default | activate/deactivate | badge/filter | intake lookups |
| std/created_at | server metadata | no | no | not required | audit server |
 
No deletion. Lists are paginated/filtered/sorted server-side (25/10/50/100); last DAMAGED count queries the server independently. Permission read from get_my_access and RLS; write org.manage only; central permission checked before a central query or mutation. Current schema from DATA_MODEL, not a current REST/JWT verification.
