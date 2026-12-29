BEGIN;
DROP FUNCTION IF EXISTS public.get_d1_report(text,date,date,bigint,bigint,text,text,integer,integer,text,boolean);
DROP FUNCTION IF EXISTS erp.d1_cashier_for_sale(bigint);
COMMIT;
