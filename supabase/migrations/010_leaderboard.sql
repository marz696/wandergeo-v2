-- 010: Leaderboard (Mingguan dan Semua waktu)
--
-- Semua waktu : jumlah best_score di user_progress (sama dengan "Total skor"
--               di Profil), jadi tidak butuh data tambahan.
-- Mingguan    : jumlah KENAIKAN skor terbaik sejak awal pekan (Senin 00:00 WIB).
--               Kenaikan dicatat di score_events oleh Edge Function setiap kali
--               best_score sebuah misi bertambah. Mengulang misi tanpa
--               memecahkan skor terbaik tidak menambah poin, jadi tidak bisa
--               di-farm.
--
-- Jalankan sekali di Supabase SQL Editor. Aman diulang.

-- 1. Catatan kenaikan skor ---------------------------------------------------
create table if not exists public.score_events (
  id          bigint generated always as identity primary key,
  user_id     uuid   not null references public.users(id) on delete cascade,
  mission_id  bigint references public.missions(id) on delete set null,
  points      int    not null check (points > 0),
  created_at  timestamptz not null default now()
);

create index if not exists score_events_created_idx
  on public.score_events (created_at desc);
create index if not exists score_events_user_idx
  on public.score_events (user_id, created_at desc);

-- Dikunci seperti tabel data pengguna lain: hanya Edge Function (service role).
alter table public.score_events enable row level security;
revoke all on public.score_events from anon, authenticated;

-- 2. Papan peringkat ----------------------------------------------------------
-- p_period = 'weekly' : poin sejak p_since. Selain itu : total skor terbaik.
-- Hanya pengguna dengan poin > 0 yang masuk. Urutan seri: poin, jumlah negara
-- selesai, lalu yang lebih dulu mendaftar. rank_no selalu unik (tanpa seri).
create or replace function public.leaderboard_board(
  p_period text,
  p_since  timestamptz
)
returns table (
  user_id    uuid,
  username   text,
  full_name  text,
  avatar_url text,
  points     int,
  countries  int,
  rank_no    int
)
language sql
stable
security definer
set search_path = public
as $$
  with pts as (
    select e.user_id as uid, sum(e.points)::int as pts
    from public.score_events e
    where p_period = 'weekly'
      and e.created_at >= p_since
    group by e.user_id
    union all
    select p.user_id as uid, sum(p.best_score)::int as pts
    from public.user_progress p
    where p_period <> 'weekly'
    group by p.user_id
  ),
  cnt as (
    select p.user_id as uid, count(*)::int as n
    from public.user_progress p
    where p.status = 'selesai'
    group by p.user_id
  ),
  ranked as (
    select
      u.id          as user_id,
      u.username    as username,
      u.full_name   as full_name,
      u.avatar_url  as avatar_url,
      t.pts         as points,
      coalesce(c.n, 0) as countries,
      (row_number() over (
        order by t.pts desc, coalesce(c.n, 0) desc, u.created_at asc, u.id asc
      ))::int       as rank_no
    from pts t
    join public.users u on u.id = t.uid
    left join cnt c on c.uid = t.uid
    where t.pts > 0
  )
  select r.user_id, r.username, r.full_name, r.avatar_url,
         r.points, r.countries, r.rank_no
  from ranked r
  order by r.rank_no;
$$;

-- Fungsi ini hanya boleh dipanggil dari Edge Function (service role).
revoke all on function public.leaderboard_board(text, timestamptz)
  from public, anon, authenticated;
grant execute on function public.leaderboard_board(text, timestamptz)
  to service_role;
