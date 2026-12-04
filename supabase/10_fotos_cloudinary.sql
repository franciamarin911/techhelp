-- =========================================================
-- ETAPA 16: FOTOS (el registro lo hace la Edge Function)
-- =========================================================

-- 1. La app ya NO inserta ni borra fotos directamente.
revoke insert, delete on public.ticket_fotos from authenticated;

drop policy if exists "fotos_subir_solicitante"      on public.ticket_fotos;
drop policy if exists "fotos_borrar_solicitante"     on public.ticket_fotos;
drop policy if exists "fotos_borrar_administrador"   on public.ticket_fotos;

-- 2. Cada foto debe pertenecer al ticket que dice (ruta fija) y no repetirse.
alter table public.ticket_fotos
  add constraint foto_pertenece_al_ticket check (
    id_publico like 'techhelp/tickets/' || ticket_id::text || '/%'
    and position(id_publico in url) > 0
  );

alter table public.ticket_fotos
  add constraint ticket_fotos_id_publico_unico unique (id_publico);



  select policyname, cmd from pg_policies
where schemaname = 'public' and tablename = 'ticket_fotos';