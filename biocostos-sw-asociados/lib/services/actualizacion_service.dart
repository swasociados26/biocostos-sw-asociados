// BioCostos - Copyright (c) 2026 SW ASOCIADOS. Todos los derechos reservados.
// Software propietario: queda prohibida su copia, modificación, distribución o
// ingeniería inversa sin autorización escrita de SW ASOCIADOS.

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

import '../version.dart';
import 'registro_service.dart';

/// Busca si hay una versión nueva de BioCostos (necesita internet) y, si la
/// hay, avisa con un botón para descargarla. La información de la última
/// versión sale de la hoja "Version" de la planilla de SW ASOCIADOS (ver
/// docs/ACTUALIZACIONES.md).
class ActualizacionService {
  static bool _yaVerificado = false;

  static List<int> _partes(String v) => v
      .split(RegExp(r'[.+\-]'))
      .map((e) => int.tryParse(e.trim()) ?? 0)
      .toList();

  static bool _esMasNueva(String remota, String actual) {
    final a = _partes(remota);
    final b = _partes(actual);
    for (var i = 0; i < 3; i++) {
      final x = i < a.length ? a[i] : 0;
      final y = i < b.length ? b[i] : 0;
      if (x != y) return x > y;
    }
    return false;
  }

  static Future<void> verificarYAvisar(BuildContext context) async {
    if (_yaVerificado || !RegistroService.configurado) return;
    _yaVerificado = true;
    try {
      final uri = Uri.parse(RegistroService.urlRegistro).replace(
        queryParameters: {
          'accion': 'version',
          'clave': RegistroService.clave,
        },
      );
      final resp = await http.get(uri).timeout(const Duration(seconds: 10));
      if (resp.statusCode != 200) return;
      final d = jsonDecode(resp.body);
      if (d is! Map) return;

      final remota = (d['version'] ?? '').toString().trim();
      if (remota.isEmpty || !_esMasNueva(remota, kVersionApp)) return;

      final urlTexto =
          (Platform.isAndroid ? d['urlAndroid'] : d['urlWindows'])
                  ?.toString()
                  .trim() ??
              '';
      final destino = Uri.tryParse(urlTexto);
      if (destino == null || destino.scheme != 'https') return;
      final notas = (d['notas'] ?? '').toString().trim();

      if (!context.mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Hay una versión nueva'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Tenés la versión $kVersionApp. Ya está disponible la $remota.'),
              if (notas.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(notas, style: const TextStyle(fontSize: 12)),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Más tarde'),
            ),
            ElevatedButton(
              onPressed: () async {
                await launchUrl(destino, mode: LaunchMode.externalApplication);
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Descargar ahora'),
            ),
          ],
        ),
      );
    } catch (_) {
      // Sin internet o sin respuesta: no se molesta a la persona.
    }
  }
}
