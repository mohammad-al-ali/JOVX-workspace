-- Credentials are provisioned separately and must never be committed.
begin;
alter table public.jovx_staff drop constraint jovx_staff_focus_area_allowed;
alter table public.jovx_staff add constraint jovx_staff_focus_area_allowed check(focus_area is null or focus_area in ('grocery','points_store','commerce','membership_support','administrator_one','administrator_two'));
-- Fail closed if the two independently verified accounts have not been provisioned.
do $$ begin
 if (select count(*) from public.jovx_staff where login_username in ('JOVX1','JOVX2') and role='super_admin') <> 2 then
 raise exception 'Provision and verify both administrators before cutover';
 end if;
end $$;
update public.jovx_staff set active=false,last_updated_at=now() where login_username is null or login_username not in ('JOVX1','JOVX2');
update public.jovx_staff set active=true, role='super_admin',focus_area=case login_username when 'JOVX1' then 'administrator_one' else 'administrator_two' end,last_updated_at=now() where login_username in ('JOVX1','JOVX2');
-- Unique names plus this constraint restrict active assignments to two slots.
alter table public.jovx_staff add constraint jovx_staff_two_full_administrators check (not active or (login_username is not null and login_username in ('JOVX1','JOVX2') and role='super_admin'));
-- Revoke refresh sessions of retired administrator identities; keep audit history.
delete from auth.refresh_tokens where user_id in (select user_id::text from public.jovx_staff where not active);
delete from auth.sessions where user_id in (select user_id from public.jovx_staff where not active);
commit;
