-- =====================================================================
-- U'y JAY — Supabase ma'lumotlar bazasi
-- Supabase Dashboard → SQL Editor → New query → shu faylni to'liq
-- joylashtiring va "Run" bosing. Qayta ishga tushirish xavfsiz.
-- =====================================================================

create extension if not exists pgcrypto;

-- ---------- Foydalanuvchilar ----------
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null default '',
  avatar_url text,
  is_admin boolean not null default false,
  is_banned boolean not null default false,
  created_at timestamptz not null default now()
);

-- Google orqali kirganda profil avtomatik yaratiladi (faqat ism, pochta saqlanmaydi)
create or replace function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles (id, full_name, avatar_url)
  values (
    new.id,
    left(coalesce(new.raw_user_meta_data->>'full_name', new.raw_user_meta_data->>'name', ''), 40),
    new.raw_user_meta_data->>'avatar_url'
  )
  on conflict (id) do nothing;
  return new;
end $$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users
  for each row execute function public.handle_new_user();

create or replace function public.is_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select coalesce((select is_admin from public.profiles where id = auth.uid()), false)
$$;

-- ---------- Sozlamalar (admin boshqaradi) ----------
create table if not exists public.app_settings (
  key text primary key,
  value jsonb not null
);
insert into public.app_settings (key, value) values
  ('free_mode', 'true'),
  ('prices', '{"sale":{"1":300000,"2":500000,"3":700000},"rent":{"1":59000,"2":99000,"3":139000}}'),
  ('extend_price', '{"sale":200000,"rent":59000}')
on conflict (key) do nothing;

-- ---------- E'lonlar ----------
create table if not exists public.listings (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references public.profiles(id) on delete cascade,
  kind text not null check (kind in ('sale','rent')),
  rooms int not null check (rooms between 1 and 20),
  price bigint not null check (price > 0),
  phone text not null,
  district text not null,
  mpy text not null default '',
  street text not null default '',
  house_no text not null default '',
  lat double precision,
  lng double precision,
  description text not null default '',
  images text[] not null default '{}',
  status text not null default 'pending' check (status in ('pending','active','rejected','expired','deleted')),
  tariff_months int not null default 1,
  paid_code text,
  expires_at timestamptz,
  likes_count int not null default 0,
  comments_count int not null default 0,
  score int generated always as (likes_count + comments_count) stored,
  created_at timestamptz not null default now()
);
create index if not exists listings_feed_idx on public.listings (status, kind, score desc, created_at desc);
create index if not exists listings_owner_idx on public.listings (owner_id);

-- Egasi faqat narx/telefon/tavsifni o'zgartira oladi yoki o'chiradi (status='deleted')
create or replace function public.guard_listing_update() returns trigger
language plpgsql as $$
begin
  if current_user = 'authenticated' and not public.is_admin() then
    if new.status <> old.status and new.status <> 'deleted' then
      raise exception 'not_allowed';
    end if;
    new.owner_id := old.owner_id;
    new.expires_at := old.expires_at;
    new.tariff_months := old.tariff_months;
    new.likes_count := old.likes_count;
    new.comments_count := old.comments_count;
    new.kind := old.kind;
    new.paid_code := old.paid_code;
  end if;
  return new;
end $$;
drop trigger if exists listings_guard on public.listings;
create trigger listings_guard before update on public.listings
  for each row execute function public.guard_listing_update();

-- ---------- To'lov kodlari (Telegram bot yaratadi) ----------
create table if not exists public.payment_codes (
  code text primary key,
  kind text not null check (kind in ('sale','rent')),
  months int not null,
  purpose text not null default 'new' check (purpose in ('new','extend')),
  used_by uuid references public.profiles(id),
  used_at timestamptz,
  created_at timestamptz not null default now()
);

-- ---------- Layk, saqlash, fikr ----------
create table if not exists public.likes (
  listing_id uuid references public.listings(id) on delete cascade,
  user_id uuid references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (listing_id, user_id)
);
create table if not exists public.saves (
  listing_id uuid references public.listings(id) on delete cascade,
  user_id uuid references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (listing_id, user_id)
);
create table if not exists public.comments (
  id uuid primary key default gen_random_uuid(),
  listing_id uuid not null references public.listings(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  text text not null check (char_length(text) between 1 and 500),
  created_at timestamptz not null default now()
);

create or replace function public.bump_counts() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  col text := case when tg_table_name = 'likes' then 'likes_count' else 'comments_count' end;
  lid uuid := coalesce(new.listing_id, old.listing_id);
  delta int := case when tg_op = 'INSERT' then 1 else -1 end;
begin
  execute format('update public.listings set %I = greatest(0, %I + $1) where id = $2', col, col) using delta, lid;
  return null;
end $$;
drop trigger if exists likes_count on public.likes;
create trigger likes_count after insert or delete on public.likes for each row execute function public.bump_counts();
drop trigger if exists comments_count on public.comments;
create trigger comments_count after insert or delete on public.comments for each row execute function public.bump_counts();

-- ---------- Shikoyat va bloklash ----------
create table if not exists public.reports (
  id uuid primary key default gen_random_uuid(),
  listing_id uuid references public.listings(id) on delete cascade,
  reporter_id uuid references public.profiles(id) on delete cascade,
  reason text not null,
  created_at timestamptz not null default now()
);
create table if not exists public.blocks (
  blocker_id uuid references public.profiles(id) on delete cascade,
  blocked_id uuid references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (blocker_id, blocked_id)
);

-- ---------- Chat ----------
create table if not exists public.conversations (
  id uuid primary key default gen_random_uuid(),
  listing_id uuid references public.listings(id) on delete set null,
  buyer_id uuid not null references public.profiles(id) on delete cascade,
  seller_id uuid not null references public.profiles(id) on delete cascade,
  last_message text not null default '',
  last_at timestamptz not null default now(),
  buyer_cleared_at timestamptz,
  seller_cleared_at timestamptz,
  created_at timestamptz not null default now(),
  unique (listing_id, buyer_id)
);
create table if not exists public.messages (
  id uuid primary key default gen_random_uuid(),
  conversation_id uuid not null references public.conversations(id) on delete cascade,
  sender_id uuid not null references public.profiles(id) on delete cascade,
  text text not null check (char_length(text) between 1 and 1000),
  created_at timestamptz not null default now()
);
create index if not exists messages_conv_idx on public.messages (conversation_id, created_at);

create or replace function public.on_message() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  update public.conversations set last_message = left(new.text, 200), last_at = new.created_at
  where id = new.conversation_id;
  return new;
end $$;
drop trigger if exists messages_after on public.messages;
create trigger messages_after after insert on public.messages for each row execute function public.on_message();

-- ---------- Funksiyalar (RPC) ----------

-- E'lon yaratish: bepul rejimda yoki to'lov kodi bilan. Holati: tekshiruvda.
create or replace function public.create_listing(p_data jsonb, p_months int, p_code text)
returns uuid language plpgsql security definer set search_path = public as $$
declare
  me uuid := auth.uid();
  free boolean := coalesce((select value::text::boolean from app_settings where key = 'free_mode'), false);
  k text := p_data->>'kind';
  new_id uuid;
begin
  if me is null then raise exception 'login_required'; end if;
  if (select is_banned from profiles where id = me) then raise exception 'banned'; end if;
  if p_months not in (1,2,3) then raise exception 'bad_months'; end if;
  if coalesce(array_length(array(select jsonb_array_elements_text(p_data->'images')), 1), 0) < 3 then
    raise exception 'need_photos';
  end if;
  if not free then
    update payment_codes set used_by = me, used_at = now()
      where code = upper(trim(p_code)) and used_by is null and kind = k and months = p_months and purpose = 'new';
    if not found then raise exception 'code_invalid'; end if;
  end if;
  insert into listings (owner_id, kind, rooms, price, phone, district, mpy, street, house_no, lat, lng, description, images, tariff_months, paid_code)
  values (
    me, k, (p_data->>'rooms')::int, (p_data->>'price')::bigint, p_data->>'phone', p_data->>'district',
    coalesce(p_data->>'mpy',''), coalesce(p_data->>'street',''), coalesce(p_data->>'house_no',''),
    (p_data->>'lat')::double precision, (p_data->>'lng')::double precision,
    left(coalesce(p_data->>'description',''), 1500),
    array(select jsonb_array_elements_text(p_data->'images')),
    p_months, case when free then null else upper(trim(p_code)) end
  ) returning id into new_id;
  return new_id;
end $$;

-- E'lonni 1 oyga uzaytirish
create or replace function public.extend_listing(p_listing uuid, p_code text)
returns void language plpgsql security definer set search_path = public as $$
declare
  me uuid := auth.uid();
  free boolean := coalesce((select value::text::boolean from app_settings where key = 'free_mode'), false);
  l listings;
begin
  select * into l from listings where id = p_listing and owner_id = me;
  if not found then raise exception 'not_found'; end if;
  if not free then
    update payment_codes set used_by = me, used_at = now()
      where code = upper(trim(p_code)) and used_by is null and kind = l.kind and months = 1 and purpose = 'extend';
    if not found then raise exception 'code_invalid'; end if;
  end if;
  update listings set
    expires_at = greatest(coalesce(expires_at, now()), now()) + interval '1 month',
    status = case when status in ('expired','active') then 'active' else status end
  where id = p_listing;
end $$;

-- Admin: e'lonni tasdiqlash (muddat shu paytdan boshlanadi)
create or replace function public.approve_listing(p_listing uuid)
returns void language plpgsql security definer set search_path = public as $$
begin
  if not public.is_admin() then raise exception 'not_admin'; end if;
  update listings set status = 'active', expires_at = now() + make_interval(months => tariff_months)
  where id = p_listing;
end $$;

-- Muddati o'tganlarni "expired" qilish (pg_cron bilan har soatda chaqirish mumkin)
create or replace function public.expire_listings() returns void
language sql security definer set search_path = public as $$
  update listings set status = 'expired' where status = 'active' and expires_at < now();
$$;

-- Suhbat ochish (yoki mavjudini qaytarish)
create or replace function public.open_conversation(p_listing uuid)
returns uuid language plpgsql security definer set search_path = public as $$
declare
  me uuid := auth.uid();
  seller uuid;
  cid uuid;
begin
  if me is null then raise exception 'login_required'; end if;
  select owner_id into seller from listings where id = p_listing;
  if seller is null then raise exception 'not_found'; end if;
  if seller = me then raise exception 'own_listing'; end if;
  if exists (select 1 from blocks where (blocker_id = seller and blocked_id = me) or (blocker_id = me and blocked_id = seller)) then
    raise exception 'blocked';
  end if;
  select id into cid from conversations where listing_id = p_listing and buyer_id = me;
  if cid is null then
    insert into conversations (listing_id, buyer_id, seller_id) values (p_listing, me, seller) returning id into cid;
  end if;
  return cid;
end $$;

-- Suhbatni o'chirish: faqat o'zimdan yoki ikki tomondan
create or replace function public.delete_conversation(p_conv uuid, p_both boolean)
returns void language plpgsql security definer set search_path = public as $$
declare
  me uuid := auth.uid();
  c conversations;
begin
  select * into c from conversations where id = p_conv and (buyer_id = me or seller_id = me);
  if not found then raise exception 'not_found'; end if;
  if p_both then
    delete from conversations where id = p_conv;
  elsif c.buyer_id = me then
    update conversations set buyer_cleared_at = now() where id = p_conv;
  else
    update conversations set seller_cleared_at = now() where id = p_conv;
  end if;
end $$;

-- ---------- Xavfsizlik (RLS) ----------
alter table public.profiles enable row level security;
alter table public.app_settings enable row level security;
alter table public.listings enable row level security;
alter table public.payment_codes enable row level security;
alter table public.likes enable row level security;
alter table public.saves enable row level security;
alter table public.comments enable row level security;
alter table public.reports enable row level security;
alter table public.blocks enable row level security;
alter table public.conversations enable row level security;
alter table public.messages enable row level security;

do $$
declare r record;
begin
  for r in select policyname, tablename from pg_policies where schemaname = 'public' loop
    execute format('drop policy if exists %I on public.%I', r.policyname, r.tablename);
  end loop;
end $$;

create policy "profiles read" on public.profiles for select using (true);
create policy "profiles update own" on public.profiles for update using (id = auth.uid()) with check (id = auth.uid() and is_admin = false and is_banned = false);
create policy "profiles admin" on public.profiles for all using (public.is_admin());

create policy "settings read" on public.app_settings for select using (true);
create policy "settings admin" on public.app_settings for all using (public.is_admin());

create policy "listings read" on public.listings for select
  using ((status = 'active' and expires_at > now()) or owner_id = auth.uid() or public.is_admin());
create policy "listings update own" on public.listings for update using (owner_id = auth.uid() or public.is_admin());

create policy "codes admin" on public.payment_codes for all using (public.is_admin());

create policy "likes read" on public.likes for select using (true);
create policy "likes own" on public.likes for insert with check (user_id = auth.uid());
create policy "likes del" on public.likes for delete using (user_id = auth.uid());

create policy "saves own read" on public.saves for select using (user_id = auth.uid());
create policy "saves own" on public.saves for insert with check (user_id = auth.uid());
create policy "saves del" on public.saves for delete using (user_id = auth.uid());

create policy "comments read" on public.comments for select using (true);
create policy "comments add" on public.comments for insert with check (
  user_id = auth.uid() and not coalesce((select is_banned from public.profiles where id = auth.uid()), false));
create policy "comments del" on public.comments for delete using (user_id = auth.uid() or public.is_admin());

create policy "reports add" on public.reports for insert with check (reporter_id = auth.uid());
create policy "reports admin" on public.reports for select using (public.is_admin());

create policy "blocks own" on public.blocks for all using (blocker_id = auth.uid()) with check (blocker_id = auth.uid());

create policy "conv read" on public.conversations for select using (buyer_id = auth.uid() or seller_id = auth.uid());

create policy "msg read" on public.messages for select using (
  exists (select 1 from public.conversations c where c.id = conversation_id and (c.buyer_id = auth.uid() or c.seller_id = auth.uid())));
create policy "msg send" on public.messages for insert with check (
  sender_id = auth.uid()
  and exists (
    select 1 from public.conversations c
    where c.id = conversation_id and (c.buyer_id = auth.uid() or c.seller_id = auth.uid())
      and not exists (
        select 1 from public.blocks b
        where (b.blocker_id = c.buyer_id and b.blocked_id = c.seller_id) or (b.blocker_id = c.seller_id and b.blocked_id = c.buyer_id))));

-- ---------- Jonli chat (Realtime) ----------
do $$
begin
  alter publication supabase_realtime add table public.messages;
exception when duplicate_object then null;
end $$;

-- ---------- Rasmlar ombori ----------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('listings', 'listings', true, 5242880, array['image/jpeg','image/png','image/webp'])
on conflict (id) do nothing;

drop policy if exists "listing images read" on storage.objects;
drop policy if exists "listing images upload" on storage.objects;
drop policy if exists "listing images delete" on storage.objects;
create policy "listing images read" on storage.objects for select using (bucket_id = 'listings');
create policy "listing images upload" on storage.objects for insert to authenticated
  with check (bucket_id = 'listings' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "listing images delete" on storage.objects for delete to authenticated
  using (bucket_id = 'listings' and (storage.foldername(name))[1] = auth.uid()::text);
