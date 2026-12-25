# ترحيلات FX المطبّقة في 2026-12-25

هذه الملفات محفوظة حسب ترتيب `supabase_migrations.schema_migrations` على مشروع Supabase `mgtkjmkaydqrugvhplci`. طابقت المراجعة الاسم والإصدار ومحتوى SQL بعد توحيد المسافات لكل ترحيل. الملفات مرجع للتطبيق المسجّل على هذا المشروع.

| FX | الإصدار المسجّل (UTC) | ملف الترحيل |
|---|---|---|
| 53 | `20261225010741` | [53_fx_phase_0_integrity.sql](migrations/53_fx_phase_0_integrity.sql) |
| 54 | `20261225011114` | [54_fx_rate_immutability.sql](migrations/54_fx_rate_immutability.sql) |
| 55 | `20261225011949` | [55_fx_timestamp_quote.sql](migrations/55_fx_timestamp_quote.sql) |
| 56 | `20261225012537` | [56_fx_quote_branch_scope.sql](migrations/56_fx_quote_branch_scope.sql) |
| 57 | `20261225012957` | [57_fx_base_currency_override.sql](migrations/57_fx_base_currency_override.sql) |
| 58 | `20261225022343` | [58_fx_phase_0_policy_settings_transfer_integrity.sql](migrations/58_fx_phase_0_policy_settings_transfer_integrity.sql) |
| 59 | `20261225023209` | [59_fx_phase_0_policy_rls_user_rows.sql](migrations/59_fx_phase_0_policy_rls_user_rows.sql) |
| 60 | `20261225052536` | [60_fx_quote_sides.sql](migrations/60_fx_quote_sides.sql) |
| 61 | `20261225053109` | [61_fx_canonical_rate_views.sql](migrations/61_fx_canonical_rate_views.sql) |
| 62 | `20261225053318` | [62_fx_legacy_rpc_book_compat.sql](migrations/62_fx_legacy_rpc_book_compat.sql) |
| 63 | `20261225114453` | [63_fx_cost_snapshots.sql](migrations/63_fx_cost_snapshots.sql) |
| 64 | `20261225121626` | [64_fx_display_preferences.sql](migrations/64_fx_display_preferences.sql) |
| 65 | `20261225122540` | [65_fx_print_data.sql](migrations/65_fx_print_data.sql) |
| 66 | `20261225143219` | [66_fx_operational_conversion.sql](migrations/66_fx_operational_conversion.sql) |
| 67 | `20261225143235` | [67_fx_display_amounts_batch.sql](migrations/67_fx_display_amounts_batch.sql) |
| 68 | `20261225144255` | [68_fx_deferred_expenses.sql](migrations/68_fx_deferred_expenses.sql) |
| 69 | `20261225145010` | [69_fx_period_revaluation.sql](migrations/69_fx_period_revaluation.sql) |
| 70 | `20261225145723` | [70_fx_payroll.sql](migrations/70_fx_payroll.sql) |

ملفات الرجوع الأصلية متوفرة في [rollbacks](rollbacks/). استعلامات تشخيص المرحلة الأولى للقراءة فقط باقية في [pending_migrations](../../pending_migrations/).

## اختبارات SQL

شُغّل كل ملف مستقلاً على المشروع أعلاه داخل معاملة تنتهي بـ`ROLLBACK`. سجّل الخادم علامة نجاح بعد الرجوع لكل ملف.

| الملف | النتيجة |
|---|---|
| [53_fx_phase_0_integrity_tests.sql](tests/53_fx_phase_0_integrity_tests.sql) | اجتاز |
| [58_fx_phase_0_policy_settings_transfer_integrity_tests.sql](tests/58_fx_phase_0_policy_settings_transfer_integrity_tests.sql) | اجتاز |
| [59_fx_phase_0_policy_rls_user_rows_tests.sql](tests/59_fx_phase_0_policy_rls_user_rows_tests.sql) | اجتاز |
| [60_fx_quote_sides_tests.sql](tests/60_fx_quote_sides_tests.sql) | اجتاز |
| [61_fx_canonical_rate_views_tests.sql](tests/61_fx_canonical_rate_views_tests.sql) | اجتاز |
| [62_fx_legacy_rpc_book_compat_tests.sql](tests/62_fx_legacy_rpc_book_compat_tests.sql) | اجتاز |
| [63_fx_cost_snapshots_tests.sql](tests/63_fx_cost_snapshots_tests.sql) | اجتاز |
| [64_fx_display_preferences_tests.sql](tests/64_fx_display_preferences_tests.sql) | اجتاز |
| [65_fx_print_data_tests.sql](tests/65_fx_print_data_tests.sql) | اجتاز |
| [66_fx_operational_conversion_tests.sql](tests/66_fx_operational_conversion_tests.sql) | اجتاز |
| [67_fx_display_amounts_batch_tests.sql](tests/67_fx_display_amounts_batch_tests.sql) | اجتاز |
| [68_fx_deferred_expenses_tests.sql](tests/68_fx_deferred_expenses_tests.sql) | اجتاز |
| [69_fx_period_revaluation_tests.sql](tests/69_fx_period_revaluation_tests.sql) | اجتاز |
| [70_fx_payroll_tests.sql](tests/70_fx_payroll_tests.sql) | اجتاز |
| [fx_post_documents_tests.sql](tests/fx_post_documents_tests.sql) | اجتاز |

يغطي FX-53 الآن مساري السعر التاريخي والسعر التشغيلي الموحّد، ويتحقق من دقة العمود الفعلي لبند البيع. يميّز FX-60 السجل السابق للترحيل عن الأسعار الجديدة متعددة الجهات. يستخدم FX-64 مستخدماً اختبارياً معزولاً ويتحقق من رفض تعديل السياسة قبل منح الصلاحية ومن نجاحه بعدها. تُشغّل اختبارات FX-65 وFX-66 مباشرة بعد تثبيت ترحيلاتها ضمن حدود المعاملة المضمّنة.
