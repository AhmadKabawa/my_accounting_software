-- CAT-02: persist the product description edited in the product details page.
-- Created for review only. This migration has NOT been applied to any Supabase project.

alter table public.products
  add column if not exists description text;

comment on column public.products.description is
  'Optional product description; the CAT-02 editor enforces a 2000-character limit.';
