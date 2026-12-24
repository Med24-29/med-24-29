create trigger trg_bump_mcqs after insert or update or delete on public.mcqs for each row execute function public.bump_data_version();
create trigger trg_bump_flashcards after insert or update or delete on public.flashcards for each row execute function public.bump_data_version();
