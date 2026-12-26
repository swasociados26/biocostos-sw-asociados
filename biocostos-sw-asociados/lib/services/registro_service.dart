// BioCostos - Copyright (c) 2026 SW ASOCIADOS. Todos los derechos reservados.
// Software propietario: queda prohibida su copia, modificación, distribución o
// ingeniería inversa sin autorización escrita de SW ASOCIADOS.

import 'package:http/http.dart' as http;

/// Envía el registro del bioquímico (nombre, mail y teléfono, con su
/// consentimiento) a la planilla de SW ASOCIADOS.
///
/// Para activar el envío: publicá el script de Google (ver docs/REGISTRO_Y_PRIVACIDAD.md)
/// y pegá su dirección en [urlRegistro]. Mientras esté vacía, el registro queda
/// guardado solo en el equipo.
class RegistroService {
  static const String urlRegistro = '';

  /// Clave simple para filtrar envíos ajenos. Debe ser igual a la del script.
  static const String clave = 'swa-da97301608c3106d';

  /// Versión del texto del aviso de privacidad que aceptó la persona.
  static const String versionAviso = '2026-12-v3';

  static bool get configurado => urlRegistro.isNotEmpty;

  static Future<bool> enviar({
    required String nombre,
    required String email,
    required String telefono,
    required String versionApp,
  }) async {
    if (!configurado) return false;
    try {
      final resp = await http.post(
        Uri.parse(urlRegistro),
        body: {
          'clave': clave,
          'nombre': nombre,
          'email': email,
          'telefono': telefono,
          'consentimiento': 'SI',
          'versionAviso': versionAviso,
          'versionApp': versionApp,
        },
      ).timeout(const Duration(seconds: 15));
      // Google responde con una redirección (302) después de guardar la fila.
      return resp.statusCode >= 200 && resp.statusCode < 400;
    } catch (_) {
      return false;
    }
  }
}
