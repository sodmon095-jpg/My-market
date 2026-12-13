-- My Market: насби ягонаи базаи маълумот барои Supabase.
-- Ин ҷадвалҳо бо пешванди mm_ сохта мешаванд, то ҷадвалҳои пешинаи шумо вайрон нашаванд.
-- Пеш аз иҷро: email-и ҳисоби администраторро дар сатри охир иваз кунед.

create extension if not exists pgcrypto;

create table if not exists public.mm_profiles (
  user_id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null default '',
  phone text not null default '',
  role text not null default 'customer' check (role in ('customer','admin','courier')),
  created_at timestamptz not null default now()
);

create table if not exists public.mm_categories (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  sort_order int not null default 0,
  active boolean not null default true,
  created_at timestamptz not null default now()
);

create table if not exists public.mm_products (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  description text not null default '',
  price numeric(12,2) not null check (price >= 0),
  image_url text not null default '',
  category_id uuid references public.mm_categories(id) on delete set null,
  stock int not null default 0 check (stock >= 0),
  active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.mm_pickup_points (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  address text not null,
  phone text not null default '',
  active boolean not null default true,
  created_at timestamptz not null default now()
);

create table if not exists public.mm_couriers (
  id uuid primary key default gen_random_uuid(),
  user_id uuid unique references auth.users(id) on delete set null,
  full_name text not null,
  phone text not null,
  active boolean not null default true,
  fee_per_order numeric(12,2),
  created_at timestamptz not null default now()
);

create table if not exists public.mm_orders (
  id uuid primary key default gen_random_uuid(),
  customer_id uuid references auth.users(id) on delete set null,
  customer_name text not null,
  customer_phone text not null,
  delivery_method text not null check (delivery_method in ('courier','pickup')),
  address text not null default '',
  pickup_point_id uuid references public.mm_pickup_points(id) on delete set null,
  payment_method text not null check (payment_method in ('cash','online')),
  payment_status text not null default 'pending' check (payment_status in ('pending','paid','failed','refunded')),
  order_status text not null default 'new' check (order_status in ('new','accepted','preparing','on_the_way','delivered','cancelled')),
  courier_id uuid references public.mm_couriers(id) on delete set null,
  subtotal numeric(12,2) not null check (subtotal >= 0),
  delivery_fee numeric(12,2) not null default 0 check (delivery_fee >= 0),
  total numeric(12,2) not null check (total >= 0),
  customer_note text not null default '',
  created_at timestamptz not null default now()
);

create table if not exists public.mm_order_items (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.mm_orders(id) on delete cascade,
  product_id uuid references public.mm_products(id) on delete set null,
  product_name text not null,
  unit_price numeric(12,2) not null check (unit_price >= 0),
  quantity int not null check (quantity > 0),
  line_total numeric(12,2) not null check (line_total >= 0)
);

create table if not exists public.mm_store_settings (
  id int primary key default 1 check (id = 1),
  store_name text not null default 'My Market',
  currency text not null default 'TJS',
  delivery_fee numeric(12,2) not null default 0,
  support_phone text not null default '',
  online_payment_enabled boolean not null default false,
  updated_at timestamptz not null default now()
);
insert into public.mm_store_settings(id) values (1) on conflict (id) do nothing;

create or replace function public.mm_is_admin()
returns boolean language sql stable security definer set search_path = public
as $$ select exists(select 1 from public.mm_profiles p where p.user_id = auth.uid() and p.role = 'admin'); $$;

create or replace function public.mm_is_courier()
returns boolean language sql stable security definer set search_path = public
as $$ select exists(select 1 from public.mm_profiles p where p.user_id = auth.uid() and p.role = 'courier'); $$;

create or replace function public.mm_handle_new_user()
returns trigger language plpgsql security definer set search_path = public
as $$ begin
  insert into public.mm_profiles(user_id, full_name, phone)
  values(new.id, coalesce(new.raw_user_meta_data->>'full_name',''), coalesce(new.raw_user_meta_data->>'phone',''))
  on conflict(user_id) do nothing;
  return new;
end; $$;
drop trigger if exists mm_auth_user_created on auth.users;
create trigger mm_auth_user_created after insert on auth.users for each row execute procedure public.mm_handle_new_user();

alter table public.mm_profiles enable row level security;
alter table public.mm_categories enable row level security;
alter table public.mm_products enable row level security;
alter table public.mm_pickup_points enable row level security;
alter table public.mm_couriers enable row level security;
alter table public.mm_orders enable row level security;
alter table public.mm_order_items enable row level security;
alter table public.mm_store_settings enable row level security;

drop policy if exists mm_profiles_read_self_or_admin on public.mm_profiles;
create policy mm_profiles_read_self_or_admin on public.mm_profiles for select to authenticated using (user_id = auth.uid() or public.mm_is_admin());
drop policy if exists mm_profiles_admin_all on public.mm_profiles;
create policy mm_profiles_admin_all on public.mm_profiles for all to authenticated using (public.mm_is_admin()) with check (public.mm_is_admin());

drop policy if exists mm_categories_public_read on public.mm_categories;
create policy mm_categories_public_read on public.mm_categories for select to anon, authenticated using (active or public.mm_is_admin());
drop policy if exists mm_categories_admin_all on public.mm_categories;
create policy mm_categories_admin_all on public.mm_categories for all to authenticated using (public.mm_is_admin()) with check (public.mm_is_admin());

drop policy if exists mm_products_public_read on public.mm_products;
create policy mm_products_public_read on public.mm_products for select to anon, authenticated using (active or public.mm_is_admin());
drop policy if exists mm_products_admin_all on public.mm_products;
create policy mm_products_admin_all on public.mm_products for all to authenticated using (public.mm_is_admin()) with check (public.mm_is_admin());

drop policy if exists mm_pickup_public_read on public.mm_pickup_points;
create policy mm_pickup_public_read on public.mm_pickup_points for select to anon, authenticated using (active or public.mm_is_admin());
drop policy if exists mm_pickup_admin_all on public.mm_pickup_points;
create policy mm_pickup_admin_all on public.mm_pickup_points for all to authenticated using (public.mm_is_admin()) with check (public.mm_is_admin());

drop policy if exists mm_couriers_admin_all on public.mm_couriers;
create policy mm_couriers_admin_all on public.mm_couriers for all to authenticated using (public.mm_is_admin()) with check (public.mm_is_admin());
drop policy if exists mm_couriers_self_read on public.mm_couriers;
create policy mm_couriers_self_read on public.mm_couriers for select to authenticated using (user_id = auth.uid());

drop policy if exists mm_orders_customer_read on public.mm_orders;
create policy mm_orders_customer_read on public.mm_orders for select to authenticated using (customer_id = auth.uid() or public.mm_is_admin() or courier_id in (select c.id from public.mm_couriers c where c.user_id = auth.uid()));
drop policy if exists mm_orders_admin_update on public.mm_orders;
create policy mm_orders_admin_update on public.mm_orders for update to authenticated using (public.mm_is_admin()) with check (public.mm_is_admin());
drop policy if exists mm_orders_courier_update on public.mm_orders;
create policy mm_orders_courier_update on public.mm_orders for update to authenticated using (courier_id in (select c.id from public.mm_couriers c where c.user_id = auth.uid())) with check (courier_id in (select c.id from public.mm_couriers c where c.user_id = auth.uid()));
drop policy if exists mm_order_items_customer_read on public.mm_order_items;
create policy mm_order_items_customer_read on public.mm_order_items for select to authenticated using (exists(select 1 from public.mm_orders o where o.id = order_id and (o.customer_id = auth.uid() or public.mm_is_admin() or o.courier_id in (select c.id from public.mm_couriers c where c.user_id = auth.uid()))));

drop policy if exists mm_settings_public_read on public.mm_store_settings;
create policy mm_settings_public_read on public.mm_store_settings for select to anon, authenticated using (true);
drop policy if exists mm_settings_admin_update on public.mm_store_settings;
create policy mm_settings_admin_update on public.mm_store_settings for update to authenticated using (public.mm_is_admin()) with check (public.mm_is_admin());

create or replace function public.mm_create_order(
  p_customer_name text, p_customer_phone text, p_delivery_method text,
  p_address text, p_pickup_point_id uuid, p_payment_method text,
  p_items jsonb, p_customer_note text default ''
) returns uuid language plpgsql security definer set search_path = public
as $$
declare v_order_id uuid; v_subtotal numeric(12,2) := 0; v_fee numeric(12,2) := 0; v_total numeric(12,2); v_item jsonb; v_product public.mm_products%rowtype; v_qty int;
begin
  if auth.uid() is null then raise exception 'Барои фармоиш аввал ворид шавед'; end if;
  if length(trim(p_customer_name)) < 2 or length(trim(p_customer_phone)) < 6 then raise exception 'Ном ё телефон нодуруст аст'; end if;
  if p_delivery_method not in ('courier','pickup') or p_payment_method not in ('cash','online') then raise exception 'Интихоби фармоиш нодуруст аст'; end if;
  if p_delivery_method = 'courier' and length(trim(coalesce(p_address,''))) < 5 then raise exception 'Суроғаи пурра ворид кунед'; end if;
  if p_delivery_method = 'pickup' and (p_pickup_point_id is null or not exists(select 1 from public.mm_pickup_points where id=p_pickup_point_id and active)) then raise exception 'Нуқтаи қабулро интихоб кунед'; end if;
  if jsonb_typeof(p_items) <> 'array' or jsonb_array_length(p_items)=0 then raise exception 'Сабад холӣ аст'; end if;
  for v_item in select * from jsonb_array_elements(p_items) loop
    v_qty := greatest(1, least(99, (v_item->>'quantity')::int));
    select * into v_product from public.mm_products where id=(v_item->>'product_id')::uuid and active for share;
    if not found then raise exception 'Маҳсулот дастрас нест'; end if;
    if v_product.stock < v_qty then raise exception 'Миқдори маҳсулот кофӣ нест: %', v_product.name; end if;
    v_subtotal := v_subtotal + v_product.price * v_qty;
  end loop;
  select case when p_delivery_method='courier' then delivery_fee else 0 end into v_fee from public.mm_store_settings where id=1;
  v_total := v_subtotal + coalesce(v_fee,0);
  insert into public.mm_orders(customer_id,customer_name,customer_phone,delivery_method,address,pickup_point_id,payment_method,subtotal,delivery_fee,total,customer_note)
  values(auth.uid(),trim(p_customer_name),trim(p_customer_phone),p_delivery_method,coalesce(p_address,''),p_pickup_point_id,p_payment_method,v_subtotal,coalesce(v_fee,0),v_total,coalesce(p_customer_note,'')) returning id into v_order_id;
  for v_item in select * from jsonb_array_elements(p_items) loop
    v_qty := greatest(1, least(99, (v_item->>'quantity')::int));
    select * into v_product from public.mm_products where id=(v_item->>'product_id')::uuid for update;
    insert into public.mm_order_items(order_id,product_id,product_name,unit_price,quantity,line_total)
    values(v_order_id,v_product.id,v_product.name,v_product.price,v_qty,v_product.price*v_qty);
    update public.mm_products set stock=stock-v_qty, updated_at=now() where id=v_product.id;
  end loop;
  return v_order_id;
end; $$;
revoke all on function public.mm_create_order(text,text,text,text,uuid,text,jsonb,text) from public;
grant execute on function public.mm_create_order(text,text,text,text,uuid,text,jsonb,text) to authenticated;

-- Категорияҳои ибтидоӣ
insert into public.mm_categories(name,sort_order) values
('Либос',1),('Пойафзол',2),('Электроника',3),('Лавозимот',4),('Хона ва рӯзгор',5),('Зебоӣ',6)
on conflict(name) do nothing;

-- Администратор: email-ро ба email-и ҳисоби худ иваз кунед ва ин сатрро иҷро намоед.
-- update public.mm_profiles p set role='admin' from auth.users u where p.user_id=u.id and lower(u.email)=lower('EMAIL_ADMIN_HERE');

-- Танзимоти иловагии провайдери пардохт (калидҳои махфӣ ин ҷо нигоҳ дошта намешаванд)
alter table public.mm_store_settings
  add column if not exists payment_provider text not null default '',
  add column if not exists payment_provider_other text not null default '',
  add column if not exists payment_merchant_id text not null default '',
  add column if not exists payment_public_key text not null default '';

-- ҚАДАМИ АДМИН: танҳо БАЪД аз сабти номи ҳисоби худ дар сайт иҷро кунед.
-- EMAIL_ADMIN_HERE-ро бо email-и худ иваз кунед, баъд ҳамин қисмро интихоб карда Run намоед.
-- update public.mm_profiles p
-- set role = 'admin'
-- from auth.users u
-- where p.user_id = u.id
--   and lower(u.email) = lower('EMAIL_ADMIN_HERE');
