// BioCostos - Copyright (c) 2026 SW ASOCIADOS. Todos los derechos reservados.
// Software propietario: queda prohibida su copia, modificación, distribución o
// ingeniería inversa sin autorización escrita de SW ASOCIADOS.

import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// Aumentos mensuales (en %) que se usan para proyectar costos e ingresos:
/// por lista de precios / proveedor, por obra social (valor del UB) y del
/// precio contado. Se guardan en biocostos_aumentos.json.
class AumentosMensuales {
  static const String archivo = 'biocostos_aumentos.json';

  final Map<String, double> listas;
  final Map<String, double> ubPorOs;
  double ubGeneral;
  double contado;

  AumentosMensuales({
    Map<String, double>? listas,
    Map<String, double>? ubPorOs,
    this.ubGeneral = 0.0,
    this.contado = 0.0,
  })  : listas = listas ?? <String, double>{},
        ubPorOs = ubPorOs ?? <String, double>{};

  double pctLista(String proveedor) => listas[proveedor] ?? 0.0;

  double pctUb(String obraSocial) => ubPorOs[obraSocial] ?? ubGeneral;

  bool get hayAumentos =>
      listas.values.any((v) => v != 0) ||
      ubPorOs.values.any((v) => v != 0) ||
      ubGeneral != 0 ||
      contado != 0;

  static double _n(dynamic v) {
    if (v is num) return v.toDouble().isFinite ? v.toDouble() : 0.0;
    final d = double.tryParse((v ?? '').toString().replaceAll(',', '.')) ?? 0.0;
    return d.isFinite ? d : 0.0;
  }

  Map<String, dynamic> toJson() => {
        'listas': listas,
        'ubPorOs': ubPorOs,
        'ubGeneral': ubGeneral,
        'contado': contado,
      };

  static Future<File> _file() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/$archivo');
  }

  static Future<AumentosMensuales> cargar() async {
    final res = AumentosMensuales();
    try {
      final f = await _file();
      if (await f.exists()) {
        final d = jsonDecode(await f.readAsString());
        if (d is Map) {
          final l = d['listas'];
          if (l is Map) {
            l.forEach((k, v) => res.listas[k.toString()] = _n(v));
          }
          final o = d['ubPorOs'];
          if (o is Map) {
            o.forEach((k, v) => res.ubPorOs[k.toString()] = _n(v));
          }
          res.ubGeneral = _n(d['ubGeneral']);
          res.contado = _n(d['contado']);
        }
      }
    } catch (_) {}
    return res;
  }

  Future<void> guardar() async {
    try {
      final f = await _file();
      await f.writeAsString(jsonEncode(toJson()), flush: true);
    } catch (_) {}
  }
}
