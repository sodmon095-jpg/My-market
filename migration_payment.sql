-- Агар setup.sql-ро пештар иҷро карда бошед, танҳо ҳамин migration-ро иҷро кунед.
-- Агар setup.sql-и ҳамин баста аз аввал иҷро шавад, ин файлро дигар иҷро кардан шарт нест.
alter table public.mm_store_settings
  add column if not exists payment_provider text not null default '',
  add column if not exists payment_provider_other text not null default '',
  add column if not exists payment_merchant_id text not null default '',
  add column if not exists payment_public_key text not null default '';
