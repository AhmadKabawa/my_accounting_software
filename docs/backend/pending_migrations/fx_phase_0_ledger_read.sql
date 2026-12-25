SELECT version, name, statements
FROM supabase_migrations.schema_migrations
WHERE name IN ('fx_phase_0_policy_settings_transfer_integrity',
               'fx_phase_0_policy_rls_user_rows')
ORDER BY version;
