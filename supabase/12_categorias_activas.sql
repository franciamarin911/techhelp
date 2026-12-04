-- =========================================================
-- ETAPA 17: CATEGORÍAS ACTIVAS EN LAS SOLICITUDES
-- =========================================================

create or replace function public.validar_categoria_activa()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if tg_op = 'INSERT' or new.categoria is distinct from old.categoria then
    if not exists (
      select 1 from public.categorias c
      where c.clave = new.categoria and c.activa
    ) then
      raise exception 'La categoría seleccionada no está disponible.';
    end if;
  end if;
  return new;
end;
$$;

revoke all on function public.validar_categoria_activa() from public, anon, authenticated;

create trigger antes_de_guardar_ticket_categoria
  before insert or update on public.tickets
  for each row execute function public.validar_categoria_activa();