# Med 24-29 infrastructure

Infrastructure comes before design. The goal is a platform that stays correct,
fast, and recoverable as content and students grow, without changing what
students see unless a change is intentional.

## Current shape

- Static Arabic RTL app in `index.html`, hosted on GitHub Pages.
- Supabase Postgres for subjects, lectures/files, MCQs, flashcards, profiles,
  progress, wrong answers, comments, reactions, exams, and link reports.
- Supabase Storage bucket `lectures-bucket` for lecture PDFs. Reads are public;
  uploads are leader/super-admin only, PDF only, 50 MB maximum.
- Row level security is enabled on every public table. Students can read public
  content and only their own profile/progress/wrong answers. Leaders and the
  super admin manage content.
- Database changes are recorded as migrations in `supabase/migrations/`.
  Apply new database changes as migrations and commit the same SQL here.

## Rules for safe changes

1. Inspect code, live behavior, and intended design together before calling
   something a bug. A quiz linked to a lecture intentionally appears with that
   lecture and in the exam views.
2. Test database changes in a rolled-back transaction first, simulating anon,
   student, leader, and super-admin roles.
3. Apply one migration at a time, then verify counts and access again.
4. Never run `supabase_upgrades.sql` blindly; parts of it do not match the
   current schema.
5. Keep secrets out of GitHub and chat. The publishable Supabase key in the
   client is not a secret; RLS and storage policies are the security boundary.

## Next infrastructure work

- Keep `supabase/baseline.sql` refreshed after schema changes (see `docs/BACKUP_RECOVERY.md`).
- Add chapters inside subjects with a migration and backward-compatible reads.
- Split the single HTML file into modules without changing behavior.
- Load MCQs and flashcards by subject/chapter instead of all at once.
- Add password recovery and leader edit/reorder tools.
- Clean up unreferenced storage objects only after confirming they are not
  linked from deleted lectures that may be restored.
- Add backup/restore drills and uptime/error monitoring.
