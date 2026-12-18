-- Agrega matrícula del veterinario a historias_clínicas para trazabilidad inalterable.
alter table public.historias_clinicas
  add column if not exists veterinario_matricula text;

comment on column public.historias_clinicas.veterinario_matricula is
  'Matrícula del veterinario autenticado al momento de registrar la atención (snapshot inalterable)';
