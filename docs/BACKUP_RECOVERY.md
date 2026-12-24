# Backup and recovery

## Current risk

The Supabase organization is on the Free plan. Free projects do not get
automatic daily database backups or point-in-time recovery, and Supabase
database backups never include Storage file contents. Until the plan changes,
our own exports are the backup.

## What is backed up where

- `supabase/baseline.sql` in this repo: public schema snapshot (tables,
  constraints, indexes, functions, triggers, RLS policies, grants, view,
  storage bucket configuration). No student data, no secrets.
- `supabase/migrations/`: every database change applied since 2026-12-24.
- Private data exports (JSON per table plus a storage manifest with hashes)
  are kept outside this public repository because they contain student
  profile and progress data. Never commit them here.
- Lecture PDFs live in the `lectures-bucket` storage bucket. Keep the
  original PDFs outside Supabase as well; a database restore does not bring
  storage files back.

## Restore outline (fresh Supabase project)

1. Create a new Supabase project and note its URL and publishable key.
2. Run `supabase/baseline.sql` in the SQL editor.
3. Recreate the auth trigger noted at the end of the baseline.
4. Restore private table exports in dependency order: subjects, profiles
   (after auth users exist), lectures, mcqs, flashcards, exams, comments,
   reactions, student_progress, wrong_answers, link_reports, app_meta.
   Auth users and passwords cannot be restored from these exports; students
   may need to sign up again or reset passwords, and profile rows must be
   matched to the new auth user ids.
5. Re-upload lecture PDFs to `lectures-bucket` and confirm `pdf_url` values
   point at the new project.
6. Update the Supabase URL/key in `index.html`, then verify as anon, student,
   leader, and super admin before announcing the move.

## Routine

- Export private data regularly and before every risky migration.
- Refresh `supabase/baseline.sql` after schema changes.
- Test a restore into a throwaway project before trusting the backup.
- Consider Supabase Pro for daily backups if losing a day of student
  progress becomes unacceptable; keep private exports either way.
