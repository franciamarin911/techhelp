-- =========================================================
-- BLOQUE 1: ESTRUCTURA v2
-- =========================================================

-- 1.1 Usuarios activos / desactivados
alter table public.perfiles
  add column if not exists activo boolean not null default true;

-- 1.2 Categorías administrables
create table public.categorias (
  clave text primary key
    check (clave ~ '^[a-z][a-z0-9_]{1,29}$'),
  nombre text not null
    check (char_length(nombre) between 2 and 40),
  activa boolean not null default true,
  creado_en timestamptz not null default now(),
  constraint categorias_nombre_unico unique (nombre)
);

insert into public.categorias (clave, nombre) values
  ('computadora', 'Computadora'),
  ('proyector',   'Proyector'),
  ('red_wifi',    'Red / Wi-Fi'),
  ('impresora',   'Impresora'),
  ('software',    'Software'),
  ('otro',        'Otro');

-- 1.3 Columnas nuevas en tickets
alter table public.tickets
  add column if not exists aceptado_en timestamptz,
  add column if not exists eliminado_en timestamptz,
  add column if not exists eliminado_por uuid references public.perfiles(id);

-- 1.4 Quitar las reglas viejas de "estado" y "categoria"
--     (sin importar el nombre que Postgres les haya puesto)
do $$
declare
  regla record;
begin
  for regla in
    select conname
    from pg_constraint
    where conrelid = 'public.tickets'::regclass
      and contype = 'c'
      and (pg_get_constraintdef(oid) ilike '%estado%'
           or pg_get_constraintdef(oid) ilike '%categoria%')
  loop
    execute format('alter table public.tickets drop constraint %I', regla.conname);
  end loop;
end $$;

-- 1.5 Reglas nuevas
alter table public.tickets
  add constraint tickets_estado_valido check (
    estado in ('pendiente', 'asignado', 'en_proceso', 'resuelto', 'cancelado')
  );

alter table public.tickets
  add constraint ticket_estado_y_tecnico_coherentes check (
    (estado = 'pendiente' and asignado_a is null)
    or (estado in ('asignado', 'en_proceso', 'resuelto') and asignado_a is not null)
    or estado = 'cancelado'
  );

alter table public.tickets
  add constraint tickets_categoria_fk
  foreign key (categoria) references public.categorias(clave);

create index indice_tickets_eliminado_en on public.tickets (eliminado_en);

-- 1.6 Fotos de las solicitudes (guardan solo la dirección de Cloudinary)
create table public.ticket_fotos (
  id uuid primary key default gen_random_uuid(),
  ticket_id uuid not null references public.tickets(id) on delete cascade,
  url text not null
    check (url ~ '^https://res\.cloudinary\.com/' and char_length(url) <= 500),
  id_publico text not null
    check (char_length(id_publico) between 1 and 200),
  subido_por uuid not null references public.perfiles(id),
  creado_en timestamptz not null default now()
);

create index indice_ticket_fotos_ticket on public.ticket_fotos (ticket_id);
-- =========================================================
-- BLOQUE 2: FUNCIONES Y TRIGGERS
-- =========================================================

-- 2.1 Plazo (en un solo lugar) para que el técnico libere una solicitud
create or replace function public.plazo_liberacion()
returns interval
language sql
immutable
set search_path = ''
as $$
  select interval '30 minutes';
$$;

-- 2.2 El rol solo cuenta si la cuenta está ACTIVA
create or replace function public.obtener_rol_actual()
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select rol from public.perfiles where id = auth.uid() and activo;
$$;

-- 2.3 Reglas de cada rol al actualizar una solicitud
create or replace function public.validar_actualizacion_ticket()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_rol text;
  v_contenido_igual boolean;
begin
  new.actualizado_en := now();

  -- Cambios desde el panel de Supabase (sin sesión de usuario): se permiten.
  if v_uid is null then
    return new;
  end if;

  v_rol := public.obtener_rol_actual();

  if new.id <> old.id
     or new.creado_por <> old.creado_por
     or new.creado_en <> old.creado_en then
    raise exception 'Hay datos protegidos que no se pueden modificar.';
  end if;

  if new.eliminado_en is distinct from old.eliminado_en
     and v_rol is distinct from 'administrador' then
    raise exception 'Solo el administrador puede eliminar o restaurar solicitudes.';
  end if;

  v_contenido_igual := (
    new.titulo = old.titulo
    and new.descripcion = old.descripcion
    and new.categoria = old.categoria
    and new.prioridad = old.prioridad
    and new.ubicacion = old.ubicacion
  );

  -- ---------------- SOLICITANTE ----------------
  if v_rol = 'solicitante' then
    if old.creado_por <> v_uid
       or old.estado <> 'pendiente'
       or old.eliminado_en is not null then
      raise exception 'Solo puedes modificar tus solicitudes pendientes.';
    end if;

    if new.asignado_a is distinct from old.asignado_a then
      raise exception 'No puedes asignar técnicos.';
    end if;

    if new.estado = 'pendiente' then
      return new; -- edición de sus datos
    elsif new.estado = 'cancelado' then
      if not v_contenido_igual then
        raise exception 'Al cancelar no se pueden editar los datos.';
      end if;
      return new;
    end if;

    raise exception 'Cambio de estado no permitido para el solicitante.';
  end if;

  -- ---------------- TÉCNICO ----------------
  if v_rol = 'tecnico' then
    if not v_contenido_igual then
      raise exception 'Los técnicos no pueden editar los datos de la solicitud.';
    end if;

    -- Aceptar una solicitud pendiente sin dueño
    if old.estado = 'pendiente' and old.asignado_a is null
       and new.estado = 'asignado' and new.asignado_a = v_uid then
      new.aceptado_en := now();
      return new;
    end if;

    -- Trabajar sobre sus propios casos
    if old.asignado_a = v_uid then
      -- sin cambios de estado ni de responsable
      if new.estado = old.estado and new.asignado_a = old.asignado_a then
        return new;
      end if;

      -- avanzar en el flujo
      if new.asignado_a = v_uid and (
           (old.estado = 'asignado'   and new.estado = 'en_proceso')
        or (old.estado = 'en_proceso' and new.estado = 'resuelto')
      ) then
        return new;
      end if;

      -- liberar dentro del plazo
      if new.estado = 'pendiente' and new.asignado_a is null
         and old.estado in ('asignado', 'en_proceso') then
        if old.aceptado_en is null
           or now() > old.aceptado_en + public.plazo_liberacion() then
          raise exception 'El plazo para liberar esta solicitud ya terminó.';
        end if;
        new.aceptado_en := null;
        return new;
      end if;
    end if;

    raise exception 'Cambio no permitido para el técnico.';
  end if;

  -- ---------------- ADMINISTRADOR ----------------
  if v_rol = 'administrador' then
    if new.asignado_a is distinct from old.asignado_a then
      if new.asignado_a is not null and not exists (
        select 1 from public.perfiles
        where id = new.asignado_a and rol = 'tecnico' and activo
      ) then
        raise exception 'Solo se puede asignar a un técnico activo.';
      end if;
      -- Si el admin reasigna, el técnico no tiene plazo para liberar.
      new.aceptado_en := null;
    end if;

    if new.eliminado_en is distinct from old.eliminado_en then
      new.eliminado_en := case when new.eliminado_en is null then null else now() end;
      new.eliminado_por := case when new.eliminado_en is null then null else v_uid end;
    end if;

    return new;
  end if;

  raise exception 'No tienes permiso para modificar solicitudes.';
end;
$$;

-- (el trigger "antes_de_actualizar_ticket" de la Etapa 3 ya usa esta función)

-- 2.4 Máximo 3 fotos por solicitud
create or replace function public.limitar_fotos_por_ticket()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if (select count(*) from public.ticket_fotos where ticket_id = new.ticket_id) >= 3 then
    raise exception 'Máximo 3 fotos por solicitud.';
  end if;
  return new;
end;
$$;

revoke all on function public.limitar_fotos_por_ticket() from public, anon, authenticated;

create trigger antes_de_insertar_foto
  before insert on public.ticket_fotos
  for each row execute function public.limitar_fotos_por_ticket();

-- 2.5 Protección de perfiles
create or replace function public.proteger_perfil()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if auth.uid() is null then
    return new; -- cambios desde el panel de Supabase
  end if;

  if new.id <> old.id
     or new.rol <> old.rol
     or new.correo <> old.correo
     or new.creado_en <> old.creado_en then
    raise exception 'El rol y el correo no se pueden modificar desde la app.';
  end if;

  if new.id = auth.uid() and new.activo = false then
    raise exception 'No puedes desactivar tu propia cuenta.';
  end if;

  return new;
end;
$$;

create trigger antes_de_actualizar_perfil
  before update on public.perfiles
  for each row execute function public.proteger_perfil();
  -- =========================================================
-- BLOQUE 3: PERMISOS Y POLÍTICAS (RLS)
-- =========================================================

-- 3.1 Tablas nuevas: sin acceso por defecto, luego solo lo necesario
alter table public.categorias   enable row level security;
alter table public.ticket_fotos enable row level security;

revoke all on public.categorias   from anon, authenticated;
revoke all on public.ticket_fotos from anon, authenticated;

grant select on public.categorias to authenticated;
grant insert (clave, nombre, activa) on public.categorias to authenticated;
grant update (nombre, activa)        on public.categorias to authenticated;

grant select on public.ticket_fotos to authenticated;
grant insert (ticket_id, url, id_publico, subido_por)
  on public.ticket_fotos to authenticated;
grant delete on public.ticket_fotos to authenticated;

-- 3.2 Tickets: nuevos permisos por columna
revoke insert, update on public.tickets from authenticated;

grant insert (titulo, descripcion, categoria, prioridad, ubicacion, creado_por)
  on public.tickets to authenticated;

grant update (titulo, descripcion, categoria, prioridad, ubicacion,
              estado, asignado_a, eliminado_en)
  on public.tickets to authenticated;

-- 3.3 Perfiles: solo nombre y estado activo (el rol y el correo, nunca)
grant update (nombre_completo, activo) on public.perfiles to authenticated;

-- 3.4 Reemplazar las políticas viejas de tickets
drop policy if exists "tickets_solicitante_ve_los_suyos"            on public.tickets;
drop policy if exists "tickets_administrador_ve_todos"              on public.tickets;
drop policy if exists "tickets_tecnico_ve_pendientes_y_los_suyos"   on public.tickets;
drop policy if exists "tickets_solicitante_crea_los_suyos"          on public.tickets;
drop policy if exists "tickets_tecnico_atiende"                     on public.tickets;

-- LECTURA
create policy "tickets_ver_solicitante"
  on public.tickets for select to authenticated
  using (
    (select public.obtener_rol_actual()) = 'solicitante'
    and creado_por = (select auth.uid())
    and eliminado_en is null
  );

create policy "tickets_ver_tecnico"
  on public.tickets for select to authenticated
  using (
    (select public.obtener_rol_actual()) = 'tecnico'
    and eliminado_en is null
    and (
      (estado = 'pendiente' and asignado_a is null)
      or asignado_a = (select auth.uid())
    )
  );

create policy "tickets_ver_administrador"
  on public.tickets for select to authenticated
  using ((select public.obtener_rol_actual()) = 'administrador');

-- CREACIÓN (solo solicitantes, a su nombre)
create policy "tickets_crear_solicitante"
  on public.tickets for insert to authenticated
  with check (
    (select public.obtener_rol_actual()) = 'solicitante'
    and creado_por = (select auth.uid())
  );

-- ACTUALIZACIÓN (el detalle fino lo valida el trigger del Bloque 2)
create policy "tickets_actualizar_solicitante"
  on public.tickets for update to authenticated
  using (
    (select public.obtener_rol_actual()) = 'solicitante'
    and creado_por = (select auth.uid())
    and estado = 'pendiente'
    and eliminado_en is null
  )
  with check (
    (select public.obtener_rol_actual()) = 'solicitante'
    and creado_por = (select auth.uid())
  );

create policy "tickets_actualizar_tecnico"
  on public.tickets for update to authenticated
  using (
    (select public.obtener_rol_actual()) = 'tecnico'
    and eliminado_en is null
    and (
      (estado = 'pendiente' and asignado_a is null)
      or asignado_a = (select auth.uid())
    )
  )
  with check ((select public.obtener_rol_actual()) = 'tecnico');

create policy "tickets_actualizar_administrador"
  on public.tickets for update to authenticated
  using ((select public.obtener_rol_actual()) = 'administrador')
  with check ((select public.obtener_rol_actual()) = 'administrador');

-- (No existe política de DELETE: nadie borra solicitudes desde la app.)

-- 3.5 Perfiles: el administrador puede actualizar nombre y activo
create policy "perfiles_actualizar_administrador"
  on public.perfiles for update to authenticated
  using ((select public.obtener_rol_actual()) = 'administrador')
  with check ((select public.obtener_rol_actual()) = 'administrador');

-- 3.6 Categorías
create policy "categorias_ver_todos"
  on public.categorias for select to authenticated
  using ((select public.obtener_rol_actual()) is not null);

create policy "categorias_crear_administrador"
  on public.categorias for insert to authenticated
  with check ((select public.obtener_rol_actual()) = 'administrador');

create policy "categorias_actualizar_administrador"
  on public.categorias for update to authenticated
  using ((select public.obtener_rol_actual()) = 'administrador')
  with check ((select public.obtener_rol_actual()) = 'administrador');

-- 3.7 Fotos
create policy "fotos_ver_si_se_puede_ver_el_ticket"
  on public.ticket_fotos for select to authenticated
  using (
    exists (
      select 1 from public.tickets t where t.id = ticket_fotos.ticket_id
    )
  );

create policy "fotos_subir_solicitante"
  on public.ticket_fotos for insert to authenticated
  with check (
    (select public.obtener_rol_actual()) = 'solicitante'
    and subido_por = (select auth.uid())
    and exists (
      select 1 from public.tickets t
      where t.id = ticket_fotos.ticket_id
        and t.creado_por = (select auth.uid())
        and t.estado = 'pendiente'
        and t.eliminado_en is null
    )
  );

create policy "fotos_borrar_solicitante"
  on public.ticket_fotos for delete to authenticated
  using (
    (select public.obtener_rol_actual()) = 'solicitante'
    and exists (
      select 1 from public.tickets t
      where t.id = ticket_fotos.ticket_id
        and t.creado_por = (select auth.uid())
        and t.estado = 'pendiente'
        and t.eliminado_en is null
    )
  );

create policy "fotos_borrar_administrador"
  on public.ticket_fotos for delete to authenticated
  using ((select public.obtener_rol_actual()) = 'administrador');
--VERIFICACION FINAL DEL ESQUEMA
select tablename, policyname, cmd
from pg_policies
where schemaname = 'public'
order by tablename, cmd, policyname;