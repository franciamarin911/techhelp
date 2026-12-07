begin;
set local role authenticated;
select set_config('request.jwt.claims',
  json_build_object('sub', 'UUID_DE_ANA', 'role', 'authenticated')::text, true);

insert into public.ticket_fotos (ticket_id, url, id_publico, subido_por)
values ((select id from public.tickets where creado_por = 'UUID_DE_ANA' limit 1),
        'https://res.cloudinary.com/demo/image/upload/x.jpg', 'x', 'UUID_DE_ANA');
rollback;



begin;
set local role authenticated;
select set_config('request.jwt.claims',
  json_build_object('sub', 'UUID_DE_ANA', 'role', 'authenticated')::text, true);
delete from public.ticket_fotos;
rollback;



begin;
insert into public.ticket_fotos (ticket_id, url, id_publico, subido_por)
values ((select id from public.tickets where creado_por = 'UUID_DE_ANA' limit 1),
        'https://res.cloudinary.com/demo/image/upload/otra/ruta.jpg',
        'otra/ruta', 'UUID_DE_ANA');
rollback;



begin;
insert into public.ticket_fotos (ticket_id, url, id_publico, subido_por)
select t.id,
       'https://res.cloudinary.com/demo/image/upload/techhelp/tickets/' || t.id || '/a.jpg',
       'techhelp/tickets/' || t.id || '/a',
       t.creado_por
from public.tickets t where t.creado_por = 'UUID_DE_ANA' limit 1;

set local role authenticated;
select set_config('request.jwt.claims',
  json_build_object('sub', 'UUID_DE_LUIS', 'role', 'authenticated')::text, true);
select count(*) as fotos_visibles_para_luis from public.ticket_fotos;

select set_config('request.jwt.claims',
  json_build_object('sub', 'UUID_DE_ANA', 'role', 'authenticated')::text, true);
select count(*) as fotos_visibles_para_ana from public.ticket_fotos;
rollback;