-- =========================================================
-- ETAPA 14: REGISTRO CON CORREO INSTITUCIONAL
-- =========================================================

-- 1. Dominios con permiso de registro (UN solo lugar para cambiarlos)
create or replace function public.dominios_permitidos()
returns text[]
language sql
immutable
set search_path = ''
as $$
  select array['est.univalle.edu']::text[];
$$;

-- 2. ¿El correo es válido y de un dominio permitido?
create or replace function public.correo_institucional_valido(p_correo text)
returns boolean
language sql
immutable
set search_path = ''
as $$
  select lower(coalesce(p_correo, '')) ~ '^[a-z0-9._%+-]+@[a-z0-9.-]+$'
     and split_part(lower(p_correo), '@', 2) = any (public.dominios_permitidos());
$$;

-- 3. Rechazar registros (y cambios de correo) fuera de los dominios permitidos.
--    Las cuentas creadas por el administrador (Etapa 15) llevan una marca
--    en "app_metadata", que el cliente NO puede escribir.
create or replace function public.validar_correo_de_usuario()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if coalesce(new.raw_app_meta_data ->> 'creado_por_admin', '') = 'true' then
    return new;
  end if;

  if tg_op = 'UPDATE' and new.email is not distinct from old.email then
    return new; -- el correo no cambió: no hay nada que validar
  end if;

  if not public.correo_institucional_valido(new.email) then
    raise exception 'Solo se permite el registro con correo institucional (@est.univalle.edu).';
  end if;

  return new;
end;
$$;

create trigger antes_de_crear_usuario
  before insert on auth.users
  for each row execute function public.validar_correo_de_usuario();

create trigger antes_de_cambiar_correo
  before update of email on auth.users
  for each row execute function public.validar_correo_de_usuario();

-- 4. El perfil siempre nace como SOLICITANTE, con el nombre limpio (máx. 80)
create or replace function public.crear_perfil_al_registrar_usuario()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_nombre text;
begin
  v_nombre := left(btrim(coalesce(new.raw_user_meta_data ->> 'nombre_completo', '')), 80);

  if char_length(v_nombre) < 2 then
    v_nombre := left(split_part(new.email, '@', 1), 80);
  end if;

  insert into public.perfiles (id, nombre_completo, correo)
  values (new.id, v_nombre, lower(new.email));

  return new;
end;
$$;
