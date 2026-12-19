-- الكتابة على جداول قواعد التسعير عبر الـRPC فقط
revoke insert, update, delete, truncate on public.price_rules, public.price_rule_lines, public.price_rule_targets from authenticated, anon, public;