do $baseline$ begin
 assert to_regtype('erp.color_hsl_metrics') is null;
 assert to_regclass('public.colors_with_hue') is null;
 assert exists(select 1 from pg_constraint where conrelid='public.colors'::regclass and conname='colors_code_key' and contype='u');
end $baseline$;

lock table public.colors in share row exclusive mode;
create function erp.normalize_color_hex(p_hex text) returns text
language plpgsql immutable strict security invoker set search_path='' as $hex$
declare h text:=upper(regexp_replace(btrim(p_hex),'^#',''));
begin
 if h ~ '^[0-9A-F]{3}$' then
   return repeat(substr(h,1,1),2)||repeat(substr(h,2,1),2)||repeat(substr(h,3,1),2);
 end if;
 if h ~ '^[0-9A-F]{6}$' then return h; end if;
 if h ~ '^[0-9A-F]{8}$' then return case when right(h,2)='FF' then left(h,6) else h end; end if;
 return null;
end $hex$;

create type erp.color_hsl_metrics as (
  hue numeric,saturation numeric,lightness numeric,color_family text,color_family_order integer,relative_luminance numeric,prefix text
);
create function erp.measure_color(p_hex text) returns erp.color_hsl_metrics
language plpgsql immutable security invoker set search_path='' as $hsl$
declare
 x text:=erp.normalize_color_hex(p_hex);rgb bytea;
 r numeric;g numeric;b numeric;hi numeric;lo numeric;delta numeric;
 h numeric:=0;s numeric:=0;l numeric;family text;f_order integer;f_prefix text;lum numeric;
begin
 if x is null then return row(null,null,null,'unspecified',null,null,'CLR')::erp.color_hsl_metrics; end if;
 rgb:=decode(left(x,6),'hex');r:=get_byte(rgb,0)/255::numeric;g:=get_byte(rgb,1)/255::numeric;b:=get_byte(rgb,2)/255::numeric;
 hi:=greatest(r,g,b);lo:=least(r,g,b);delta:=hi-lo;l:=(hi+lo)/2;
 if delta<>0 then
   s:=delta/(1-abs(2*l-1));
   h:=60*case when hi=r then (g-b)/delta when hi=g then (b-r)/delta+2 else (r-g)/delta+4 end;
   if h<0 then h:=h+360;end if;
 end if;
 family:=case
   when l>0.95 then 'white' when l<0.08 then 'black' when s<0.10 then 'gray'
   when l<0.40 and (h>=345 or h<40) then 'brown'
   when h>=345 or h<15 then 'red' when h<40 then 'orange'
   when h<65 then 'yellow' when h<165 then 'green' when h<190 then 'turquoise'
   when h<210 then 'cyan' when h<255 then 'blue' when h<290 then 'violet' else 'pink_purple' end;
 select k.position,k.prefix into f_order,f_prefix from (values
  ('red',1,'RED'),('orange',2,'ORG'),('brown',3,'BRN'),('yellow',4,'YEL'),('green',5,'GRN'),
  ('turquoise',6,'TRQ'),('cyan',7,'CYN'),('blue',8,'BLU'),('violet',9,'VIO'),('pink_purple',10,'PNK'),
  ('white',11,'WHT'),('gray',12,'GRY'),('black',13,'BLK')
 ) k(key,position,prefix) where k.key=family;
 lum:=0.2126*(case when r<=0.04045 then r/12.92 else power((r+0.055)/1.055,2.4) end)
     +0.7152*(case when g<=0.04045 then g/12.92 else power((g+0.055)/1.055,2.4) end)
     +0.0722*(case when b<=0.04045 then b/12.92 else power((b+0.055)/1.055,2.4) end);
 return row(h,s,l,family,f_order,lum,f_prefix)::erp.color_hsl_metrics;
end $hsl$;

do $legacy$ begin
 if exists(select erp.normalize_color_hex(hex_code) from public.colors where hex_code is not null
   group by 1 having count(*)>1) then
   raise exception 'Existing canonical color duplicates require owner reconciliation';
 end if;
 if exists(select 1 from public.colors c
   where c.code ~ '^(RED|ORG|BRN|YEL|GRN|TRQ|CYN|BLU|VIO|PNK|WHT|GRY|BLK)-[0-9A-F]{6}([0-9A-F]{2})?$'
     and c.code is distinct from (erp.measure_color(c.hex_code)).prefix||'-'||erp.normalize_color_hex(c.hex_code)) then
   raise exception 'Legacy color code collides with the new namespace';
 end if;
 if exists(select 1 from public.colors c where c.code ~ '^CLR-[0-9]+$' and c.code<>'CLR-'||c.id::text) then
   raise exception 'Legacy fallback color code collides with the reserved identity';
 end if;
end $legacy$;
create unique index ux_colors_canonical_hex on public.colors(erp.normalize_color_hex(hex_code)) where hex_code is not null;
alter table public.colors add column server_generated_code boolean not null default false;

create function erp.set_color_identity() returns trigger
language plpgsql security invoker set search_path='' as $identity$
declare h text;
begin
 if tg_op='UPDATE' then
   new.server_generated_code:=old.server_generated_code;
   new.code:=old.code;
   if new.hex_code is not distinct from old.hex_code then return new; end if;
 else
   new.server_generated_code:=true;
 end if;
 h:=erp.normalize_color_hex(new.hex_code);
 if new.hex_code is not null and h is null then
   raise exception using errcode='ERP22',message='Invalid color HEX',detail='INVALID_COLOR_HEX';
 end if;
 new.hex_code:=case when h is null then null else '#'||h end;
 if new.server_generated_code then
   new.code:=case when h is null then 'CLR-'||new.id::text else (erp.measure_color(h)).prefix||'-'||h end;
 end if;
 return new;
end $identity$;
create trigger trg_color_identity before insert or update of code,hex_code,server_generated_code on public.colors
for each row execute function erp.set_color_identity();

create view public.colors_with_hue with (security_invoker=true) as
select c.id,c.name,c.code,c.hex_code,c.is_active,c.sort_order,c.updated_at,c.created_at,
  erp.normalize_color_hex(c.hex_code) hex_key,m.hue,m.saturation,m.lightness,m.color_family,m.color_family_order,m.relative_luminance
from public.colors c cross join lateral erp.measure_color(c.hex_code) m;
revoke all on public.colors_with_hue from public,anon,authenticated;
grant select on public.colors_with_hue to authenticated,service_role;
revoke execute on function erp.set_color_identity() from public,anon,authenticated;
revoke execute on function erp.normalize_color_hex(text),erp.measure_color(text) from public,anon;
grant execute on function erp.normalize_color_hex(text),erp.measure_color(text) to authenticated,service_role;
notify pgrst,'reload schema';
