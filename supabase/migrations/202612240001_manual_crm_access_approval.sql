-- CRM access: only explicitly approved email addresses may enter the workspace.
-- New verified users can create their own pending request; only the CRM admin can decide it.
begin;

drop policy if exists "PW live users can self-approve CRM access" on public.crm_access_requests;
drop policy if exists "Verified PW users and CRM admin can self-register" on public.crm_access_requests;
drop policy if exists "CRM admin can review all access requests" on public.crm_access_requests;
drop policy if exists "CRM admin can update access requests" on public.crm_access_requests;

create policy "Verified users can request CRM access"
on public.crm_access_requests
for insert
to authenticated
with check (
  user_id = (select auth.uid())
  and lower(email) = lower(coalesce((select auth.jwt())->>'email', ''))
  and (
    (status = 'pending' and reviewed_at is null and reviewed_by is null)
    or (
      lower(coalesce((select auth.jwt())->>'email', '')) = 'rohitkumarprajapti1996@gmail.com'
      and status = 'approved'
    )
  )
);

create policy "CRM admin can review all access requests"
on public.crm_access_requests
for select
to authenticated
using (
  lower(coalesce((select auth.jwt())->>'email', '')) = 'rohitkumarprajapti1996@gmail.com'
);

create policy "CRM admin can update access requests"
on public.crm_access_requests
for update
to authenticated
using (
  lower(coalesce((select auth.jwt())->>'email', '')) = 'rohitkumarprajapti1996@gmail.com'
)
with check (
  lower(coalesce((select auth.jwt())->>'email', '')) = 'rohitkumarprajapti1996@gmail.com'
  and status in ('pending', 'approved', 'rejected')
);

commit;
