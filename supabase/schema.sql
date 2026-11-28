-- Global Modern Art Gallery: initial Supabase schema
-- Apply in the Supabase SQL editor or through the Supabase CLI.
create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text,
  avatar_url text,
  role text not null default 'customer' check (role in ('customer','artist','admin')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.artists (
  id uuid primary key default gen_random_uuid(),
  user_id uuid unique references public.profiles(id) on delete set null,
  name text not null,
  slug text not null unique,
  bio text,
  country text,
  website_url text,
  instagram_url text,
  portrait_url text,
  is_featured boolean not null default false,
  status text not null default 'pending' check (status in ('pending','approved','suspended')),
  created_at timestamptz not null default now()
);

create table if not exists public.artworks (
  id uuid primary key default gen_random_uuid(),
  artist_id uuid not null references public.artists(id) on delete restrict,
  title text not null,
  slug text not null unique,
  description text,
  category text not null,
  medium text,
  materials text,
  year_created integer,
  width_cm numeric(8,2),
  height_cm numeric(8,2),
  price numeric(12,2) not null check (price >= 0),
  currency char(3) not null default 'USD',
  image_urls text[] not null default '{}',
  inventory integer not null default 1 check (inventory >= 0),
  is_original boolean not null default true,
  status text not null default 'draft' check (status in ('draft','pending','published','sold','archived')),
  featured boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.orders (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete restrict,
  order_number text not null unique default ('GMA-' || upper(substr(encode(gen_random_bytes(6),'hex'),1,12))),
  status text not null default 'pending' check (status in ('pending','paid','processing','shipped','delivered','cancelled','refunded')),
  currency char(3) not null default 'USD',
  subtotal numeric(12,2) not null default 0,
  shipping_total numeric(12,2) not null default 0,
  tax_total numeric(12,2) not null default 0,
  grand_total numeric(12,2) not null default 0,
  shipping_address jsonb,
  payment_provider text,
  payment_reference text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.order_items (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.orders(id) on delete cascade,
  artwork_id uuid references public.artworks(id) on delete set null,
  title_snapshot text not null,
  artist_snapshot text,
  unit_price numeric(12,2) not null check (unit_price >= 0),
  quantity integer not null default 1 check (quantity > 0),
  created_at timestamptz not null default now()
);

create table if not exists public.certificates (
  id uuid primary key default gen_random_uuid(),
  artwork_id uuid references public.artworks(id) on delete set null,
  order_item_id uuid unique references public.order_items(id) on delete set null,
  certificate_number text not null unique,
  artist_name text not null,
  artwork_title text not null,
  issue_date date not null default current_date,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create table if not exists public.exhibitions (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  slug text not null unique,
  description text,
  cover_image_url text,
  starts_at timestamptz,
  ends_at timestamptz,
  status text not null default 'draft' check (status in ('draft','published','archived')),
  created_at timestamptz not null default now()
);

create table if not exists public.exhibition_artworks (
  exhibition_id uuid not null references public.exhibitions(id) on delete cascade,
  artwork_id uuid not null references public.artworks(id) on delete cascade,
  sort_order integer not null default 0,
  primary key (exhibition_id, artwork_id)
);

create table if not exists public.newsletter_subscribers (
  id uuid primary key default gen_random_uuid(),
  email text not null unique,
  locale text not null default 'en',
  confirmed_at timestamptz,
  created_at timestamptz not null default now()
);

create index if not exists artworks_public_listing_idx on public.artworks(status, featured, created_at desc);
create index if not exists artworks_category_idx on public.artworks(category);
create index if not exists orders_user_created_idx on public.orders(user_id, created_at desc);
create index if not exists artists_status_idx on public.artists(status, is_featured);

-- Role helpers are SECURITY DEFINER to avoid recursive profile RLS checks.
create or replace function public.current_profile_role()
returns text language sql stable security definer set search_path = public
as $$ select role from public.profiles where id = auth.uid() $$;

create or replace function public.is_admin()
returns boolean language sql stable security definer set search_path = public
as $$ select coalesce(public.current_profile_role() = 'admin', false) $$;

create or replace function public.current_artist_status(artist_row_id uuid)
returns text language sql stable security definer set search_path = public
as $ select status from public.artists where id = artist_row_id and user_id = auth.uid() $;

create or replace function public.current_artwork_status(artwork_row_id uuid)
returns text language sql stable security definer set search_path = public
as $ select w.status from public.artworks w join public.artists a on a.id = w.artist_id where w.id = artwork_row_id and a.user_id = auth.uid() $;

revoke all on function public.current_artist_status(uuid) from public, anon;\ngrant execute on function public.current_artist_status(uuid) to authenticated, service_role;\nrevoke all on function public.current_artwork_status(uuid) from public, anon;\ngrant execute on function public.current_artwork_status(uuid) to authenticated, service_role;\n\ncreate or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public
as $$
begin
  insert into public.profiles (id, display_name)
  values (new.id, coalesce(new.raw_user_meta_data->>'full_name', new.raw_user_meta_data->>'name'));
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users
for each row execute procedure public.handle_new_user();

alter table public.profiles enable row level security;
alter table public.artists enable row level security;
alter table public.artworks enable row level security;
alter table public.orders enable row level security;
alter table public.order_items enable row level security;
alter table public.certificates enable row level security;
alter table public.exhibitions enable row level security;
alter table public.exhibition_artworks enable row level security;
alter table public.newsletter_subscribers enable row level security;

drop policy if exists "Profiles are readable by owner and admins" on public.profiles;
create policy "Profiles are readable by owner and admins" on public.profiles for select
using (id = auth.uid() or public.is_admin());
drop policy if exists "Users can update their own non-role profile" on public.profiles;
create policy "Users can update their own non-role profile" on public.profiles for update
using (id = auth.uid() or public.is_admin())
with check ((id = auth.uid() and role = public.current_profile_role()) or public.is_admin());

drop policy if exists "Approved artists are public" on public.artists;
create policy "Approved artists are public" on public.artists for select
using (status = 'approved' or user_id = auth.uid() or public.is_admin());
drop policy if exists "Artist owners can create profile" on public.artists;
create policy "Artist owners can create profile" on public.artists for insert
with check ((user_id = auth.uid() and status = 'pending') or public.is_admin());
drop policy if exists "Artist owners and admins can update artists" on public.artists;
create policy "Artist owners and admins can update artists" on public.artists for update
using (user_id = auth.uid() or public.is_admin())
with check ((user_id = auth.uid() and status = public.current_artist_status(id)) or public.is_admin());

drop policy if exists "Published artworks are public" on public.artworks;
create policy "Published artworks are public" on public.artworks for select
using (status = 'published' or public.is_admin() or exists (select 1 from public.artists a where a.id = artist_id and a.user_id = auth.uid()));
drop policy if exists "Artist owners can create artworks" on public.artworks;
create policy "Artist owners can create artworks" on public.artworks for insert
with check ((status in ('draft','pending') and not featured and exists (select 1 from public.artists a where a.id = artist_id and a.user_id = auth.uid() and a.status = 'approved')) or public.is_admin());
drop policy if exists "Artist owners can update artworks" on public.artworks;
create policy "Artist owners can update artworks" on public.artworks for update
using (public.is_admin() or exists (select 1 from public.artists a where a.id = artist_id and a.user_id = auth.uid()))
with check (public.is_admin() or (status = public.current_artwork_status(id) and exists (select 1 from public.artists a where a.id = artist_id and a.user_id = auth.uid())));

drop policy if exists "Customers read own orders" on public.orders;
create policy "Customers read own orders" on public.orders for select using (user_id = auth.uid() or public.is_admin());
-- Order creation and order-item pricing are server-only. A trusted checkout Route Handler
-- must verify the payment provider and create records with the server-side service role.
drop policy if exists "Customers create own pending orders" on public.orders;
drop policy if exists "Admins manage orders" on public.orders;
create policy "Admins manage orders" on public.orders for update using (public.is_admin()) with check (public.is_admin());

drop policy if exists "Customers read own order items" on public.order_items;
create policy "Customers read own order items" on public.order_items for select
using (public.is_admin() or exists (select 1 from public.orders o where o.id = order_id and o.user_id = auth.uid()));
drop policy if exists "Customers add items to own pending orders" on public.order_items;

drop policy if exists "Certificates are publicly verifiable" on public.certificates;
create policy "Certificates are publicly verifiable" on public.certificates for select using (true);
drop policy if exists "Admins manage certificates" on public.certificates;
create policy "Admins manage certificates" on public.certificates for all using (public.is_admin()) with check (public.is_admin());

drop policy if exists "Published exhibitions are public" on public.exhibitions;
create policy "Published exhibitions are public" on public.exhibitions for select using (status = 'published' or public.is_admin());
drop policy if exists "Admins manage exhibitions" on public.exhibitions;
create policy "Admins manage exhibitions" on public.exhibitions for all using (public.is_admin()) with check (public.is_admin());

drop policy if exists "Exhibition artworks follow exhibition visibility" on public.exhibition_artworks;
create policy "Exhibition artworks follow exhibition visibility" on public.exhibition_artworks for select
using (exists (select 1 from public.exhibitions e where e.id = exhibition_id and (e.status = 'published' or public.is_admin())));
drop policy if exists "Admins manage exhibition artworks" on public.exhibition_artworks;
create policy "Admins manage exhibition artworks" on public.exhibition_artworks for all using (public.is_admin()) with check (public.is_admin());

drop policy if exists "Anyone can subscribe to newsletter" on public.newsletter_subscribers;
create policy "Anyone can subscribe to newsletter" on public.newsletter_subscribers for insert with check (length(email) <= 320);
drop policy if exists "Admins manage newsletter subscribers" on public.newsletter_subscribers;
create policy "Admins manage newsletter subscribers" on public.newsletter_subscribers for select using (public.is_admin());

-- Public artwork images; writes are restricted to admins and artist-owned folders.
insert into storage.buckets (id, name, public) values ('artworks', 'artworks', true)
on conflict (id) do nothing;
drop policy if exists "Public can view artwork images" on storage.objects;
create policy "Public can view artwork images" on storage.objects for select using (bucket_id = 'artworks');
drop policy if exists "Artists upload to their own folder" on storage.objects;
create policy "Artists upload to their own folder" on storage.objects for insert
with check (bucket_id = 'artworks' and (public.is_admin() or (public.current_profile_role() = 'artist' and auth.uid()::text = (storage.foldername(name))[1])));
drop policy if exists "Artists update their own images" on storage.objects;
create policy "Artists update their own images" on storage.objects for update
using (bucket_id = 'artworks' and (public.is_admin() or (public.current_profile_role() = 'artist' and auth.uid()::text = (storage.foldername(name))[1])))
with check (bucket_id = 'artworks' and (public.is_admin() or (public.current_profile_role() = 'artist' and auth.uid()::text = (storage.foldername(name))[1])));
