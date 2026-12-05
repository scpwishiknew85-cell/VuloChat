-- VuloChat feature expansion: DMs, roles, voice signaling, and notification preferences.
create table public.dm_conversations (
 id uuid primary key default gen_random_uuid(),
 is_group boolean not null default false,
 name text,
 created_by uuid not null references auth.users(id) on delete cascade,
 created_at timestamptz not null default now()
);
create table public.dm_members (
 conversation_id uuid not null references public.dm_conversations(id) on delete cascade,
 user_id uuid not null references auth.users(id) on delete cascade,
 joined_at timestamptz not null default now(),
 primary key(conversation_id,user_id)
);
create table public.dm_messages (
 id uuid primary key default gen_random_uuid(),
 conversation_id uuid not null references public.dm_conversations(id) on delete cascade,
 user_id uuid not null references auth.users(id) on delete cascade,
 content text not null check(char_length(content) between 1 and 4000),
 created_at timestamptz not null default now(),
 edited_at timestamptz
);
create table public.server_roles (
 id uuid primary key default gen_random_uuid(),
 server_id uuid not null references public.servers(id) on delete cascade,
 name text not null check(char_length(name) between 1 and 40),
 color text not null default '#8b7cff',
 permissions bigint not null default 0,
 position integer not null default 0,
 unique(server_id,name)
);
create table public.member_roles (
 server_id uuid not null,
 user_id uuid not null,
 role_id uuid not null references public.server_roles(id) on delete cascade,
 primary key(server_id,user_id,role_id),
 foreign key(server_id,user_id) references public.server_members(server_id,user_id) on delete cascade
);
create table public.voice_signals (
 id uuid primary key default gen_random_uuid(),
 channel_id uuid not null references public.channels(id) on delete cascade,
 sender_id uuid not null references auth.users(id) on delete cascade,
 recipient_id uuid not null references auth.users(id) on delete cascade,
 signal jsonb not null,
 created_at timestamptz not null default now()
);
create table public.push_subscriptions (
 id uuid primary key default gen_random_uuid(),
 user_id uuid not null references auth.users(id) on delete cascade,
 endpoint text not null,
 subscription jsonb not null,
 created_at timestamptz not null default now(),
 unique(user_id,endpoint)
);
create index dm_messages_conversation_created_idx on public.dm_messages(conversation_id,created_at desc);
create index dm_members_user_idx on public.dm_members(user_id);
create index voice_signals_recipient_idx on public.voice_signals(recipient_id,created_at);
alter table public.dm_conversations enable row level security;
alter table public.dm_members enable row level security;
alter table public.dm_messages enable row level security;
alter table public.server_roles enable row level security;
alter table public.member_roles enable row level security;
alter table public.voice_signals enable row level security;
alter table public.push_subscriptions enable row level security;
create or replace function private.is_dm_member(target uuid) returns boolean
language sql stable security definer set search_path='' as $$
 select exists(select 1 from public.dm_members where conversation_id=target and user_id=(select auth.uid()))
$$;
revoke all on function private.is_dm_member(uuid) from public;
grant execute on function private.is_dm_member(uuid) to authenticated;
create policy dm_conversations_read on public.dm_conversations for select to authenticated using(private.is_dm_member(id));
create policy dm_conversations_create on public.dm_conversations for insert to authenticated with check(created_by=(select auth.uid()));
create policy dm_members_read on public.dm_members for select to authenticated using(private.is_dm_member(conversation_id));
create policy dm_members_add on public.dm_members for insert to authenticated with check(user_id=(select auth.uid()) or exists(select 1 from public.dm_conversations d where d.id=conversation_id and d.created_by=(select auth.uid())));
create policy dm_members_remove on public.dm_members for delete to authenticated using(user_id=(select auth.uid()) or exists(select 1 from public.dm_conversations d where d.id=conversation_id and d.created_by=(select auth.uid())));
create policy dm_messages_read on public.dm_messages for select to authenticated using(private.is_dm_member(conversation_id));
create policy dm_messages_insert on public.dm_messages for insert to authenticated with check(user_id=(select auth.uid()) and private.is_dm_member(conversation_id));
create policy dm_messages_update on public.dm_messages for update to authenticated using(user_id=(select auth.uid()) and private.is_dm_member(conversation_id)) with check(user_id=(select auth.uid()) and private.is_dm_member(conversation_id));
create policy dm_messages_delete on public.dm_messages for delete to authenticated using(user_id=(select auth.uid()));
create policy roles_read on public.server_roles for select to authenticated using(private.is_server_member(server_id));
create policy roles_manage on public.server_roles for all to authenticated using(exists(select 1 from public.servers s where s.id=server_id and s.owner_id=(select auth.uid()))) with check(exists(select 1 from public.servers s where s.id=server_id and s.owner_id=(select auth.uid())));
create policy member_roles_read on public.member_roles for select to authenticated using(private.is_server_member(server_id));
create policy member_roles_manage on public.member_roles for all to authenticated using(exists(select 1 from public.servers s where s.id=server_id and s.owner_id=(select auth.uid()))) with check(exists(select 1 from public.servers s where s.id=server_id and s.owner_id=(select auth.uid())));
create policy voice_signals_read on public.voice_signals for select to authenticated using(recipient_id=(select auth.uid()) or sender_id=(select auth.uid()));
create policy voice_signals_send on public.voice_signals for insert to authenticated with check(sender_id=(select auth.uid()) and recipient_id<>(select auth.uid()) and private.is_server_member((select server_id from public.channels where id=channel_id)));
create policy voice_signals_delete on public.voice_signals for delete to authenticated using(sender_id=(select auth.uid()) or recipient_id=(select auth.uid()));
create policy push_subscriptions_own on public.push_subscriptions for all to authenticated using(user_id=(select auth.uid())) with check(user_id=(select auth.uid()));
grant select,insert,update,delete on public.dm_conversations,public.dm_members,public.dm_messages,public.server_roles,public.member_roles,public.voice_signals,public.push_subscriptions to authenticated;
alter publication supabase_realtime add table public.dm_messages;
alter publication supabase_realtime add table public.voice_signals;
