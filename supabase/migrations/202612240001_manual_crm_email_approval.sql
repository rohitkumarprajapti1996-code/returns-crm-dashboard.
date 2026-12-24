-- PW Returns CRM: manually approved email access only.
-- Apply to CRM project jtghqhfnruwtsfdxvsra after branch validation.
-- This migration intentionally is not applied to the live database during branch testing.

begin;

drop policy if exists "PW live users can self-approve CRM access" on public.crm_access_requests;
drop policy if exists "Verified PW users and CRM admin can self-register" on public.crm_access_requests;
drop policy if exists "Users can read their own CRM access request" on public.crm_access_requests;

-- Users may see only their own request. The CRM administrator may review all requests.
create policy "Users can read own request or CRM admin can review all"
on public.crm_access_requests
for select
to authenticated
using (
  user_id = (select auth.uid())
  or lower(coalesce((select auth.jwt())->>'email','')) = 'rohitkumarprajapti1996@gmail.com'
);

-- Email OTP verification creates a pending request. The configured CRM administrator
-- may create their own initial approved record; no other user may self-approve.
create policy "Authenticated users can request CRM access"
on public.crm_access_requests
for insert
to authenticated
with check (
  user_id = (select auth.uid())
  and lower(email) = lower(coalesce((select auth.jwt())->>'email',''))
  and (
    status = 'pending'
    or (
      status = 'approved'
      and lower(email) = 'rohitkumarprajapti1996@gmail.com'
    )
  )
);

-- Only the configured administrator may approve or reject requests.
create policy "Only CRM admin can review access requests"
on public.crm_access_requests
for update
to authenticated
using (
  lower(coalesce((select auth.jwt())->>'email','')) = 'rohitkumarprajapti1996@gmail.com'
)
with check (
  lower(coalesce((select auth.jwt())->>'email','')) = 'rohitkumarprajapti1996@gmail.com'
  and status in ('pending','approved','rejected')
);

commit;
