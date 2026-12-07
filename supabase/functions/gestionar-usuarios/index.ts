// Edge Function "gestionar-usuarios"
// Solo un ADMINISTRADOR ACTIVO puede usarla.
// Acciones: crear_tecnico, cambiar_activo, restablecer_contrasena.
import { withSupabase } from 'jsr:@supabase/server@^1'

const PATRON_CORREO = /^[^@\s]+@[^@\s]+\.[^@\s]+$/

function responder(cuerpo: Record<string, unknown>, estado = 200) {
  return Response.json(cuerpo, { status: estado })
}

function validarNombre(valor: unknown): string | null {
  if (typeof valor !== 'string') return 'Escribe el nombre completo.'
  const largo = Array.from(valor.trim()).length
  if (largo < 2 || largo > 80) return 'El nombre debe tener de 2 a 80 caracteres.'
  return null
}

function validarCorreo(valor: unknown): string | null {
  if (typeof valor !== 'string') return 'Escribe el correo.'
  const correo = valor.trim()
  if (correo.length > 254 || !PATRON_CORREO.test(correo)) return 'Escribe un correo válido.'
  return null
}

function validarContrasena(valor: unknown): string | null {
  if (typeof valor !== 'string') return 'Escribe la contraseña.'
  if (valor.length < 8) return 'La contraseña debe tener al menos 8 caracteres.'
  if (valor.length > 72) return 'La contraseña no puede pasar de 72 caracteres.'
  if (!/[A-Za-z]/.test(valor) || !/[0-9]/.test(valor)) {
    return 'La contraseña debe incluir letras y números.'
  }
  return null
}

export default {
  fetch: withSupabase({ auth: 'user' }, async (req, ctx) => {
    if (req.method !== 'POST') {
      return responder({ mensaje: 'Método no permitido.' }, 405)
    }

    const admin = ctx.supabaseAdmin
    const idDelLlamador = ctx.userClaims?.id
    if (!idDelLlamador) {
      return responder({ mensaje: 'No autenticado.' }, 401)
    }

    // 1. ¿Quien llama es un administrador ACTIVO? (se comprueba en la base)
    const { data: llamador, error: errorLlamador } = await admin
      .from('perfiles')
      .select('rol, activo')
      .eq('id', idDelLlamador)
      .maybeSingle()

    if (errorLlamador) {
      return responder({ mensaje: 'No se pudo verificar tu permiso.' }, 500)
    }
    if (!llamador || llamador.rol !== 'administrador' || !llamador.activo) {
      return responder({ mensaje: 'Solo un administrador activo puede hacer esto.' }, 403)
    }

    let cuerpo: Record<string, unknown>
    try {
      cuerpo = await req.json()
    } catch {
      return responder({ mensaje: 'Solicitud inválida.' }, 400)
    }

    // ---------------------------------------------------------
    // CREAR TÉCNICO
    // ---------------------------------------------------------
    if (cuerpo.accion === 'crear_tecnico') {
      const errorDeDatos =
        validarNombre(cuerpo.nombre) ??
        validarCorreo(cuerpo.correo) ??
        validarContrasena(cuerpo.contrasena)
      if (errorDeDatos) return responder({ mensaje: errorDeDatos }, 400)

      const nombre = (cuerpo.nombre as string).trim()
      const correo = (cuerpo.correo as string).trim().toLowerCase()

      const { data: creado, error: errorCrear } = await admin.auth.admin.createUser({
        email: correo,
        password: cuerpo.contrasena as string,
        email_confirm: true,
        user_metadata: { nombre_completo: nombre },
        // Esta marca solo se puede escribir desde el servidor.
        app_metadata: { creado_por_admin: true },
      })

      if (errorCrear || !creado?.user) {
        const yaExiste = (errorCrear?.message ?? '').toLowerCase().includes('already')
        return responder(
          { mensaje: yaExiste ? 'Ese correo ya está registrado.' : 'No se pudo crear la cuenta.' },
          yaExiste ? 409 : 400,
        )
      }

      // El perfil nace como "solicitante"; aquí se convierte en técnico.
      const { error: errorPerfil } = await admin
        .from('perfiles')
        .update({ rol: 'tecnico', nombre_completo: nombre })
        .eq('id', creado.user.id)

      if (errorPerfil) {
        // Si no se pudo dejar bien el perfil, se deshace todo.
        await admin.auth.admin.deleteUser(creado.user.id)
        return responder({ mensaje: 'No se pudo asignar el rol de técnico.' }, 500)
      }

      return responder({ ok: true, id: creado.user.id }, 201)
    }

    // ---------------------------------------------------------
    // Acciones sobre una cuenta existente
    // ---------------------------------------------------------
    const idDelObjetivo = cuerpo.id
    if (typeof idDelObjetivo !== 'string' || idDelObjetivo.length === 0) {
      return responder({ mensaje: 'Falta indicar la cuenta.' }, 400)
    }
    if (idDelObjetivo === idDelLlamador) {
      return responder({ mensaje: 'No puedes usar esta acción sobre tu propia cuenta.' }, 400)
    }

    const { data: objetivo, error: errorObjetivo } = await admin
      .from('perfiles')
      .select('id, rol, activo')
      .eq('id', idDelObjetivo)
      .maybeSingle()

    if (errorObjetivo) {
      return responder({ mensaje: 'No se pudo consultar la cuenta.' }, 500)
    }
    if (!objetivo) {
      return responder({ mensaje: 'La cuenta no existe.' }, 404)
    }
    if (objetivo.rol === 'administrador') {
      return responder({ mensaje: 'No se pueden modificar cuentas de administrador.' }, 403)
    }

    // ---------------------------------------------------------
    // ACTIVAR / DESACTIVAR
    // ---------------------------------------------------------
    if (cuerpo.accion === 'cambiar_activo') {
      if (typeof cuerpo.activo !== 'boolean') {
        return responder({ mensaje: 'Falta indicar si la cuenta debe estar activa.' }, 400)
      }
      const nuevoEstado = cuerpo.activo

      const { error: errorActualizar } = await admin
        .from('perfiles')
        .update({ activo: nuevoEstado })
        .eq('id', idDelObjetivo)

      if (errorActualizar) {
        return responder({ mensaje: 'No se pudo cambiar el estado de la cuenta.' }, 500)
      }

      // Además se bloquea (o libera) el inicio de sesión en el servicio de autenticación.
      const { error: errorBloqueo } = await admin.auth.admin.updateUserById(idDelObjetivo, {
        ban_duration: nuevoEstado ? 'none' : '876000h',
      })

      if (errorBloqueo) {
        // Se vuelve atrás para no dejar la cuenta a medias.
        await admin.from('perfiles').update({ activo: objetivo.activo }).eq('id', idDelObjetivo)
        return responder({ mensaje: 'No se pudo bloquear o liberar la cuenta.' }, 500)
      }

      return responder({ ok: true })
    }

    // ---------------------------------------------------------
    // RESTABLECER CONTRASEÑA
    // ---------------------------------------------------------
    if (cuerpo.accion === 'restablecer_contrasena') {
      const errorDeContrasena = validarContrasena(cuerpo.contrasena)
      if (errorDeContrasena) return responder({ mensaje: errorDeContrasena }, 400)

      const { error: errorClave } = await admin.auth.admin.updateUserById(idDelObjetivo, {
        password: cuerpo.contrasena as string,
      })

      if (errorClave) {
        return responder({ mensaje: 'No se pudo cambiar la contraseña.' }, 500)
      }

      return responder({ ok: true })
    }

    return responder({ mensaje: 'Acción no reconocida.' }, 400)
  }),
}