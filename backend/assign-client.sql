create or replace function public.claim_my_companies() returns setof public.companies language plpgsql security definer set search_path=public as $$
begin
 insert into public.company_members(company_id,user_id)
 select id, auth.uid() from public.companies where lower(email)=lower(auth.jwt()->>'email')
 on conflict do nothing;
 return query select c.* from public.companies c join public.company_members m on m.company_id=c.id where m.user_id=auth.uid();
end $$;
grant execute on function public.claim_my_companies() to authenticated;
