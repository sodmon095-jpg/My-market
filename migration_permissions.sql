-- My Market: ислоҳи иҷозатҳои ҷадвалҳо барои барномаи веб ва Android.
-- Ин скриптро як маротиба дар Supabase -> SQL Editor иҷро кунед.
-- RLS фаъол мемонад; ин GRANT танҳо иҷозати SQL медиҳад, policy-ҳо дастрасиро маҳдуд мекунанд.

grant usage on schema public to anon, authenticated;

-- Маълумоти барои намоиши мағоза дастрас
grant select on public.mm_categories to anon, authenticated;
grant select on public.mm_products to anon, authenticated;
grant select on public.mm_pickup_points to anon, authenticated;
grant select on public.mm_store_settings to anon, authenticated;

-- Амалҳои ҳисоби корбар ва панели администратор.
-- RLS policy-ҳои мавҷуда муайян мекунанд, ки кадом сатрҳоро ҳар корбар тағйир дода метавонад.
grant select, insert, update on public.mm_profiles to authenticated;
grant select, insert, update, delete on public.mm_categories to authenticated;
grant select, insert, update, delete on public.mm_products to authenticated;
grant select, insert, update, delete on public.mm_pickup_points to authenticated;
grant select, insert, update, delete on public.mm_couriers to authenticated;
grant select, update on public.mm_orders to authenticated;
grant select on public.mm_order_items to authenticated;

-- Иҷозати иҷрои RPC-и фармоиш (RLS ва санҷишҳои дохили функсия боқӣ мемонанд).
grant execute on function public.mm_create_order(text,text,text,text,uuid,text,jsonb,text) to authenticated;
