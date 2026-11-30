begin;
set local role authenticated;
select set_config('request.jwt.claims',
  json_build_object('sub', 'UUID_DE_ANA', 'role', 'authenticated')::text, true);

update public.tickets set titulo = 'Título corregido por Ana'
where id = (select id from public.tickets where estado = 'pendiente' limit 1)
returning id, titulo, estado;

rollback;

begin;
set local role authenticated;
select set_config('request.jwt.claims',
  json_build_object('sub', 'UUID_DE_ANA', 'role', 'authenticated')::text, true);

update public.tickets set estado = 'cancelado'
where id = (select id from public.tickets where estado = 'pendiente' limit 1)
returning id, estado;

rollback;

begin;
set local role authenticated;
select set_config('request.jwt.claims',
  json_build_object('sub', 'UUID_DE_ANA', 'role', 'authenticated')::text, true);

update public.tickets set estado = 'resuelto'
where id = (select id from public.tickets where estado = 'pendiente' limit 1);

rollback;

begin;
set local role authenticated;
select set_config('request.jwt.claims',
  json_build_object('sub', 'UUID_DE_ANA', 'role', 'authenticated')::text, true);

update public.tickets set eliminado_en = now()
where id = (select id from public.tickets where estado = 'pendiente' limit 1);

rollback;

begin;
set local role authenticated;
select set_config('request.jwt.claims',
  json_build_object('sub', 'UUID_DE_CARLOS', 'role', 'authenticated')::text, true);

update public.tickets
set estado = 'asignado', asignado_a = 'UUID_DE_CARLOS'
where id = (select id from public.tickets
            where estado = 'pendiente' and asignado_a is null limit 1)
returning id, estado, asignado_a, aceptado_en;

rollback;

begin;
set local role authenticated;
select set_config('request.jwt.claims',
  json_build_object('sub', 'UUID_DE_CARLOS', 'role', 'authenticated')::text, true);

update public.tickets
set estado = 'asignado', asignado_a = 'UUID_DE_CARLOS'
where id = (select id from public.tickets
            where estado = 'pendiente' and asignado_a is null limit 1);

update public.tickets
set estado = 'pendiente', asignado_a = null
where asignado_a = 'UUID_DE_CARLOS' and estado = 'asignado'
  and aceptado_en > now() - interval '5 minutes'
returning id, estado, asignado_a, aceptado_en;

rollback;

begin;
-- Preparación como administrador de base de datos (sin sesión de usuario)
update public.tickets
set estado = 'asignado', asignado_a = 'UUID_DE_CARLOS',
    aceptado_en = now() - interval '2 hours'
where id = (select id from public.tickets
            where estado = 'pendiente' and asignado_a is null limit 1);

set local role authenticated;
select set_config('request.jwt.claims',
  json_build_object('sub', 'UUID_DE_CARLOS', 'role', 'authenticated')::text, true);

update public.tickets
set estado = 'pendiente', asignado_a = null
where asignado_a = 'UUID_DE_CARLOS' and estado = 'asignado';

rollback;

begin;
set local role authenticated;
select set_config('request.jwt.claims',
  json_build_object('sub', 'UUID_DE_CARLOS', 'role', 'authenticated')::text, true);

update public.tickets set titulo = 'Título cambiado por técnico'
where estado = 'pendiente' and asignado_a is null;

rollback;

begin;
set local role authenticated;
select set_config('request.jwt.claims',
  json_build_object('sub', 'UUID_DE_MARIA', 'role', 'authenticated')::text, true);

update public.tickets
set estado = 'asignado', asignado_a = 'UUID_DE_ANA'
where id = (select id from public.tickets where estado = 'pendiente' limit 1);

rollback;

begin;
set local role authenticated;
select set_config('request.jwt.claims',
  json_build_object('sub', 'UUID_DE_MARIA', 'role', 'authenticated')::text, true);

update public.tickets set eliminado_en = now()
where id = (select id from public.tickets
            where creado_por = 'UUID_DE_ANA' and estado = 'pendiente' limit 1)
returning id, eliminado_en, eliminado_por;

-- Ahora, como Ana, ya no debe ver esa solicitud:
select set_config('request.jwt.claims',
  json_build_object('sub', 'UUID_DE_ANA', 'role', 'authenticated')::text, true);

select count(*) as pendientes_visibles_para_ana
from public.tickets where estado = 'pendiente';

rollback;

begin;
set local role authenticated;
select set_config('request.jwt.claims',
  json_build_object('sub', 'UUID_DE_ANA', 'role', 'authenticated')::text, true);

insert into public.ticket_fotos (ticket_id, url, id_publico, subido_por)
values (
  (select id from public.tickets where estado = 'pendiente' limit 1),
  'https://res.cloudinary.com/demo/image/upload/ejemplo.jpg',
  'ejemplo', 'UUID_DE_ANA'
) returning id;

rollback;

begin;
set local role authenticated;
select set_config('request.jwt.claims',
  json_build_object('sub', 'UUID_DE_ANA', 'role', 'authenticated')::text, true);

insert into public.ticket_fotos (ticket_id, url, id_publico, subido_por)
values (
  (select id from public.tickets where estado = 'pendiente' limit 1),
  'https://sitio-malicioso.example.com/foto.jpg', 'x', 'UUID_DE_ANA'
);

rollback;

begin;
set local role authenticated;
select set_config('request.jwt.claims',
  json_build_object('sub', 'UUID_DE_LUIS', 'role', 'authenticated')::text, true);

insert into public.ticket_fotos (ticket_id, url, id_publico, subido_por)
values (
  (select id from public.tickets where creado_por = 'UUID_DE_ANA' limit 1),
  'https://res.cloudinary.com/demo/image/upload/x.jpg', 'x', 'UUID_DE_LUIS'
);

rollback;

begin;
-- Preparación: 3 fotos ya guardadas (como administrador de base de datos)
insert into public.ticket_fotos (ticket_id, url, id_publico, subido_por)
select t.id, 'https://res.cloudinary.com/demo/image/upload/' || n || '.jpg', 'f' || n, t.creado_por
from (select id, creado_por from public.tickets
      where creado_por = 'UUID_DE_ANA' and estado = 'pendiente' limit 1) t,
     generate_series(1, 3) as n;

set local role authenticated;
select set_config('request.jwt.claims',
  json_build_object('sub', 'UUID_DE_ANA', 'role', 'authenticated')::text, true);

insert into public.ticket_fotos (ticket_id, url, id_publico, subido_por)
values (
  (select id from public.tickets where estado = 'pendiente' limit 1),
  'https://res.cloudinary.com/demo/image/upload/cuarta.jpg', 'cuarta', 'UUID_DE_ANA'
);

rollback;

begin;
update public.perfiles set activo = false where id = 'UUID_DE_LUIS';

set local role authenticated;
select set_config('request.jwt.claims',
  json_build_object('sub', 'UUID_DE_LUIS', 'role', 'authenticated')::text, true);

select count(*) as tickets_visibles_para_luis from public.tickets;

insert into public.tickets (titulo, descripcion, categoria, prioridad, ubicacion, creado_por)
values ('Ticket de desactivado', 'No debería poder crear nada', 'otro', 'baja', 'Aula 1', 'UUID_DE_LUIS');

rollback;

begin;
set local role authenticated;
select set_config('request.jwt.claims',
  json_build_object('sub', 'UUID_DE_MARIA', 'role', 'authenticated')::text, true);

update public.perfiles set activo = false where id = 'UUID_DE_MARIA';

rollback;

begin;
set local role authenticated;
select set_config('request.jwt.claims',
  json_build_object('sub', 'UUID_DE_MARIA', 'role', 'authenticated')::text, true);

update public.perfiles set rol = 'solicitante' where id = 'UUID_DE_CARLOS';

rollback;

begin;
set local role authenticated;
select set_config('request.jwt.claims',
  json_build_object('sub', 'UUID_DE_ANA', 'role', 'authenticated')::text, true);

insert into public.categorias (clave, nombre) values ('redes_nuevas', 'Redes nuevas');

rollback;

begin;
set local role authenticated;
select set_config('request.jwt.claims',
  json_build_object('sub', 'UUID_DE_MARIA', 'role', 'authenticated')::text, true);

delete from public.tickets;

rollback;

begin;
set local role authenticated;
select set_config('request.jwt.claims',
  json_build_object('sub', 'UUID_DE_MARIA', 'role', 'authenticated')::text, true);

delete from public.tickets;

rollback;