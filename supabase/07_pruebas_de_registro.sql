begin;
insert into auth.users (id, instance_id, aud, role, email)
values (gen_random_uuid(), '00000000-0000-0000-0000-000000000000',
        'authenticated', 'authenticated', 'intruso@gmail.com');
rollback;

begin;
insert into auth.users (id, instance_id, aud, role, email, raw_user_meta_data)
values (gen_random_uuid(), '00000000-0000-0000-0000-000000000000',
        'authenticated', 'authenticated', 'prueba.registro@est.univalle.edu',
        '{"nombre_completo": "Prueba Registro", "rol": "administrador"}'::jsonb);

select nombre_completo, correo, rol, activo
from public.perfiles where correo = 'prueba.registro@est.univalle.edu';
rollback;

begin;
insert into auth.users (id, instance_id, aud, role, email, raw_user_meta_data)
values (gen_random_uuid(), '00000000-0000-0000-0000-000000000000',
        'authenticated', 'authenticated', 'nombre.largo@est.univalle.edu',
        jsonb_build_object('nombre_completo', repeat('a', 200)));

select char_length(nombre_completo) as largo
from public.perfiles where correo = 'nombre.largo@est.univalle.edu';
rollback;

begin;
insert into auth.users (id, instance_id, aud, role, email, raw_app_meta_data)
values (gen_random_uuid(), '00000000-0000-0000-0000-000000000000',
        'authenticated', 'authenticated', 'tecnico.nuevo@example.com',
        '{"creado_por_admin": true}'::jsonb);
rollback;

begin;
insert into auth.users (id, instance_id, aud, role, email)
values ('11111111-1111-1111-1111-111111111111', '00000000-0000-0000-0000-000000000000',
        'authenticated', 'authenticated', 'cambio.correo@est.univalle.edu');

update auth.users set email = 'cambiado@gmail.com'
where id = '11111111-1111-1111-1111-111111111111';
rollback;

