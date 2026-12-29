ALTER TABLE public."refresh_tokens"
  ADD COLUMN IF NOT EXISTS "user_id" bigint NULL REFERENCES public."users"("id") ON DELETE CASCADE,
  ADD COLUMN IF NOT EXISTS "session_id" text NULL,
  ADD COLUMN IF NOT EXISTS "device_name" text NULL,
  ADD COLUMN IF NOT EXISTS "user_agent" text NULL,
  ADD COLUMN IF NOT EXISTS "ip_address" text NULL,
  ADD COLUMN IF NOT EXISTS "created_at" timestamptz NULL DEFAULT now(),
  ADD COLUMN IF NOT EXISTS "last_active_at" timestamptz NULL DEFAULT now();

CREATE INDEX IF NOT EXISTS "index_refresh_tokens_user_id_revoked"
  ON public."refresh_tokens"("user_id", "revoked");
