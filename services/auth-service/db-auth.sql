DROP SCHEMA public CASCADE;
CREATE SCHEMA public;

drop extension if exists pg_cron;
create extension if not exists pg_cron;

-- Người dùng
drop table if exists public."users" cascade;
create table if not exists public."users" (
  "id" bigint not null generated always as identity primary key,

  "provider" text not null check("provider" in ('GOOGLE', 'MEZON', 'INTERNAL')) default 'INTERNAL',
  "provider_id" text null unique,

  "username" text not null unique,
  "password_hash" text null,

  "display_name" text null,
  "avatar_url" text null,

  "email" text null,
  "email_verified" boolean not null default false,
  "two_factor_enabled" boolean not null default false,

  "role" text not null check("role" in ('MANAGER', 'STAFF')) default 'STAFF',
  "status" text not null check ("status" in ('ACTIVE', 'INACTIVE')) default 'ACTIVE',

  "joined_at" timestamptz not null default now()
);

-- Xác minh Email
drop table if exists public."email_verifications" cascade;
create table if not exists public."email_verifications" (
  "id" bigint not null generated always as identity primary key,
  "user_id" bigint not null references public."users"("id") on delete cascade,
  "email" text not null,
  "code" varchar(10) not null,
  "expires_at" timestamptz not null,
  "verified" boolean not null default false,
  "created_at" timestamptz not null default now()
);

-- Access token
drop table if exists public."invalidated_access_tokens" cascade;
create table if not exists public."invalidated_access_tokens" (
  "id" bigint not null generated always as identity primary key,
  "jti" text not null unique,
  "expiry_date" timestamptz not null
);
create index "index_invalidated_access_tokens_jti" on public."invalidated_access_tokens"("jti");
create index "index_invalidated_access_tokens_expiry_date" on public."invalidated_access_tokens"("expiry_date");

-- Refresh token
drop table if exists public."refresh_tokens" cascade;
create table if not exists public."refresh_tokens" (
  "id" bigint not null generated always as identity primary key,
  "jti" text not null unique,
  "user_id" bigint null references public."users"("id") on delete cascade,
  "session_id" text null,
  "device_name" text null,
  "user_agent" text null,
  "ip_address" text null,
  "created_at" timestamptz null default now(),
  "last_active_at" timestamptz null default now(),
  "expiry_date" timestamptz not null,
  "revoked" boolean not null default false
);

create index "index_refresh_tokens_jti" on public."refresh_tokens"("jti");
create index "index_refresh_tokens_expiry_date" on public."refresh_tokens"("expiry_date");
create index "index_refresh_tokens_user_id_revoked" on public."refresh_tokens"("user_id", "revoked");

select cron.schedule(
  'delete-expired-access-tokens',
  '0 * * * *', -- mỗi giờ
  $$
    delete from public."invalidated_access_tokens"
    where "expiry_date" < now();
  $$
);
select cron.schedule(
  'delete-expired-refresh-tokens',
  '0 * * * *', -- mỗi giờ
  $$
    delete from public."refresh_tokens"
    where "expiry_date" < now() or "revoked" = true;
  $$
);

-- OAuth2
drop table if exists public."oauth_authorizations" cascade;
create table if not exists public."oauth_authorizations" (
  "code" text not null primary key,
  "origin" text not null,
  "provider" text not null check("provider" in ('GOOGLE', 'MEZON')),
  "access_token" text not null,
  "refresh_token" text not null,
  "expiry_date" timestamptz not null,
  "used" boolean not null default false
);

select cron.schedule(
  'delete-expired-oauth-authorizations',
  '0 * * * *', -- mỗi giờ
  $$
    delete from public."oauth_authorizations"
    where "expiry_date" < now() or "used" = true;
  $$
);