-- pr05: الحسومات — هدف الوسم وحقل الأولوية (بلا دمج مع قواعد التسعير)
alter table public.discount_targets drop constraint ck_discount_targets_type;
alter table public.discount_targets add constraint ck_discount_targets_type
  check (target_type::text = any (array['product','variant','category','product_type','brand','tag']::text[]));

alter table public.discounts add column priority integer not null default 100;
comment on column public.discounts.priority is 'أولوية الحسم عند تعدد الحسومات غير القابلة للتجميع: الأصغر أولاً. لا تقرؤها دالة خادمية حالياً؛ تُستعمل من واجهة نقطة البيع.';

-- منع حذف وسم مشار إليه كهدف حسم (على غرار بقية الأهداف)
create trigger trg_guard_discount_target_ref before delete on public.tags
  for each row execute function erp.trg_block_delete_discount_target_ref('tag');