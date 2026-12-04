begin;
update public.categorias set activa = false where clave = 'otro';

set local role authenticated;
select set_config('request.jwt.claims',
  json_build_object('sub', 'UUID_DE_ANA', 'role', 'authenticated')::text, true);

insert into public.tickets (titulo, descripcion, categoria, prioridad, ubicacion, creado_por)
values ('Prueba categoria', 'Categoria desactivada de prueba', 'otro', 'baja', 'Aula 1', 'UUID_DE_ANA');
rollback;


begin;
set local role authenticated;
select set_config('request.jwt.claims',
  json_build_object('sub', 'UUID_DE_MARIA', 'role', 'authenticated')::text, true);

update public.tickets
set estado = 'asignado', asignado_a = 'UUID_DE_CARLOS'
where id = (select id from public.tickets where estado = 'pendiente' limit 1)
returning id, estado, asignado_a, aceptado_en;
rollback;


begin;
set local role authenticated;
select set_config('request.jwt.claims',
  json_build_object('sub', 'UUID_DE_MARIA', 'role', 'authenticated')::text, true);

update public.tickets set estado = 'resuelto'
where id = (select id from public.tickets where estado = 'pendiente' limit 1);
rollback;


begin;
update public.tickets
set estado = 'asignado', asignado_a = 'UUID_DE_CARLOS'
where id = (select id from public.tickets
            where creado_por = 'UUID_DE_ANA' and estado = 'pendiente' limit 1);

set local role authenticated;
select set_config('request.jwt.claims',
  json_build_object('sub', 'UUID_DE_ANA', 'role', 'authenticated')::text, true);

update public.tickets set titulo = 'Cambio no permitido'
where creado_por = 'UUID_DE_ANA' and estado = 'asignado'
returning id;
rollback;


begin;
set local role authenticated;
select set_config('request.jwt.claims',
  json_build_object('sub', 'UUID_DE_MARIA', 'role', 'authenticated')::text, true);

update public.tickets set eliminado_en = now()
where id = (select id from public.tickets where estado = 'pendiente' limit 1)
returning id, eliminado_en, eliminado_por;

update public.tickets set eliminado_en = null
where eliminado_en is not null
returning id, eliminado_en, eliminado_por;
rollback;
