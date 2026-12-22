-- Vidora tables. Run in the Supabase SQL Editor for the YapGuard project.
-- All Vidora-owned objects use the vidora_ prefix to avoid collisions.
create table if not exists public.vidora_profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  username text unique,
  created_at timestamptz not null default now()
);
create table if not exists public.vidora_videos (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  title text not null check (char_length(title) between 1 and 120),
  description text not null default '',
  category text not null default 'Other',
  video_path text not null,
  thumbnail_path text,
  created_at timestamptz not null default now(),
  views bigint not null default 0
);
create table if not exists public.vidora_likes (
  user_id uuid not null references auth.users(id) on delete cascade,
  video_id uuid not null references public.vidora_videos(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key(user_id,video_id)
);
create table if not exists public.vidora_comments (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  video_id uuid not null references public.vidora_videos(id) on delete cascade,
  body text not null check (char_length(body) between 1 and 2000),
  created_at timestamptz not null default now()
);
create table if not exists public.vidora_history (
  user_id uuid not null references auth.users(id) on delete cascade,
  video_id uuid not null references public.vidora_videos(id) on delete cascade,
  watched_at timestamptz not null default now(),
  primary key(user_id,video_id)
);
alter table public.vidora_profiles enable row level security;
alter table public.vidora_videos enable row level security;
alter table public.vidora_likes enable row level security;
alter table public.vidora_comments enable row level security;
alter table public.vidora_history enable row level security;
create policy "Vidora profiles are readable" on public.vidora_profiles for select using (true);
create policy "Users create own Vidora profile" on public.vidora_profiles for insert with check (auth.uid()=id);
create policy "Users update own Vidora profile" on public.vidora_profiles for update using (auth.uid()=id);
create policy "Vidora videos are public" on public.vidora_videos for select using (true);
create policy "Users publish own Vidora videos" on public.vidora_videos for insert with check (auth.uid()=user_id);
create policy "Users edit own Vidora videos" on public.vidora_videos for update using (auth.uid()=user_id);
create policy "Users delete own Vidora videos" on public.vidora_videos for delete using (auth.uid()=user_id);
create policy "Vidora likes are readable" on public.vidora_likes for select using (true);
create policy "Users like as themselves" on public.vidora_likes for insert with check (auth.uid()=user_id);
create policy "Users remove own likes" on public.vidora_likes for delete using (auth.uid()=user_id);
create policy "Vidora comments are readable" on public.vidora_comments for select using (true);
create policy "Users post own comments" on public.vidora_comments for insert with check (auth.uid()=user_id);
create policy "Users delete own comments" on public.vidora_comments for delete using (auth.uid()=user_id);
create policy "Users read own history" on public.vidora_history for select using (auth.uid()=user_id);
create policy "Users write own history" on public.vidora_history for insert with check (auth.uid()=user_id);
create policy "Users update own history" on public.vidora_history for update using (auth.uid()=user_id);
insert into storage.buckets (id,name,public,file_size_limit,allowed_mime_types)
values ('vidora-videos','vidora-videos',true,52428800,array['video/mp4','video/webm','video/ogg'])
on conflict (id) do nothing;
insert into storage.buckets (id,name,public,file_size_limit,allowed_mime_types)
values ('vidora-images','vidora-images',true,5242880,array['image/jpeg','image/png','image/webp'])
on conflict (id) do nothing;
create policy "Vidora public media is readable" on storage.objects for select using (bucket_id in ('vidora-videos','vidora-images'));
create policy "Signed-in users upload Vidora media" on storage.objects for insert to authenticated with check (bucket_id in ('vidora-videos','vidora-images') and (storage.foldername(name))[1]=auth.uid()::text);
create policy "Users update own Vidora media" on storage.objects for update to authenticated using (bucket_id in ('vidora-videos','vidora-images') and (storage.foldername(name))[1]=auth.uid()::text);
create policy "Users delete own Vidora media" on storage.objects for delete to authenticated using (bucket_id in ('vidora-videos','vidora-images') and (storage.foldername(name))[1]=auth.uid()::text);
