
-- Phase 3: Server-side AI request quota.

BEGIN;

CREATE TABLE public.notebook_ai_daily_usage (
    usage_day date PRIMARY KEY,
    request_count integer NOT NULL DEFAULT 0
        CHECK (request_count >= 0)
);

ALTER TABLE public.notebook_ai_daily_usage
ENABLE ROW LEVEL SECURITY;

REVOKE ALL ON TABLE public.notebook_ai_daily_usage
FROM PUBLIC, anon, authenticated;

GRANT SELECT, INSERT, UPDATE
ON TABLE public.notebook_ai_daily_usage
TO service_role;

-- Atomically reserve one AI request.
CREATE FUNCTION public.reserve_notebook_ai_request()
RETURNS boolean
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = ''
AS $$
DECLARE
    used_count integer;
BEGIN
    INSERT INTO public.notebook_ai_daily_usage AS q
        (usage_day, request_count)
    VALUES
        ((now() AT TIME ZONE 'UTC')::date, 1)

    ON CONFLICT (usage_day)
    DO UPDATE
        SET request_count = q.request_count + 1
        WHERE q.request_count < 10

    RETURNING request_count INTO used_count;

    RETURN used_count IS NOT NULL;
END;
$$;

REVOKE ALL
ON FUNCTION public.reserve_notebook_ai_request()
FROM PUBLIC, anon, authenticated;

GRANT EXECUTE
ON FUNCTION public.reserve_notebook_ai_request()
TO service_role;

COMMIT;
