-- =========================================================
-- ETAPA 15: PRIVACIDAD DE PERFILES (mínimo privilegio)
-- =========================================================

-- Antes: cualquier técnico podía leer todos los perfiles (con correos).
drop policy if exists "perfiles_ver_todos_si_es_personal" on public.perfiles;

-- El administrador ve a todos.
create policy "perfiles_ver_administrador"
  on public.perfiles for select to authenticated
  using ((select public.obtener_rol_actual()) = 'administrador');

-- El técnico solo ve a quienes crearon solicitudes que él puede ver.
create policy "perfiles_ver_solicitantes_de_mis_casos"
  on public.perfiles for select to authenticated
  using (
    (select public.obtener_rol_actual()) = 'tecnico'
    and exists (
      select 1 from public.tickets t
      where t.creado_por = perfiles.id
        and t.eliminado_en is null
        and (
          (t.estado = 'pendiente' and t.asignado_a is null)
          or t.asignado_a = (select auth.uid())
        )
    )
  );


  select policyname, cmd
from pg_policies
where schemaname = 'public' and tablename = 'perfiles'
order by cmd, policyname;