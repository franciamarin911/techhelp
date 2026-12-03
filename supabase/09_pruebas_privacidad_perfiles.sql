begin;
set local role authenticated;
select set_config('request.jwt.claims',
  json_build_object('sub', 'UUID_DE_CARLOS', 'role', 'authenticated')::text, true);
select count(*) as perfiles_visibles_para_carlos from public.perfiles;
rollback;


begin;
set local role authenticated;
select set_config('request.jwt.claims',
  json_build_object('sub', 'UUID_DE_MARIA', 'role', 'authenticated')::text, true);
select count(*) as perfiles_visibles_para_maria from public.perfiles;
rollback;


begin;
set local role authenticated;
select set_config('request.jwt.claims',
  json_build_object('sub', 'UUID_DE_CARLOS', 'role', 'authenticated')::text, true);
update public.perfiles set nombre_completo = 'Hackeado' where id = 'UUID_DE_ANA';
rollback;