--1
begin;
set local role authenticated;
select set_config('request.jwt.claims',
  json_build_object('sub', 'UUID_DE_LUIS', 'role', 'authenticated')::text, true);

select count(*) as tickets_de_ana_visibles_para_luis
from public.tickets
where creado_por = 'UUID_DE_ANA';

rollback;
--2
begin;
set local role authenticated;
select set_config('request.jwt.claims',
  json_build_object('sub', 'UUID_DE_LUIS', 'role', 'authenticated')::text, true);

insert into public.tickets (titulo, descripcion, categoria, prioridad, ubicacion, creado_por)
values ('Ticket falso', 'Intento de suplantación', 'otro', 'baja', 'Aula 1', 'UUID_DE_ANA');

rollback;
--3
begin;
set local role authenticated;
select set_config('request.jwt.claims',
  json_build_object('sub', 'UUID_DE_ANA', 'role', 'authenticated')::text, true);

insert into public.tickets (titulo, descripcion, categoria, prioridad, ubicacion, creado_por, estado)
values ('Ticket trampa', 'Intento de fijar el estado', 'otro', 'baja', 'Aula 1', 'UUID_DE_ANA', 'resuelto');

rollback;
--4
begin;
set local role authenticated;
select set_config('request.jwt.claims',
  json_build_object('sub', 'UUID_DE_ANA', 'role', 'authenticated')::text, true);

update public.tickets
set asignado_a = 'UUID_DE_ANA', estado = 'asignado'
where creado_por = 'UUID_DE_ANA';

rollback;
--5
begin;
set local role authenticated;
select set_config('request.jwt.claims',
  json_build_object('sub', 'UUID_DE_CARLOS', 'role', 'authenticated')::text, true);

update public.tickets
set asignado_a = 'UUID_DE_ANA', estado = 'asignado'
where estado = 'pendiente';

rollback;
--6
begin;
set local role authenticated;
select set_config('request.jwt.claims',
  json_build_object('sub', 'UUID_DE_CARLOS', 'role', 'authenticated')::text, true);

update public.tickets
set estado = 'en_proceso'
where estado = 'resuelto' and asignado_a = 'UUID_DE_CARLOS';

rollback;
--7
begin;
set local role authenticated;
select set_config('request.jwt.claims',
  json_build_object('sub', 'UUID_DE_CARLOS', 'role', 'authenticated')::text, true);

insert into public.tickets (titulo, descripcion, categoria, prioridad, ubicacion, creado_por)
values ('Ticket del técnico', 'Un técnico no debería poder crear', 'otro', 'baja', 'Aula 1', 'UUID_DE_CARLOS');

rollback;
--8
begin;
set local role anon;

select * from public.tickets;

rollback;