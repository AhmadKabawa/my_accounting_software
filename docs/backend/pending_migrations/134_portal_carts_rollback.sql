drop trigger if exists trg_portal_sale_sync on public.sales;
drop trigger if exists trg_portal_session_sync on public.pos_sessions;
drop function public.portal_customer_search(bigint,text,int),public.portal_save_cart(bigint,uuid,jsonb,jsonb,timestamptz),
 public.portal_send_cart(uuid),public.portal_cancel_cart(uuid,text),public.portal_my_carts(bigint,jsonb),
 public.portal_cart_inbox(bigint,bigint,jsonb),public.portal_claim_cart(bigint,uuid,uuid,bigint),
 public.portal_release_cart(bigint,uuid),public.portal_return_cart(bigint,uuid,text);
drop function erp.portal_sale_sync(),erp.portal_session_sync(),erp.portal_unclaim(bigint,uuid,text),
 erp.portal_cashier(bigint),erp.portal_expire(bigint),erp.portal_cart_json(bigint),erp.portal_customer(bigint),
 erp.portal_user_name(uuid),erp.portal_compare(bigint,bigint,bigint,numeric,bigint),
 erp.portal_available(bigint,bigint,bigint),erp.portal_currency(bigint);
-- Destroys all portal orders.
drop table public.sales_cart_items,public.sales_carts,erp.portal_order_counters;
