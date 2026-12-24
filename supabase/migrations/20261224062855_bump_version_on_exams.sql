create trigger trg_bump_exams after insert or update or delete on public.exams for each row execute function public.bump_data_version();
