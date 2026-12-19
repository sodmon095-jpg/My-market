-- My Market: муҳофизати фармоиш аз сабти такрорӣ ва камшавии нодурусти анбор.
-- Ин migration-ро як маротиба дар Supabase SQL Editor иҷро кунед.
create or replace function public.mm_create_order(
  p_customer_name text,
  p_customer_phone text,
  p_delivery_method text,
  p_address text,
  p_pickup_point_id uuid,
  p_payment_method text,
  p_items jsonb,
  p_customer_note text default ''
) returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_order_id uuid;
  v_subtotal numeric(12,2) := 0;
  v_fee numeric(12,2) := 0;
  v_item record;
  v_product public.mm_products%rowtype;
begin
  if auth.uid() is null then
    raise exception 'Барои фармоиш аввал ворид шавед';
  end if;

  if length(trim(coalesce(p_customer_name,''))) < 2
     or length(trim(coalesce(p_customer_phone,''))) < 6 then
    raise exception 'Ном ё телефон нодуруст аст';
  end if;

  if p_delivery_method not in ('courier','pickup') then
    raise exception 'Усули расонидан нодуруст аст';
  end if;

  -- Пардохти онлайн то пайвасти воқеии провайдер иҷозат дода намешавад.
  if p_payment_method <> 'cash' then
    raise exception 'Пардохти онлайн ҳоло фаъол нест. Пардохти нақдро интихоб кунед';
  end if;

  if p_delivery_method = 'courier'
     and length(trim(coalesce(p_address,''))) < 5 then
    raise exception 'Суроғаи пурра ворид кунед';
  end if;

  if p_delivery_method = 'pickup'
     and (p_pickup_point_id is null or not exists(
       select 1 from public.mm_pickup_points
       where id = p_pickup_point_id and active
     )) then
    raise exception 'Нуқтаи қабули фаъолро интихоб кунед';
  end if;

  if p_items is null or jsonb_typeof(p_items) <> 'array'
     or jsonb_array_length(p_items) = 0 then
    raise exception 'Сабад холӣ аст';
  end if;

  -- Маҳсулоти такрорӣ ҷамъ карда мешавад; ҳар маҳсулот бо тартиби ID lock мешавад.
  -- Ин пешгирӣ мекунад, ки ду харидор як захираи охиринро ҳамзамон харанд.
  for v_item in
    select
      (x->>'product_id')::uuid as product_id,
      sum((x->>'quantity')::integer)::integer as quantity
    from jsonb_array_elements(p_items) as x
    group by (x->>'product_id')::uuid
    order by (x->>'product_id')::uuid
  loop
    if v_item.quantity is null or v_item.quantity < 1 or v_item.quantity > 99 then
      raise exception 'Миқдори маҳсулот бояд аз 1 то 99 бошад';
    end if;

    select * into v_product
    from public.mm_products
    where id = v_item.product_id and active = true
    for update;

    if not found then
      raise exception 'Маҳсулот дастрас нест';
    end if;

    if v_product.stock < v_item.quantity then
      raise exception 'Миқдори маҳсулот кофӣ нест: %', v_product.name;
    end if;

    v_subtotal := v_subtotal + v_product.price * v_item.quantity;
  end loop;

  select case when p_delivery_method = 'courier' then delivery_fee else 0 end
  into v_fee
  from public.mm_store_settings
  where id = 1;

  v_fee := coalesce(v_fee,0);

  insert into public.mm_orders(
    customer_id, customer_name, customer_phone, delivery_method,
    address, pickup_point_id, payment_method, subtotal,
    delivery_fee, total, customer_note
  )
  values(
    auth.uid(), trim(p_customer_name), trim(p_customer_phone),
    p_delivery_method, coalesce(trim(p_address),''), p_pickup_point_id,
    'cash', v_subtotal, v_fee, v_subtotal + v_fee,
    left(coalesce(trim(p_customer_note),''),1000)
  )
  returning id into v_order_id;

  for v_item in
    select
      (x->>'product_id')::uuid as product_id,
      sum((x->>'quantity')::integer)::integer as quantity
    from jsonb_array_elements(p_items) as x
    group by (x->>'product_id')::uuid
    order by (x->>'product_id')::uuid
  loop
    select * into v_product
    from public.mm_products
    where id = v_item.product_id;

    insert into public.mm_order_items(
      order_id, product_id, product_name, unit_price, quantity, line_total
    )
    values(
      v_order_id, v_product.id, v_product.name,
      v_product.price, v_item.quantity,
      v_product.price * v_item.quantity
    );

    update public.mm_products
    set stock = stock - v_item.quantity,
        updated_at = now()
    where id = v_product.id;
  end loop;

  return v_order_id;
end;
$$;

revoke all on function public.mm_create_order(text,text,text,text,uuid,text,jsonb,text) from public;
grant execute on function public.mm_create_order(text,text,text,text,uuid,text,jsonb,text) to authenticated;
