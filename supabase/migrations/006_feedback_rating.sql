
alter table public.feedbacks
  add column if not exists rating smallint
    check (rating between 1 and 5);

alter table public.feedbacks
  add column if not exists tags text[] not null default '{}';

alter table public.feedbacks
  alter column impression drop not null;

-- Daftar "semua kesan" diurutkan terbaru / rating tertinggi.
create index if not exists feedbacks_created_idx on public.feedbacks (created_at desc);
create index if not exists feedbacks_rating_idx  on public.feedbacks (rating desc nulls last);