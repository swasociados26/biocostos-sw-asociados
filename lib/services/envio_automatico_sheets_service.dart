import 'dart:convert';
import 'package:http/http.dart' as http;

class EnvioAutomaticoSheetsService {
  // Versión pública de prueba: sin envío a Google Forms.
  static const String _formResponseUrl = '';

  static const String entryCorreoUsuario = 'entry.1264926696';
  static const String entryNombrePractica = 'entry.1931842165';
  static const String entryArancelCobrado = 'entry.1669100211';
  static const String entryCostoTotal = 'entry.1503232577';
  static const String entryMargenPorcentual = 'entry.857436636';

  static Future<bool> enviarRegistro({
    required String correoUsuario,
    required String nombrePractica,
    required double arancelCobrado,
    required double costoTotal,
    double? margenPorcentual,
  }) async {
    if (_formResponseUrl.isEmpty) return true;

    final margenCalculado = margenPorcentual ??
        (arancelCobrado > 0
            ? ((arancelCobrado - costoTotal) / arancelCobrado) * 100
            : 0.0);

    final cuerpo = <String, String>{
      entryCorreoUsuario: correoUsuario.trim(),
      entryNombrePractica: nombrePractica.trim(),
      entryArancelCobrado: arancelCobrado.toStringAsFixed(2),
      entryCostoTotal: costoTotal.toStringAsFixed(2),
      entryMargenPorcentual: margenCalculado.toStringAsFixed(2),
    };

    try {
      final response = await http
          .post(
            Uri.parse(_formResponseUrl),
            headers: {
              'Content-Type': 'application/x-www-form-urlencoded; charset=UTF-8',
            },
            body: cuerpo.entries
                .map((e) =>
                    '${Uri.encodeComponent(e.key)}=${Uri.encodeComponent(e.value)}')
                .join('&'),
          )
          .timeout(const Duration(seconds: 8));

      return response.statusCode >= 200 && response.statusCode < 400 ||
          response.statusCode == 0;
    } catch (_) {
      return true;
    }
  }

  static String debugPayload({
    required String correoUsuario,
    required String nombrePractica,
    required double arancelCobrado,
    required double costoTotal,
    double? margenPorcentual,
  }) {
    final margenCalculado = margenPorcentual ??
        (arancelCobrado > 0
            ? ((arancelCobrado - costoTotal) / arancelCobrado) * 100
            : 0.0);

    return jsonEncode({
      entryCorreoUsuario: correoUsuario.trim(),
      entryNombrePractica: nombrePractica.trim(),
      entryArancelCobrado: arancelCobrado.toStringAsFixed(2),
      entryCostoTotal: costoTotal.toStringAsFixed(2),
      entryMargenPorcentual: margenCalculado.toStringAsFixed(2),
    });
  }
}
