-- NIMC IT Help Desk schema. Run once in Supabase > SQL Editor.
create type app_role as enum ('staff','officer','admin','super_admin');
create type t_priority as enum ('low','medium','high','critical');
create type t_status as enum ('open','assigned','in_progress','pending','escalated','resolved','closed');

create table departments(id serial primary key, name text unique not null);
create table offices(id serial primary key, name text unique not null, state text);
create table categories(id serial primary key, name text unique not null);
insert into categories(name) values ('Hardware'),('Software'),('Network'),('Internet'),('Printers'),('Email'),('Password issues'),('Applications'),('Other');

create table profiles(
  id uuid primary key references auth.users on delete cascade,
  full_name text, email text, role app_role not null default 'staff',
  department_id int references departments, office_id int references offices,
  active boolean not null default true, created_at timestamptz default now());

create function is_support() returns boolean language sql stable security definer set search_path=public as
$$ select exists(select 1 from profiles where id=auth.uid() and active and role in ('officer','admin','super_admin')) $$;
create function is_admin() returns boolean language sql stable security definer set search_path=public as
$$ select exists(select 1 from profiles where id=auth.uid() and active and role in ('admin','super_admin')) $$;

-- internal staff only: restrict sign-up to the NIMC email domain
create function handle_new_user() returns trigger language plpgsql security definer set search_path=public as $$
begin
  if lower(new.email) not like '%@nimc.gov.ng' then raise exception 'Only NIMC staff emails are allowed'; end if;
  insert into profiles(id,email,full_name) values (new.id,new.email,coalesce(new.raw_user_meta_data->>'full_name',''));
  return new; end $$;
create trigger on_signup after insert on auth.users for each row execute function handle_new_user();

-- block role escalation by anyone except admins
create function guard_profile() returns trigger language plpgsql security definer set search_path=public as $$
begin
  if not is_admin() and (new.role<>old.role or new.active<>old.active) then raise exception 'Not allowed'; end if;
  return new; end $$;
create trigger guard_profile before update on profiles for each row execute function guard_profile();

create table tickets(
  id uuid primary key default gen_random_uuid(), ticket_no bigint generated always as identity,
  title text not null, description text not null,
  category_id int references categories, priority t_priority not null default 'medium',
  status t_status not null default 'open',
  requester_id uuid not null references profiles default auth.uid(), assignee_id uuid references profiles,
  created_at timestamptz default now(), updated_at timestamptz default now(), resolved_at timestamptz);
create table comments(
  id uuid primary key default gen_random_uuid(), ticket_id uuid not null references tickets on delete cascade,
  author_id uuid not null references profiles default auth.uid(), body text not null,
  internal boolean not null default false, created_at timestamptz default now());
create table attachments(
  id uuid primary key default gen_random_uuid(), ticket_id uuid not null references tickets on delete cascade,
  path text not null, name text, uploaded_by uuid default auth.uid(), created_at timestamptz default now());
create table notifications(
  id uuid primary key default gen_random_uuid(), user_id uuid not null references profiles on delete cascade,
  ticket_id uuid references tickets on delete cascade, message text not null, read boolean default false, created_at timestamptz default now());
create table kb_articles(id serial primary key, title text not null, body text not null, category_id int references categories, published boolean default true, created_at timestamptz default now());
create table assets(
  id serial primary key, tag text unique not null, type text, model text, serial_no text,
  assigned_to uuid references profiles, office_id int references offices, status text default 'in_use',
  last_maintenance date, notes text);

-- notifications + timestamps
create function notify_ticket() returns trigger language plpgsql security definer set search_path=public as $$
begin
  if tg_op='INSERT' then
    insert into notifications(user_id,ticket_id,message) select id,new.id,'New ticket #'||new.ticket_no||': '||new.title from profiles where role in ('officer','admin','super_admin') and active;
  else
    new.updated_at=now();
    if new.status in ('resolved','closed') and old.status not in ('resolved','closed') then new.resolved_at=now(); end if;
    if new.status<>old.status then insert into notifications(user_id,ticket_id,message) values (new.requester_id,new.id,'Ticket #'||new.ticket_no||' is now '||new.status); end if;
    if new.assignee_id is distinct from old.assignee_id and new.assignee_id is not null then
      insert into notifications(user_id,ticket_id,message) values (new.assignee_id,new.id,'Ticket #'||new.ticket_no||' was assigned to you'); end if;
  end if; return new; end $$;
create trigger t_ins after insert on tickets for each row execute function notify_ticket();
create trigger t_upd before update on tickets for each row execute function notify_ticket();

create function notify_comment() returns trigger language plpgsql security definer set search_path=public as $$
declare t tickets;
begin
  select * into t from tickets where id=new.ticket_id;
  if new.author_id=t.requester_id then
    if t.assignee_id is not null then insert into notifications(user_id,ticket_id,message) values (t.assignee_id,t.id,'New reply on ticket #'||t.ticket_no); end if;
  elsif not new.internal then insert into notifications(user_id,ticket_id,message) values (t.requester_id,t.id,'New reply on ticket #'||t.ticket_no); end if;
  return new; end $$;
create trigger c_ins after insert on comments for each row execute function notify_comment();

-- Row Level Security
alter table profiles enable row level security; alter table departments enable row level security; alter table offices enable row level security;
alter table categories enable row level security; alter table tickets enable row level security; alter table comments enable row level security;
alter table attachments enable row level security; alter table notifications enable row level security; alter table kb_articles enable row level security; alter table assets enable row level security;

create policy p_sel on profiles for select using (id=auth.uid() or is_support());
create policy p_upd on profiles for update using (id=auth.uid() or is_admin());
create policy ref_sel_d on departments for select using (auth.uid() is not null);
create policy ref_all_d on departments for all using (is_admin()) with check (is_admin());
create policy ref_sel_o on offices for select using (auth.uid() is not null);
create policy ref_all_o on offices for all using (is_admin()) with check (is_admin());
create policy ref_sel_c on categories for select using (auth.uid() is not null);
create policy ref_all_c on categories for all using (is_admin()) with check (is_admin());
create policy t_sel on tickets for select using (requester_id=auth.uid() or is_support());
create policy t_ins on tickets for insert with check (requester_id=auth.uid() and status='open' and assignee_id is null);
create policy t_upd on tickets for update using (is_support());
create policy c_sel on comments for select using (is_support() or (not internal and exists(select 1 from tickets t where t.id=ticket_id and t.requester_id=auth.uid())));
create policy c_ins on comments for insert with check (author_id=auth.uid() and (is_support() or (not internal and exists(select 1 from tickets t where t.id=ticket_id and t.requester_id=auth.uid()))));
create policy a_sel on attachments for select using (is_support() or exists(select 1 from tickets t where t.id=ticket_id and t.requester_id=auth.uid()));
create policy a_ins on attachments for insert with check (uploaded_by=auth.uid() and (is_support() or exists(select 1 from tickets t where t.id=ticket_id and t.requester_id=auth.uid())));
create policy n_sel on notifications for select using (user_id=auth.uid());
create policy n_upd on notifications for update using (user_id=auth.uid());
create policy kb_sel on kb_articles for select using (published or is_support());
create policy kb_all on kb_articles for all using (is_support()) with check (is_support());
create policy as_sel on assets for select using (is_support() or assigned_to=auth.uid());
create policy as_all on assets for all using (is_admin()) with check (is_admin());

-- private storage bucket for attachments
insert into storage.buckets(id,name,public) values ('attachments','attachments',false) on conflict do nothing;
create policy st_ins on storage.objects for insert to authenticated with check (bucket_id='attachments');
create policy st_sel on storage.objects for select to authenticated using (bucket_id='attachments' and (owner=auth.uid() or is_support()));

-- realtime
alter publication supabase_realtime add table tickets, comments, notifications;

-- ticket stats for dashboards (respects RLS)
create view ticket_stats with (security_invoker=true) as
select status, priority, count(*) n, avg(extract(epoch from resolved_at-created_at)/3600) avg_hours from tickets group by status, priority;

-- After your first sign-up, make yourself Super Admin:
-- update profiles set role='super_admin' where email='you@nimc.gov.ng';
