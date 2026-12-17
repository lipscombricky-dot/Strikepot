-- StrikePot cloud-sync permissions. Review before applying to the live project.
-- Grants are limited to signed-in users; existing row-level security remains enabled.
grant usage on schema public to authenticated;
grant select, insert, update on table public.profiles to authenticated;
grant select, insert, update on table public.organizations to authenticated;
grant select, insert, update, delete on table public.organization_members to authenticated;
grant select, insert, update on table public.events to authenticated;
grant select, insert, update, delete on table public.event_participants to authenticated;
grant select, insert, update, delete on table public.pots to authenticated;
grant select, insert, update, delete on table public.pot_entries to authenticated;
grant select, insert, update, delete on table public.game_scores to authenticated;
grant select, insert, update, delete on table public.payouts to authenticated;
grant select on table public.audit_logs to authenticated;
revoke all on table public.profiles, public.organizations, public.organization_members,
  public.events, public.event_participants, public.pots, public.pot_entries,
  public.game_scores, public.payouts, public.audit_logs from anon;

-- These functions are used only by database triggers.
revoke all on function public.add_org_owner_membership() from public, anon, authenticated;
revoke all on function public.rls_auto_enable() from public, anon, authenticated;
revoke all on function public.validate_payout_percentages() from public, anon, authenticated;
-- RLS policies call this helper for authenticated members only.
revoke all on function public.is_org_member(uuid) from public, anon;
grant execute on function public.is_org_member(uuid) to authenticated;
alter function public.validate_payout_percentages() set search_path = pg_catalog;