-- StrikePot cloud-sync permissions and RLS hardening.
-- Apply only after reviewing this file in the PR.
--
-- The app currently needs direct access only to profiles, organizations,
-- events, event_participants, pots, pot_entries, and game_scores.
-- Payment status is stored on pot_entries. Payout finalization and audit-log
-- browsing are not part of this cloud-sync MVP.
--
-- RLS is already enabled on all ten StrikePot tables. These grants do not
-- bypass RLS: each request must still satisfy the row policies below.

grant usage on schema public to authenticated;

-- Remove broad/default exposure before granting the exact app operations.
revoke all on table
  public.profiles,
  public.organizations,
  public.events,
  public.event_participants,
  public.pots,
  public.pot_entries,
  public.game_scores,
  public.organization_members,
  public.payouts,
  public.audit_logs
from anon, authenticated, public;

-- PostgREST upsert requires SELECT, INSERT, and UPDATE.
grant select, insert, update on table public.profiles to authenticated;
grant select, insert, update on table public.organizations to authenticated;
grant select, insert, update on table public.events to authenticated;
grant select, insert, update on table public.event_participants to authenticated;
grant select, insert, update on table public.pots to authenticated;
grant select, insert, update on table public.pot_entries to authenticated;

-- Scores are upserted and cleared game slots are deleted after a successful
-- upsert, so DELETE is required only on game_scores.
grant select, insert, update, delete on table public.game_scores to authenticated;

-- The app does not directly manage memberships, finalized payouts, or audit
-- logs. The owner-membership trigger and is_org_member() helper handle the
-- membership checks internally; do not expose these tables to app clients.
revoke all on table
  public.organization_members,
  public.payouts,
  public.audit_logs
from anon, authenticated, public;

-- Policies were previously scoped to PUBLIC. Narrow every existing policy to
-- signed-in users so a future anon table grant cannot accidentally expose rows.
alter policy "profiles self insert" on public.profiles to authenticated;
alter policy "profiles self read" on public.profiles to authenticated;
alter policy "profiles self update" on public.profiles to authenticated;

alter policy "org members read org" on public.organizations to authenticated;
alter policy "org owner create" on public.organizations to authenticated;
alter policy "org owner update" on public.organizations to authenticated;

alter policy "members owner manage" on public.organization_members to authenticated;
alter policy "members read same org" on public.organization_members to authenticated;

alter policy "events members read" on public.events to authenticated;
alter policy "events organizers insert" on public.events to authenticated;
alter policy "events organizers update" on public.events to authenticated;

alter policy "participants event members" on public.event_participants to authenticated;
alter policy "pots event members" on public.pots to authenticated;
alter policy "entries pot members" on public.pot_entries to authenticated;
alter policy "scores pot members" on public.game_scores to authenticated;
alter policy "payouts pot members" on public.payouts to authenticated;
alter policy "audit org members read" on public.audit_logs to authenticated;

-- Keep the SECURITY DEFINER membership helper outside the exposed
-- public API schema. Policies retain their dependency on this function when
-- PostgreSQL moves it to the private schema.
create schema if not exists private;
revoke all on schema private from public, anon;
grant usage on schema private to authenticated;
alter function public.is_org_member(uuid) set schema private;
revoke all on function private.is_org_member(uuid) from public, anon, authenticated;
grant execute on function private.is_org_member(uuid) to authenticated;
alter function private.is_org_member(uuid) set search_path = pg_catalog;

-- IMPORTANT: keep the private schema out of Supabase Dashboard -> API ->
-- Exposed schemas. Only public should be exposed for the StrikePot app.

-- These functions are trigger/event-trigger entry points, not client RPCs.
-- Existing triggers continue to invoke them; clients do not need EXECUTE.
revoke all on function public.add_org_owner_membership() from public, anon, authenticated;
revoke all on function public.rls_auto_enable() from public, anon, authenticated;
revoke all on function public.validate_payout_percentages() from public, anon, authenticated;

-- All object references in these functions are schema-qualified (or built-ins),
-- so pg_catalog is a safe fixed search_path and prevents object-shadowing.
alter function public.add_org_owner_membership() set search_path = pg_catalog;
alter function public.rls_auto_enable() set search_path = pg_catalog;
alter function public.validate_payout_percentages() set search_path = pg_catalog;
