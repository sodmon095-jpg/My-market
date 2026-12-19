-- My Market: нигоҳ доштани забони интихобкардаи ҳар муштарӣ дар профили худ.
-- Иҷрои якдафъаина дар Supabase -> SQL Editor.
alter table public.mm_profiles
  add column if not exists preferred_language text not null default 'tg'
  check (preferred_language in ('tg','ru'));

update public.mm_profiles
set preferred_language='tg'
where preferred_language is null;
