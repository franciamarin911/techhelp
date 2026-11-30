-- =========================================================
-- DATOS FICTICIOS DE DEMOSTRACIÓN
-- Solo usan las cuentas de prueba creadas en la Etapa 3.
-- =========================================================
insert into public.tickets
  (titulo, descripcion, categoria, prioridad, ubicacion, estado,
   creado_por, asignado_a, creado_en, actualizado_en)
select
  v.titulo, v.descripcion, v.categoria, v.prioridad, v.ubicacion, v.estado,
  (select id from public.perfiles where correo = v.solicitante),
  (select id from public.perfiles where correo = v.tecnico),
  now() - v.hace_creada,
  now() - v.hace_actualizada
from (values
  ('Proyector sin imagen en aula magna',
   'El proyector enciende pero no muestra la imagen del computador.',
   'proyector', 'alta', 'Aula Magna', 'pendiente',
   'ana.solicitante@example.com', null::text,
   interval '2 days', interval '2 days'),
  ('Wi-Fi intermitente en biblioteca',
   'La conexión se corta cada pocos minutos en la sala de lectura.',
   'red_wifi', 'media', 'Biblioteca', 'pendiente',
   'luis.solicitante@example.com', null::text,
   interval '1 day', interval '1 day'),
  ('Teclado con teclas que no responden',
   'Varias teclas del teclado del laboratorio no funcionan.',
   'computadora', 'media', 'Laboratorio 1', 'pendiente',
   'luis.solicitante@example.com', null::text,
   interval '5 hours', interval '5 hours'),
  ('Impresora atascada con papel',
   'La impresora de la sala de docentes se atasca al imprimir.',
   'impresora', 'baja', 'Sala de docentes', 'asignado',
   'ana.solicitante@example.com', 'carlos.tecnico@example.com',
   interval '3 days', interval '2 days'),
  ('Computadora no inicia Windows',
   'El equipo se queda en pantalla negra al encender.',
   'computadora', 'alta', 'Laboratorio 2', 'en_proceso',
   'luis.solicitante@example.com', 'carlos.tecnico@example.com',
   interval '4 days', interval '1 day'),
  ('Instalar Office en laptop docente',
   'Se necesita instalar el paquete Office en la laptop nueva.',
   'software', 'media', 'Oficina de coordinación', 'en_proceso',
   'ana.solicitante@example.com', 'carlos.tecnico@example.com',
   interval '3 days', interval '12 hours'),
  ('Cambiar cable HDMI del proyector',
   'El cable HDMI del aula está dañado y la imagen parpadea.',
   'proyector', 'baja', 'Aula 105', 'resuelto',
   'luis.solicitante@example.com', 'carlos.tecnico@example.com',
   interval '6 days', interval '4 days'),
  ('Sin acceso a plataforma virtual',
   'No se puede ingresar a la plataforma desde el laboratorio.',
   'software', 'alta', 'Laboratorio 3', 'resuelto',
   'ana.solicitante@example.com', 'carlos.tecnico@example.com',
   interval '7 days', interval '5 days')
) as v(titulo, descripcion, categoria, prioridad, ubicacion, estado,
       solicitante, tecnico, hace_creada, hace_actualizada);

-- Verificación: debe haber al menos un ticket en cada estado
select estado, count(*) as cantidad
from public.tickets
group by estado
order by estado;