// Edge Function "fotos-ticket"
// Acciones:
//   firmar_subida  -> devuelve la firma para subir UNA foto a Cloudinary
//   registrar      -> guarda la foto en la base después de subirla
//   eliminar       -> borra la foto de Cloudinary y de la base
// La clave secreta de Cloudinary vive solo en los secretos de Supabase.
import { withSupabase } from 'npm:@supabase/server@1'

const MAXIMO_DE_FOTOS = 3
const FORMATOS_PERMITIDOS = ['jpg', 'jpeg', 'png', 'webp']
const PATRON_UUID = '[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}'
const REGEX_UUID = new RegExp(`^${PATRON_UUID}$`, 'i')

function responder(cuerpo: Record<string, unknown>, estado = 200) {
  return Response.json(cuerpo, { status: estado })
}

async function sha1Hex(texto: string): Promise<string> {
  const datos = new TextEncoder().encode(texto)
  const resumen = await crypto.subtle.digest('SHA-1', datos)
  return Array.from(new Uint8Array(resumen))
    .map((byte) => byte.toString(16).padStart(2, '0'))
    .join('')
}

export default {
  fetch: withSupabase({ auth: 'user' }, async (req, ctx) => {
    if (req.method !== 'POST') {
      return responder({ mensaje: 'Método no permitido.' }, 405)
    }

    const nombreDeLaNube = Deno.env.get('CLOUDINARY_CLOUD_NAME')
    const claveDeApi = Deno.env.get('CLOUDINARY_API_KEY')
    const secretoDeApi = Deno.env.get('CLOUDINARY_API_SECRET')
    if (!nombreDeLaNube || !claveDeApi || !secretoDeApi) {
      return responder({ mensaje: 'El servicio de fotos no está configurado.' }, 500)
    }

    const admin = ctx.supabaseAdmin
    const idDelLlamador = ctx.userClaims?.id
    if (!idDelLlamador) {
      return responder({ mensaje: 'No autenticado.' }, 401)
    }

    // Quién llama: debe existir y estar ACTIVO (se comprueba en la base).
    const { data: llamador, error: errorLlamador } = await admin
      .from('perfiles')
      .select('rol, activo')
      .eq('id', idDelLlamador)
      .maybeSingle()

    if (errorLlamador) {
      return responder({ mensaje: 'No se pudo verificar tu permiso.' }, 500)
    }
    if (!llamador || !llamador.activo) {
      return responder({ mensaje: 'Tu cuenta no tiene permiso para esto.' }, 403)
    }

    let cuerpo: Record<string, unknown>
    try {
      cuerpo = await req.json()
    } catch {
      return responder({ mensaje: 'Solicitud inválida.' }, 400)
    }

    // ---------------------------------------------------------
    // ELIMINAR UNA FOTO
    // ---------------------------------------------------------
    if (cuerpo.accion === 'eliminar') {
      const idDeLaFoto = cuerpo.foto_id
      if (typeof idDeLaFoto !== 'string' || !REGEX_UUID.test(idDeLaFoto)) {
        return responder({ mensaje: 'Foto inválida.' }, 400)
      }

      const { data: foto } = await admin
        .from('ticket_fotos')
        .select('id, ticket_id, id_publico')
        .eq('id', idDeLaFoto)
        .maybeSingle()
      if (!foto) {
        return responder({ mensaje: 'La foto no existe.' }, 404)
      }

      const { data: ticketDeLaFoto } = await admin
        .from('tickets')
        .select('creado_por, estado, eliminado_en')
        .eq('id', foto.ticket_id)
        .maybeSingle()
      if (!ticketDeLaFoto) {
        return responder({ mensaje: 'La solicitud no existe.' }, 404)
      }

      const esElDuenoConTicketPendiente =
        llamador.rol === 'solicitante' &&
        ticketDeLaFoto.creado_por === idDelLlamador &&
        ticketDeLaFoto.estado === 'pendiente' &&
        !ticketDeLaFoto.eliminado_en

      if (llamador.rol !== 'administrador' && !esElDuenoConTicketPendiente) {
        return responder({ mensaje: 'No puedes quitar esta foto.' }, 403)
      }

      // 1. Se borra de Cloudinary (autenticación básica con las claves).
      const respuestaDeCloudinary = await fetch(
        `https://api.cloudinary.com/v1_1/${nombreDeLaNube}/image/destroy`,
        {
          method: 'POST',
          headers: {
            Authorization: 'Basic ' + btoa(`${claveDeApi}:${secretoDeApi}`),
            'Content-Type': 'application/x-www-form-urlencoded',
          },
          body: new URLSearchParams({ public_id: foto.id_publico, invalidate: 'true' }),
        },
      )

      let resultado = ''
      try {
        const json = await respuestaDeCloudinary.json()
        resultado = String(json.result ?? '')
      } catch {
        resultado = ''
      }

      // "ok" = borrada; "not found" = ya no estaba. Ambos son válidos.
      if (resultado !== 'ok' && resultado !== 'not found') {
        return responder({ mensaje: 'No se pudo borrar la foto. Inténtalo de nuevo.' }, 502)
      }

      // 2. Se borra de la base.
      const { error: errorBorrar } = await admin.from('ticket_fotos').delete().eq('id', idDeLaFoto)
      if (errorBorrar) {
        return responder({ mensaje: 'No se pudo quitar la foto de la solicitud.' }, 500)
      }

      return responder({ ok: true })
    }

    // ---------------------------------------------------------
    // FIRMAR SUBIDA / REGISTRAR (solo el dueño, solicitud pendiente)
    // ---------------------------------------------------------
    if (cuerpo.accion !== 'firmar_subida' && cuerpo.accion !== 'registrar') {
      return responder({ mensaje: 'Acción no reconocida.' }, 400)
    }

    const idRecibido = cuerpo.ticket_id
    if (typeof idRecibido !== 'string' || !REGEX_UUID.test(idRecibido)) {
      return responder({ mensaje: 'Solicitud inválida.' }, 400)
    }
    const idDelTicket = idRecibido.toLowerCase()

    if (llamador.rol !== 'solicitante') {
      return responder({ mensaje: 'Solo los estudiantes pueden agregar fotos.' }, 403)
    }

    const { data: ticket } = await admin
      .from('tickets')
      .select('id, creado_por, estado, eliminado_en')
      .eq('id', idDelTicket)
      .maybeSingle()

    // Mismo mensaje si no existe o es de otra persona: no se revela nada.
    if (!ticket || ticket.creado_por !== idDelLlamador) {
      return responder({ mensaje: 'No se encontró la solicitud.' }, 404)
    }
    if (ticket.estado !== 'pendiente' || ticket.eliminado_en) {
      return responder(
        { mensaje: 'Solo se pueden cambiar las fotos de una solicitud pendiente.' },
        409,
      )
    }

    const { count } = await admin
      .from('ticket_fotos')
      .select('id', { count: 'exact', head: true })
      .eq('ticket_id', idDelTicket)
    if ((count ?? 0) >= MAXIMO_DE_FOTOS) {
      return responder({ mensaje: `Máximo ${MAXIMO_DE_FOTOS} fotos por solicitud.` }, 409)
    }

    // --------------------- FIRMAR ---------------------
    if (cuerpo.accion === 'firmar_subida') {
      const idPublico = `techhelp/tickets/${idDelTicket}/${crypto.randomUUID()}`
      const marcaDeTiempo = Math.floor(Date.now() / 1000)
      const formatos = FORMATOS_PERMITIDOS.join(',')

      // Parámetros en orden alfabético, y al final el secreto (sin separador).
      const cadenaAFirmar =
        `allowed_formats=${formatos}&public_id=${idPublico}&timestamp=${marcaDeTiempo}`
      const firma = await sha1Hex(cadenaAFirmar + secretoDeApi)

      return responder({
        cloud_name: nombreDeLaNube,
        api_key: claveDeApi,
        timestamp: String(marcaDeTiempo),
        signature: firma,
        public_id: idPublico,
        allowed_formats: formatos,
      })
    }

    // --------------------- REGISTRAR ---------------------
    const idPublicoRecibido = cuerpo.public_id
    const formatoRecibido = String(cuerpo.formato ?? '').toLowerCase()

    const patronDelIdPublico = new RegExp(
      `^techhelp/tickets/${idDelTicket}/${PATRON_UUID}$`,
      'i',
    )
    if (typeof idPublicoRecibido !== 'string' || !patronDelIdPublico.test(idPublicoRecibido)) {
      return responder({ mensaje: 'Identificador de foto inválido.' }, 400)
    }
    if (!FORMATOS_PERMITIDOS.includes(formatoRecibido)) {
      return responder({ mensaje: 'Formato de imagen no permitido.' }, 400)
    }

    const url =
      `https://res.cloudinary.com/${nombreDeLaNube}/image/upload/` +
      `${idPublicoRecibido}.${formatoRecibido}`

    const { data: fotoCreada, error: errorInsertar } = await admin
      .from('ticket_fotos')
      .insert({
        ticket_id: idDelTicket,
        url,
        id_publico: idPublicoRecibido,
        subido_por: idDelLlamador,
      })
      .select('id')
      .single()

    if (errorInsertar || !fotoCreada) {
      return responder({ mensaje: 'No se pudo guardar la foto en la solicitud.' }, 409)
    }

    return responder({ ok: true, id: fotoCreada.id }, 201)
  }),
}