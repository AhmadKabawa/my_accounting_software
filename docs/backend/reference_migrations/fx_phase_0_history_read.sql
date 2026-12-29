select version, m.name, x[1] as definition
from supabase_migrations.schema_migrations m
cross join lateral regexp_matches(array_to_string(statements,E'\n'),
 '(create\s+(?:or\s+replace\s+)?function\s+(?:erp\.get_setting|public\.post_money_transfer)\s*\(.*?\$[a-z_]*\$\s*;|create\s+policy\s+"?p_(?:read|insert|delete|update)"?\s+on\s+(?:public\.)?settings\M[^;]*;)', 'gi') x
where version<'20261225022343' order by version;
