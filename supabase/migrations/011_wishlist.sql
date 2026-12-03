-- 011: Wishlist & Catatan Negara Favorit
-- Menyimpan daftar negara favorit pengguna beserta catatan perjalanan pribadi.
-- Akses dikunci lewat Edge Function (service role), konsisten dengan tabel
-- data pengguna lainnya.

create table if not exists public.user_wishlist (
  user_id      uuid not null references public.users(id) on delete cascade,
  country_code text not null references public.countries(code) on delete cascade,
  note         text not null default '',
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now(),
  primary key (user_id, country_code)
);

create index if not exists user_wishlist_user_idx
  on public.user_wishlist (user_id, updated_at desc);

alter table public.user_wishlist enable row level security;
revoke all on public.user_wishlist from anon, authenticated;
