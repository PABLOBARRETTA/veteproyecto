-- Agrega el vínculo de la historia clínica con el turno que la originó.
-- La columna es opcional para no romper consultas creadas manualmente.

alter table public.historias_clinicas
  add column if not exists turno_id uuid
  references public.turnos (id) on delete set null;

create index if not exists idx_historias_clinicas_turno_id
  on public.historias_clinicas (turno_id);

comment on column public.historias_clinicas.turno_id is
  'Turno que originó la consulta (opcional)';

comment on column public.historias_clinicas.veterinario_id is
  'UUID del usuario veterinario y/o nombre legacy del veterinario';
