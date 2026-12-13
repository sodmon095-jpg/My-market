-- Баъди сабти ном ва тасдиқи email-и ҳисоби худ иҷро кунед.
-- EMAIL-и худро ба ҷои EMAIL_ADMIN_HERE гузоред.
update public.mm_profiles p
set role = 'admin'
from auth.users u
where p.user_id = u.id
  and lower(u.email) = lower('EMAIL_ADMIN_HERE');
