-- PULSE MARKET database foundation
-- Review and apply only to a NEW, dedicated Supabase project.
-- Do not run this against the PULSE SOUND STORE project.
-- All writes and sensitive reads are intended to go through trusted Edge Functions
-- using the server-side service role. Never expose the service-role key to the browser.

create extension if not exists pgcrypto;

create table if not exists public.categories (
  id text primary key,
  title text not null,
  sort_order integer not null default 0,
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

create table if not exists public.products (
  id uuid primary key default gen_random_uuid(),
  category_id text not null references public.categories(id) on update cascade on delete restrict,
  slug text not null unique,
  title text not null,
  description text not null default '',
  image_url text,
  price_stars integer not null check (price_stars > 0),
  is_active boolean not null default false,
  delivery_mode text not null default 'manual'
    check (delivery_mode in ('manual', 'automatic')),
  delivery_payload_encrypted text,
  stock_quantity integer check (stock_quantity is null or stock_quantity >= 0),
  sort_order integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint automatic_delivery_payload_required
    check (delivery_mode <> 'automatic' or delivery_payload_encrypted is not null)
);

create index if not exists products_active_category_sort_idx
  on public.products (category_id, sort_order, created_at desc)
  where is_active = true;

create table if not exists public.orders (
  id uuid primary key default gen_random_uuid(),
  order_number bigint generated always as identity unique,
  telegram_user_id bigint not null,
  telegram_username text,
  customer_name text,
  status text not null default 'pending_payment'
    check (status in ('pending_payment', 'paid', 'processing', 'completed', 'cancelled', 'refunded', 'failed')),
  currency text not null default 'XTR' check (currency = 'XTR'),
  total_stars integer not null check (total_stars > 0),
  telegram_invoice_payload text not null unique,
  telegram_payment_charge_id text unique,
  provider_payment_charge_id text,
  paid_at timestamptz,
  completed_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists orders_telegram_user_created_idx
  on public.orders (telegram_user_id, created_at desc);
create index if not exists orders_status_created_idx
  on public.orders (status, created_at);

create table if not exists public.order_items (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.orders(id) on delete cascade,
  product_id uuid references public.products(id) on delete set null,
  product_title_snapshot text not null,
  unit_price_stars integer not null check (unit_price_stars > 0),
  quantity integer not null check (quantity > 0 and quantity <= 100),
  line_total_stars integer not null check (line_total_stars > 0),
  created_at timestamptz not null default now()
);

create index if not exists order_items_order_id_idx on public.order_items (order_id);
create index if not exists order_items_product_id_idx on public.order_items (product_id);

create table if not exists public.payment_events (
  id uuid primary key default gen_random_uuid(),
  order_id uuid references public.orders(id) on delete set null,
  telegram_update_id bigint unique,
  event_type text not null,
  telegram_payment_charge_id text unique,
  payload jsonb not null default '{}'::jsonb,
  received_at timestamptz not null default now()
);

create index if not exists payment_events_order_received_idx
  on public.payment_events (order_id, received_at desc);

create table if not exists public.admin_users (
  telegram_user_id bigint primary key,
  role text not null default 'owner' check (role in ('owner', 'manager', 'support')),
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

-- RLS is enabled on every exposed table. Browser clients receive no write access.
alter table public.categories enable row level security;
alter table public.products enable row level security;
alter table public.orders enable row level security;
alter table public.order_items enable row level security;
alter table public.payment_events enable row level security;
alter table public.admin_users enable row level security;

drop policy if exists "Public can read active categories" on public.categories;
create policy "Public can read active categories"
  on public.categories for select to anon, authenticated
  using (is_active = true);

drop policy if exists "Public can read active products" on public.products;
create policy "Public can read active products"
  on public.products for select to anon, authenticated
  using (
    is_active = true
    and exists (
      select 1 from public.categories c
      where c.id = products.category_id and c.is_active = true
    )
  );

-- Explicit grants are intentionally read-only for the public catalog.
revoke all on public.categories, public.products, public.orders,
  public.order_items, public.payment_events, public.admin_users from anon, authenticated;
grant select on public.categories, public.products to anon, authenticated;

-- Trusted Edge Functions use the server-only service_role key.
grant select, insert, update, delete on public.categories, public.products,
  public.orders, public.order_items, public.payment_events, public.admin_users
  to service_role;
grant usage, select on all sequences in schema public to service_role;

-- No client policies/grants for orders, payment events, or admin records.
-- Edge Functions must validate Telegram initData and enforce admin allowlists
-- before using service-role access. The service-role key is server-only.
