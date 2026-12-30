-- Least-privilege cleanup: progress is personal data and the client only
-- reads it for the signed-in user. RLS already blocks anon rows; remove the
-- unused table-level SELECT grant as a second layer.
revoke select on public.student_progress from anon;
