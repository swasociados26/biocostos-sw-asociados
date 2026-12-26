// BioCostos - Copyright (c) 2026 SW ASOCIADOS. Todos los derechos reservados.
// Software propietario: queda prohibida su copia, modificación, distribución o
// ingeniería inversa sin autorización escrita de SW ASOCIADOS.

import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:path_provider/path_provider.dart';
import 'package:syncfusion_flutter_xlsio/xlsio.dart' hide Column, Row;

import '../models/models.dart';
import '../models/nomenclador_bioquimico.dart';
import '../screens/obras_sociales_screen.dart';

class _Sem {
  final String fondo;
  final String texto;
  final String estado;
  const _Sem(this.fondo, this.texto, this.estado);
}

/// Planilla Excel de BioCostos: hojas ordenadas por tema, KPIs, semáforo de
/// colores (verde / amarillo / rojo) y gráficos.
class ExcelExportService {
  static const String _navy = '#0A192F';
  static const String _azul = '#1E3A8A';
  static const String _celeste = '#DBEAFE';
  static const String _gris = '#F1F5F9';
  static const String _blanco = '#FFFFFF';

  static _Sem _semaforo(double m, double meta) {
    if (m < 0) return const _Sem('#FFC7CE', '#9C0006', 'ROJO · pierde dinero');
    if (m < meta) {
      return const _Sem('#FFEB9C', '#9C5700', 'AMARILLO · bajo el objetivo');
    }
    return const _Sem('#C6EFCE', '#006100', 'VERDE · rentable');
  }

  // ------------------------------ estilos ---------------------------------

  static void _estilo(
    Range r, {
    String? fondo,
    String? fuente,
    bool negrita = false,
    double? tam,
    HAlignType? h,
    bool envolver = false,
    bool borde = false,
  }) {
    if (fondo != null) r.cellStyle.backColor = fondo;
    if (fuente != null) r.cellStyle.fontColor = fuente;
    if (negrita) r.cellStyle.bold = true;
    if (tam != null) r.cellStyle.fontSize = tam;
    if (h != null) r.cellStyle.hAlign = h;
    if (envolver) r.cellStyle.wrapText = true;
    if (borde) r.cellStyle.borders.all.lineStyle = LineStyle.thin;
  }

  static void _texto(
    Worksheet s,
    int f,
    int c,
    String t, {
    String? fondo,
    String? fuente,
    bool negrita = false,
    bool envolver = false,
    HAlignType? h,
    bool borde = true,
  }) {
    final r = s.getRangeByIndex(f, c);
    r.setText(t);
    _estilo(r,
        fondo: fondo,
        fuente: fuente,
        negrita: negrita,
        envolver: envolver,
        h: h,
        borde: borde);
  }

  static void _numero(
    Worksheet s,
    int f,
    int c,
    double v, {
    String formato = '#,##0.00',
    String? fondo,
    String? fuente,
    bool negrita = false,
  }) {
    final r = s.getRangeByIndex(f, c);
    r.setNumber(v.isFinite ? v : 0.0);
    r.numberFormat = formato;
    _estilo(r, fondo: fondo, fuente: fuente, negrita: negrita, borde: true);
  }

  /// Porcentaje (se recibe como 25.3 = 25,3 %) con color de semáforo.
  static void _pct(Worksheet s, int f, int c, double puntos, double meta) {
    final sem = _semaforo(puntos.isFinite ? puntos : 0.0, meta);
    _numero(s, f, c, (puntos.isFinite ? puntos : 0.0) / 100.0,
        formato: '0.0%', fondo: sem.fondo, fuente: sem.texto, negrita: true);
  }

  static void _titulo(Worksheet s, int f, int c1, int c2, String t,
      {double tam = 16}) {
    final r = s.getRangeByIndex(f, c1, f, c2);
    r.merge();
    r.setText(t);
    _estilo(r,
        fondo: _navy, fuente: _blanco, negrita: true, tam: tam, h: HAlignType.left);
  }

  static void _seccion(Worksheet s, int f, int c1, int c2, String t) {
    final r = s.getRangeByIndex(f, c1, f, c2);
    r.merge();
    r.setText(t);
    _estilo(r,
        fondo: _azul, fuente: _blanco, negrita: true, tam: 12, h: HAlignType.left);
  }

  static void _encabezado(Worksheet s, int f, int c, List<String> titulos) {
    for (var i = 0; i < titulos.length; i++) {
      _texto(s, f, c + i, titulos[i],
          fondo: _celeste,
          fuente: _navy,
          negrita: true,
          envolver: true,
          h: HAlignType.center);
    }
  }

  static void _anchos(Worksheet s, Map<int, double> anchos) {
    anchos.forEach((col, w) {
      s.getRangeByIndex(1, col).columnWidth = w;
    });
  }

  // ------------------------------- datos ----------------------------------

  static Future<double> _leerMeta() async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final f = File('${dir.path}/biocostos_tendencias_cfg.json');
      if (await f.exists()) {
        final d = jsonDecode(await f.readAsString());
        if (d is Map) {
          final v = double.tryParse((d['meta'] ?? '').toString());
          if (v != null && v > 0 && v < 100) return v;
        }
      }
    } catch (_) {}
    return 25.0;
  }

  static Future<Map<String, double>> _leerUbMap() async {
    final res = <String, double>{};
    try {
      final dir = await getApplicationDocumentsDirectory();
      final f = File('${dir.path}/biocostos_ub_determinaciones.json');
      if (await f.exists()) {
        final d = jsonDecode(await f.readAsString());
        if (d is Map) {
          d.forEach((k, v) {
            final n = v is num
                ? v.toDouble()
                : (double.tryParse(v.toString().replaceAll(',', '.')) ?? 0.0);
            if (n > 0) res[k.toString()] = n;
          });
        }
      }
    } catch (_) {}
    return res;
  }

  // ------------------------------ exportación ------------------------------

  static Future<String?> exportarPlanillaCompleta({
    required LabConfig config,
    required List<Determinacion> determinaciones,
    required List<IncidenteContingencia> incidentes,
  }) async {
    final meta = await _leerMeta();
    final ubMap = await _leerUbMap();
    final osTodas =
        (await ObraSocialPago.cargarTodas()).where((o) => o.valorUb > 0).toList();
    final infl =
        config.inflacionInsumosMensual.isFinite ? config.inflacionInsumosMensual : 0.0;

    double ubDe(Determinacion d) {
      if (d.ub > 0) return d.ub;
      final g = ubMap[d.id];
      if (g != null && g > 0) return g;
      final m = RegExp(r'^\s*([0-9]+)').firstMatch(d.nombre);
      if (m != null) {
        final e = NomencladorBioquimico.buscarPorCodigo(m.group(1) ?? '');
        if (e != null) return e.ub;
      }
      final e2 = NomencladorBioquimico.buscarPorNombre(d.nombre);
      return e2 != null ? e2.ub : 0.0;
    }

    /// Lo que cobra la práctica con una obra social (neto de débito y, si
    /// real = true, descontando la inflación durante el plazo de cobro).
    double ingresoOs(Determinacion d, ObraSocialPago o, {required bool real}) {
      final ub = ubDe(d);
      if (ub <= 0) return 0.0;
      final deb =
          o.debitoPct < 0 ? 0.0 : (o.debitoPct > 100 ? 100.0 : o.debitoPct);
      var v = ub * o.valorUb * (1.0 - deb / 100.0);
      if (real) {
        final f = math.pow(1.0 + infl / 100.0, o.plazoDias / 30.0).toDouble();
        if (f > 0) v = v / f;
      }
      return v;
    }

    double margenDe(double ingreso, double costo) =>
        ingreso > 0 ? (ingreso - costo) / ingreso * 100.0 : 0.0;

    // ---- totales con el arancel cargado
    var cVerde = 0;
    var cAmarillo = 0;
    var cRojo = 0;
    var factMes = 0.0;
    var costoMes = 0.0;
    var margenSuma = 0.0;
    var margenN = 0;
    for (final d in determinaciones) {
      final costo = d.costoTotalUnit(config);
      final vol = d.volumenMensualEstimado.toDouble();
      factMes += d.arancelCobrado * vol;
      costoMes += costo * vol;
      if (d.arancelCobrado > 0) {
        final m = d.margenPct(config);
        margenSuma += m;
        margenN++;
        if (m < 0) {
          cRojo++;
        } else if (m < meta) {
          cAmarillo++;
        } else {
          cVerde++;
        }
      }
    }
    final gananciaMes = factMes - costoMes;
    final margenProm = margenN > 0 ? margenSuma / margenN : 0.0;
    final margenFact = factMes > 0 ? gananciaMes / factMes * 100.0 : 0.0;

    // ---- flujo de caja (12 meses), igual que la pantalla de Previsiones
    var factBase = 0.0;
    var egresoInsumosBase = 0.0;
    for (final d in determinaciones) {
      final vol = d.volumenMensualEstimado.toDouble();
      factBase += d.arancelCobrado * vol;
      egresoInsumosBase += (d.costoReactivoUnit + d.costoConsumibles) * vol;
    }
    final egresoEstructura = config.costosFijosMes + config.costoCceMes;
    final dias = config.diasCobroPromedio.clamp(15.0, 120.0).toDouble();
    final mesesDemora = ((dias - 30.0) / 30.0).ceil().clamp(0, 5).toInt();
    final factorDemora = (30.0 / dias).clamp(0.25, 1.0).toDouble();
    final debGlobal = config.pctDebitosEstimados.clamp(0.0, 100.0).toDouble();
    final ingresoPleno = factBase * (1.0 - debGlobal / 100.0);
    final flujoIngreso = <double>[];
    final flujoEgreso = <double>[];
    final flujoResultado = <double>[];
    final flujoSaldo = <double>[];
    var saldo = 0.0;
    for (var m = 1; m <= 12; m++) {
      final fi = math.pow(1.0 + infl / 100.0, m - 1).toDouble();
      final egreso = egresoInsumosBase * fi + egresoEstructura;
      final ingreso = m <= mesesDemora ? ingresoPleno * factorDemora : ingresoPleno;
      saldo += ingreso - egreso;
      flujoIngreso.add(ingreso);
      flujoEgreso.add(egreso);
      flujoResultado.add(ingreso - egreso);
      flujoSaldo.add(saldo);
    }
    final res6 = flujoResultado.take(6).fold<double>(0.0, (a, b) => a + b);
    final res12 = flujoResultado.fold<double>(0.0, (a, b) => a + b);

    // ---- comparación contado vs obras sociales
    final contadoMargen = <String, double>{};
    for (final d in determinaciones) {
      if (d.precioContado > 0) {
        contadoMargen[d.id] = margenDe(d.precioContado, d.costoTotalUnit(config));
      }
    }
    final osMargenProm = <double?>[];
    final osDifProm = <double?>[];
    final osNoRent = <int>[];
    for (final o in osTodas) {
      final ms = <double>[];
      final dif = <double>[];
      var noRent = 0;
      for (final d in determinaciones) {
        final ing = ingresoOs(d, o, real: true);
        if (ing <= 0) continue;
        final m = margenDe(ing, d.costoTotalUnit(config));
        ms.add(m);
        if (m < 0) noRent++;
        final mc = contadoMargen[d.id];
        if (mc != null) dif.add(m - mc);
      }
      osMargenProm.add(ms.isEmpty ? null : ms.reduce((a, b) => a + b) / ms.length);
      osDifProm.add(dif.isEmpty ? null : dif.reduce((a, b) => a + b) / dif.length);
      osNoRent.add(noRent);
    }
    final difGlobalLista = osDifProm.whereType<double>().toList();
    final difGlobal = difGlobalLista.isEmpty
        ? null
        : difGlobalLista.reduce((a, b) => a + b) / difGlobalLista.length;
    final plazoMedio = osTodas.isEmpty
        ? null
        : osTodas.map((o) => o.plazoDias).reduce((a, b) => a + b) / osTodas.length;

    final wb = Workbook();
    final hRes = wb.worksheets[0];
    hRes.name = 'Resumen';
    final hCos = wb.worksheets.add();
    hCos.name = 'Costos por práctica';
    final hOs = wb.worksheets.add();
    hOs.name = 'Obras sociales vs contado';
    final hGan = wb.worksheets.add();
    hGan.name = 'Ganancia';
    final hFlu = wb.worksheets.add();
    hFlu.name = 'Flujo de caja';
    final hGra = wb.worksheets.add();
    hGra.name = 'Gráficos';
    final hPar = wb.worksheets.add();
    hPar.name = 'Parámetros e incidentes';

    final ahora = DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now());

    // =========================== 1. RESUMEN ================================
    _titulo(hRes, 1, 1, 4, 'BioCostos · SW ASOCIADOS — Informe de costos y rentabilidad',
        tam: 15);
    _texto(hRes, 2, 1,
        'Generado: $ahora   ·   Margen objetivo: ${meta.toStringAsFixed(0)} %',
        borde: false);
    _seccion(hRes, 4, 1, 4, 'INDICADORES CLAVE (KPI)');
    _encabezado(hRes, 5, 1, ['Indicador', 'Valor', 'Lectura', 'Detalle']);
    var f = 6;
    void kpi(String nombre, String detalle,
        {double? valor,
        String? formato,
        double? pctPuntos,
        String? lectura,
        String? fondo,
        String? fuente}) {
      _texto(hRes, f, 1, nombre, negrita: true);
      if (pctPuntos != null) {
        _pct(hRes, f, 2, pctPuntos, meta);
        final sem = _semaforo(pctPuntos, meta);
        _texto(hRes, f, 3, sem.estado, fondo: sem.fondo, fuente: sem.texto, negrita: true);
      } else if (valor != null) {
        _numero(hRes, f, 2, valor,
            formato: formato ?? '#,##0.00', fondo: fondo, fuente: fuente, negrita: true);
        _texto(hRes, f, 3, lectura ?? '', fondo: fondo, fuente: fuente);
      } else {
        _texto(hRes, f, 2, '-');
        _texto(hRes, f, 3, lectura ?? '');
      }
      _texto(hRes, f, 4, detalle, envolver: true);
      f++;
    }

    kpi('Determinaciones cargadas', 'Cantidad de prácticas en el Catálogo',
        valor: determinaciones.length.toDouble(), formato: '0');
    kpi('Margen promedio (arancel cargado)',
        'Promedio simple del margen de las prácticas con arancel',
        pctPuntos: margenProm);
    kpi('Analitos en VERDE', 'Margen igual o mayor al objetivo',
        valor: cVerde.toDouble(), formato: '0', fondo: '#C6EFCE', fuente: '#006100', lectura: 'Rentables');
    kpi('Analitos en AMARILLO', 'Margen positivo pero menor al objetivo',
        valor: cAmarillo.toDouble(), formato: '0', fondo: '#FFEB9C', fuente: '#9C5700', lectura: 'Revisar precio o costo');
    kpi('Analitos en ROJO', 'Pierden dinero: conviene corregir de inmediato',
        valor: cRojo.toDouble(), formato: '0', fondo: '#FFC7CE', fuente: '#9C0006', lectura: cRojo > 0 ? 'NO RENTABLES' : 'Ninguno');
    kpi('Facturación mensual estimada (\$)', 'Arancel × volumen mensual de cada práctica',
        valor: factMes, formato: '#,##0');
    kpi('Costo total mensual estimado (\$)', 'Costo real × volumen mensual',
        valor: costoMes, formato: '#,##0');
    final semG = gananciaMes < 0
        ? const _Sem('#FFC7CE', '#9C0006', 'PÉRDIDA')
        : const _Sem('#C6EFCE', '#006100', 'GANANCIA');
    kpi('Ganancia real MENSUAL (\$)', 'Facturación − costo total',
        valor: gananciaMes, formato: '#,##0', fondo: semG.fondo, fuente: semG.texto, lectura: semG.estado);
    kpi('Ganancia real SEMESTRAL (\$)', 'Ganancia mensual × 6',
        valor: gananciaMes * 6, formato: '#,##0', fondo: semG.fondo, fuente: semG.texto, lectura: semG.estado);
    kpi('Ganancia real ANUAL (\$)', 'Ganancia mensual × 12',
        valor: gananciaMes * 12, formato: '#,##0', fondo: semG.fondo, fuente: semG.texto, lectura: semG.estado);
    kpi('Margen sobre la facturación', 'Ganancia mensual / facturación mensual',
        pctPuntos: margenFact);
    if (difGlobal != null) {
      kpi('Diferencia obras sociales vs. contado (puntos)',
          'Margen real promedio con obras sociales menos margen contado',
          valor: difGlobal,
          formato: '0.0',
          fondo: difGlobal >= 0 ? '#C6EFCE' : (difGlobal >= -5 ? '#FFEB9C' : '#FFC7CE'),
          fuente: difGlobal >= 0 ? '#006100' : (difGlobal >= -5 ? '#9C5700' : '#9C0006'),
          lectura: difGlobal >= 0 ? 'Obras sociales rinden igual o más' : 'Obras sociales rinden menos que contado');
    }
    if (plazoMedio != null) {
      kpi('Plazo medio de cobro de obras sociales (días)',
          'Promedio de las obras sociales cargadas',
          valor: plazoMedio.toDouble(), formato: '0');
    }
    kpi('Flujo de caja acumulado a 6 meses (\$)', 'Hoja "Flujo de caja"',
        valor: res6, formato: '#,##0',
        fondo: res6 < 0 ? '#FFC7CE' : '#C6EFCE', fuente: res6 < 0 ? '#9C0006' : '#006100',
        lectura: res6 < 0 ? 'PÉRDIDA' : 'GANANCIA');
    kpi('Flujo de caja acumulado a 12 meses (\$)', 'Hoja "Flujo de caja"',
        valor: res12, formato: '#,##0',
        fondo: res12 < 0 ? '#FFC7CE' : '#C6EFCE', fuente: res12 < 0 ? '#9C0006' : '#006100',
        lectura: res12 < 0 ? 'PÉRDIDA' : 'GANANCIA');
    if (factMes == 0) {
      f++;
      _texto(hRes, f, 1,
          'Para ver facturación y ganancias, cargá el volumen mensual estimado de cada determinación en el Catálogo.',
          borde: false);
      f++;
    }
    f += 1;
    _seccion(hRes, f, 1, 4, 'CÓMO LEER LOS COLORES');
    f++;
    _texto(hRes, f, 1, 'VERDE', fondo: '#C6EFCE', fuente: '#006100', negrita: true);
    _texto(hRes, f, 2, 'Margen ≥ ${meta.toStringAsFixed(0)} %: la práctica es rentable.');
    f++;
    _texto(hRes, f, 1, 'AMARILLO', fondo: '#FFEB9C', fuente: '#9C5700', negrita: true);
    _texto(hRes, f, 2, 'Margen entre 0 % y ${meta.toStringAsFixed(0)} %: gana poco, conviene revisar.');
    f++;
    _texto(hRes, f, 1, 'ROJO', fondo: '#FFC7CE', fuente: '#9C0006', negrita: true);
    _texto(hRes, f, 2, 'Margen menor a 0 %: pierde dinero (analito NO rentable).');
    _anchos(hRes, {1: 46, 2: 22, 3: 34, 4: 58});

    // ======================== 2. COSTOS POR PRÁCTICA =======================
    _titulo(hCos, 1, 1, 18, 'Costos y rentabilidad por práctica (por determinación)');
    _texto(hCos, 2, 1,
        'Costo real = (reactivo + descartables + calidad + estructura fija) × (1 + contingencia). Margen sobre el arancel cargado.',
        borde: false);
    _encabezado(hCos, 4, 1, [
      'Práctica', 'Área', 'Lista / proveedor', 'Precio del kit (\$)',
      'Det. útiles por kit', 'Reactivo por det. (\$)', 'Descartables (\$)',
      'Calidad CCE (\$)', 'Estructura fija (\$)', 'Contingencia (\$)',
      'COSTO TOTAL (\$)', 'Arancel cargado (\$)', 'Margen (\$)', 'Margen %',
      'Estado', 'Punto de equilibrio (det./mes)', 'Volumen mensual',
      'Ganancia mensual (\$)',
    ]);
    hCos.getRangeByIndex(4, 1).rowHeight = 42;
    var fc = 5;
    var volTotal = 0.0;
    var ganTotal = 0.0;
    for (final d in determinaciones) {
      final costo = d.costoTotalUnit(config);
      final m = d.arancelCobrado > 0 ? d.margenPct(config) : 0.0;
      final sem = _semaforo(m, meta);
      final vol = d.volumenMensualEstimado.toDouble();
      final gan = (d.arancelCobrado - costo) * vol;
      volTotal += vol;
      ganTotal += gan;
      _texto(hCos, fc, 1, d.nombre, negrita: true);
      _texto(hCos, fc, 2, d.area);
      _texto(hCos, fc, 3, d.proveedor.isEmpty ? '-' : d.proveedor);
      _numero(hCos, fc, 4, d.precioKit);
      _numero(hCos, fc, 5, d.detUtiles, formato: '0');
      _numero(hCos, fc, 6, d.costoReactivoUnit);
      _numero(hCos, fc, 7, d.costoConsumibles);
      _numero(hCos, fc, 8, d.costoCalidadUnit(config));
      _numero(hCos, fc, 9, d.costoFijoUnit(config));
      _numero(hCos, fc, 10, d.contingenciaUnit(config));
      _numero(hCos, fc, 11, costo, fondo: _gris, negrita: true);
      _numero(hCos, fc, 12, d.arancelCobrado);
      _numero(hCos, fc, 13, d.arancelCobrado - costo,
          fondo: sem.fondo, fuente: sem.texto);
      if (d.arancelCobrado > 0) {
        _pct(hCos, fc, 14, m, meta);
        _texto(hCos, fc, 15, sem.estado,
            fondo: sem.fondo, fuente: sem.texto, negrita: true);
      } else {
        _texto(hCos, fc, 14, '-');
        _texto(hCos, fc, 15, 'Sin arancel cargado');
      }
      final pe = d.puntoEquilibrio(config);
      _numero(hCos, fc, 16, pe.isFinite ? pe.ceilToDouble() : 0.0, formato: '#,##0');
      _numero(hCos, fc, 17, vol, formato: '#,##0');
      _numero(hCos, fc, 18, gan,
          fondo: gan < 0 ? '#FFC7CE' : null, fuente: gan < 0 ? '#9C0006' : null);
      fc++;
    }
    _texto(hCos, fc, 1, 'TOTAL', negrita: true, fondo: _celeste);
    _numero(hCos, fc, 17, volTotal, formato: '#,##0', negrita: true, fondo: _celeste);
    _numero(hCos, fc, 18, ganTotal, negrita: true, fondo: _celeste);
    _anchos(hCos, {
      1: 34, 2: 18, 3: 22, 4: 15, 5: 12, 6: 16, 7: 15, 8: 15, 9: 16,
      10: 15, 11: 17, 12: 16, 13: 14, 14: 11, 15: 28, 16: 16, 17: 13, 18: 18,
    });

    // ===================== 3. OBRAS SOCIALES VS CONTADO ====================
    _titulo(hOs, 1, 1, 8, 'Obras sociales vs. contado: margen real y diferencia');
    _texto(hOs, 2, 1,
        'Margen real: descuenta el débito de la obra social y la inflación durante su plazo de cobro. Diferencia en puntos porcentuales respecto del contado.',
        borde: false);
    _seccion(hOs, 4, 1, 8, 'A. RESUMEN POR MÉTODO DE COBRO');
    _encabezado(hOs, 5, 1, [
      'Método de cobro', 'Valor UB (\$)', 'Débito %', 'Plazo (días)',
      'Forma de pago', 'Margen real promedio', 'Diferencia vs. contado (pts)',
      'Prácticas que pierden dinero',
    ]);
    hOs.getRangeByIndex(5, 1).rowHeight = 32;
    var fo = 6;
    final mcVals = contadoMargen.values.toList();
    _texto(hOs, fo, 1, 'Contado / particular', negrita: true);
    _texto(hOs, fo, 2, '-');
    _texto(hOs, fo, 3, '-');
    _numero(hOs, fo, 4, 0, formato: '0');
    _texto(hOs, fo, 5, 'En el momento');
    if (mcVals.isEmpty) {
      _texto(hOs, fo, 6, '-');
    } else {
      _pct(hOs, fo, 6, mcVals.reduce((a, b) => a + b) / mcVals.length, meta);
    }
    _texto(hOs, fo, 7, '-');
    _numero(hOs, fo, 8, mcVals.where((v) => v < 0).length.toDouble(), formato: '0');
    fo++;
    for (var i = 0; i < osTodas.length; i++) {
      final o = osTodas[i];
      _texto(hOs, fo, 1, o.obraSocial, negrita: true);
      _numero(hOs, fo, 2, o.valorUb);
      _numero(hOs, fo, 3, o.debitoPct, formato: '0.0');
      _numero(hOs, fo, 4, o.plazoDias.toDouble(), formato: '0');
      _texto(hOs, fo, 5, o.formaPago.isEmpty ? '-' : o.formaPago);
      final mp = osMargenProm[i];
      if (mp == null) {
        _texto(hOs, fo, 6, '-');
      } else {
        _pct(hOs, fo, 6, mp, meta);
      }
      final dp = osDifProm[i];
      if (dp == null) {
        _texto(hOs, fo, 7, '-');
      } else {
        _numero(hOs, fo, 7, dp,
            formato: '0.0',
            fondo: dp >= 0 ? '#C6EFCE' : (dp >= -5 ? '#FFEB9C' : '#FFC7CE'),
            fuente: dp >= 0 ? '#006100' : (dp >= -5 ? '#9C5700' : '#9C0006'),
            negrita: true);
      }
      _numero(hOs, fo, 8, osNoRent[i].toDouble(),
          formato: '0',
          fondo: osNoRent[i] > 0 ? '#FFC7CE' : null,
          fuente: osNoRent[i] > 0 ? '#9C0006' : null);
      fo++;
    }
    if (osTodas.isEmpty) {
      _texto(hOs, fo, 1,
          'Todavía no hay obras sociales con valor de UB. Cargalas en la pestaña "Obras soc." de la app.',
          borde: false);
      fo++;
    }
    fo += 1;
    _seccion(hOs, fo, 1, 8, 'B. DETALLE POR PRÁCTICA');
    fo++;
    final osMostradas = osTodas.take(6).toList();
    final encabezadoMatriz = <String>[
      'Práctica', 'UB', 'Costo real (\$)', 'Contado: cobra (\$)', 'Contado: margen %',
    ];
    for (final o in osMostradas) {
      encabezadoMatriz.addAll([
        '${o.obraSocial}: cobra (\$)',
        '${o.obraSocial}: margen real %',
        '${o.obraSocial}: dif. vs contado (pts)',
      ]);
    }
    _encabezado(hOs, fo, 1, encabezadoMatriz);
    hOs.getRangeByIndex(fo, 1).rowHeight = 46;
    fo++;
    for (final d in determinaciones) {
      final costo = d.costoTotalUnit(config);
      final ub = ubDe(d);
      _texto(hOs, fo, 1, d.nombre, negrita: true);
      if (ub > 0) {
        _numero(hOs, fo, 2, ub, formato: '0.0');
      } else {
        _texto(hOs, fo, 2, '-');
      }
      _numero(hOs, fo, 3, costo);
      final mc = contadoMargen[d.id];
      if (d.precioContado > 0 && mc != null) {
        _numero(hOs, fo, 4, d.precioContado);
        _pct(hOs, fo, 5, mc, meta);
      } else {
        _texto(hOs, fo, 4, '-');
        _texto(hOs, fo, 5, '-');
      }
      for (var i = 0; i < osMostradas.length; i++) {
        final col = 6 + i * 3;
        final ing = ingresoOs(d, osMostradas[i], real: false);
        final ingR = ingresoOs(d, osMostradas[i], real: true);
        if (ing <= 0) {
          _texto(hOs, fo, col, '-');
          _texto(hOs, fo, col + 1, '-');
          _texto(hOs, fo, col + 2, '-');
          continue;
        }
        _numero(hOs, fo, col, ing);
        final m = margenDe(ingR, costo);
        _pct(hOs, fo, col + 1, m, meta);
        if (mc == null) {
          _texto(hOs, fo, col + 2, '-');
        } else {
          final dif = m - mc;
          _numero(hOs, fo, col + 2, dif,
              formato: '0.0',
              fondo: dif >= 0 ? '#C6EFCE' : (dif >= -5 ? '#FFEB9C' : '#FFC7CE'),
              fuente: dif >= 0 ? '#006100' : (dif >= -5 ? '#9C5700' : '#9C0006'),
              negrita: true);
        }
      }
      fo++;
    }
    _anchos(hOs, {1: 34, 2: 14, 3: 15, 4: 15, 5: 18, 6: 18, 7: 18, 8: 18});
    for (var c = 9; c <= 5 + osMostradas.length * 3; c++) {
      hOs.getRangeByIndex(1, c).columnWidth = 17;
    }

    // ============================== 4. GANANCIA ============================
    _titulo(hGan, 1, 1, 8, 'Ganancia real: mensual, semestral y anual');
    _texto(hGan, 2, 1,
        'Ganancia = (arancel − costo total) × volumen mensual. Semestral = ×6 y anual = ×12, sin actualizar por inflación (la proyección con inflación está en "Flujo de caja").',
        borde: false);
    _seccion(hGan, 4, 1, 8, 'A. CON EL ARANCEL CARGADO EN EL CATÁLOGO');
    _encabezado(hGan, 5, 1, [
      'Práctica', 'Volumen mensual', 'Ganancia por determinación (\$)',
      'Ganancia MENSUAL (\$)', 'Ganancia SEMESTRAL (\$)', 'Ganancia ANUAL (\$)',
      'Margen %', 'Estado',
    ]);
    hGan.getRangeByIndex(5, 1).rowHeight = 42;
    var fg = 6;
    var tMes = 0.0;
    for (final d in determinaciones) {
      final costo = d.costoTotalUnit(config);
      final vol = d.volumenMensualEstimado.toDouble();
      final unit = d.arancelCobrado - costo;
      final gan = unit * vol;
      tMes += gan;
      final m = d.arancelCobrado > 0 ? d.margenPct(config) : 0.0;
      final sem = _semaforo(m, meta);
      _texto(hGan, fg, 1, d.nombre, negrita: true);
      _numero(hGan, fg, 2, vol, formato: '#,##0');
      _numero(hGan, fg, 3, unit, fondo: unit < 0 ? '#FFC7CE' : null, fuente: unit < 0 ? '#9C0006' : null);
      _numero(hGan, fg, 4, gan, fondo: gan < 0 ? '#FFC7CE' : null, fuente: gan < 0 ? '#9C0006' : null);
      _numero(hGan, fg, 5, gan * 6);
      _numero(hGan, fg, 6, gan * 12);
      if (d.arancelCobrado > 0) {
        _pct(hGan, fg, 7, m, meta);
        _texto(hGan, fg, 8, sem.estado, fondo: sem.fondo, fuente: sem.texto, negrita: true);
      } else {
        _texto(hGan, fg, 7, '-');
        _texto(hGan, fg, 8, 'Sin arancel cargado');
      }
      fg++;
    }
    _texto(hGan, fg, 1, 'TOTAL', negrita: true, fondo: _celeste);
    _numero(hGan, fg, 4, tMes, negrita: true, fondo: _celeste);
    _numero(hGan, fg, 5, tMes * 6, negrita: true, fondo: _celeste);
    _numero(hGan, fg, 6, tMes * 12, negrita: true, fondo: _celeste);
    fg += 2;

    _seccion(hGan, fg, 1, 8, 'B. ESCENARIO: SI TODO EL VOLUMEN SE COBRARA POR CADA MÉTODO');
    fg++;
    final comparables = determinaciones
        .where((d) => d.precioContado > 0 && ubDe(d) > 0 && d.volumenMensualEstimado > 0)
        .toList();
    _texto(hGan, fg, 1,
        comparables.isEmpty
            ? 'Para este escenario cargá, en el Catálogo, el precio contado, las UB y el volumen de cada práctica.'
            : 'Se compara sobre ${comparables.length} práctica(s) con precio contado, UB y volumen cargados. Es un escenario, no tu mix real de pacientes.',
        borde: false);
    fg++;
    if (comparables.isNotEmpty) {
      _encabezado(hGan, fg, 1, [
        'Método de cobro', 'Facturación mensual (\$)', 'Costo mensual (\$)',
        'Ganancia MENSUAL (\$)', 'Ganancia SEMESTRAL (\$)', 'Ganancia ANUAL (\$)',
        'Margen %', 'Diferencia de ganancia vs. contado',
      ]);
      hGan.getRangeByIndex(fg, 1).rowHeight = 42;
      fg++;
      var factC = 0.0;
      var costoC = 0.0;
      for (final d in comparables) {
        final vol = d.volumenMensualEstimado.toDouble();
        factC += d.precioContado * vol;
        costoC += d.costoTotalUnit(config) * vol;
      }
      final ganC = factC - costoC;
      void filaMetodo(String nombre, double fact, double costo, double? ganContado) {
        final gan = fact - costo;
        final m = margenDe(fact, costo);
        final sem = _semaforo(m, meta);
        _texto(hGan, fg, 1, nombre, negrita: true);
        _numero(hGan, fg, 2, fact);
        _numero(hGan, fg, 3, costo);
        _numero(hGan, fg, 4, gan, fondo: gan < 0 ? '#FFC7CE' : null, fuente: gan < 0 ? '#9C0006' : null);
        _numero(hGan, fg, 5, gan * 6);
        _numero(hGan, fg, 6, gan * 12);
        _numero(hGan, fg, 7, m / 100.0, formato: '0.0%', fondo: sem.fondo, fuente: sem.texto, negrita: true);
        if (ganContado == null || ganContado == 0) {
          _texto(hGan, fg, 8, '-');
        } else {
          final dif = (gan - ganContado) / ganContado.abs() * 100.0;
          _numero(hGan, fg, 8, dif / 100.0,
              formato: '0.0%',
              fondo: dif >= 0 ? '#C6EFCE' : (dif >= -10 ? '#FFEB9C' : '#FFC7CE'),
              fuente: dif >= 0 ? '#006100' : (dif >= -10 ? '#9C5700' : '#9C0006'),
              negrita: true);
        }
        fg++;
      }

      filaMetodo('Contado / particular', factC, costoC, null);
      for (final o in osTodas) {
        var fact = 0.0;
        for (final d in comparables) {
          fact += ingresoOs(d, o, real: true) * d.volumenMensualEstimado;
        }
        filaMetodo(o.obraSocial, fact, costoC, ganC);
      }
    }
    _anchos(hGan, {1: 36, 2: 18, 3: 20, 4: 20, 5: 20, 6: 20, 7: 12, 8: 28});

    // ============================ 5. FLUJO DE CAJA =========================
    _titulo(hFlu, 1, 1, 6, 'Flujo de caja proyectado (12 meses)');
    _texto(hFlu, 2, 1,
        'Cobranza líquida (después de débitos) − egresos totales (insumos con inflación + estructura fija). Cobro a ${dias.toStringAsFixed(0)} días, débitos ${debGlobal.toStringAsFixed(1)} %, inflación de insumos ${infl.toStringAsFixed(1)} % mensual.',
        borde: false);
    _encabezado(hFlu, 4, 1, [
      'Mes', 'Cobranza líquida (\$)', 'Egresos totales (\$)',
      'RESULTADO DEL MES (\$)', 'Saldo de caja acumulado (\$)', 'Estado',
    ]);
    hFlu.getRangeByIndex(4, 1).rowHeight = 32;
    for (var m = 0; m < 12; m++) {
      final fr = 5 + m;
      final res = flujoResultado[m];
      final colorF = res < 0 ? '#FFC7CE' : '#C6EFCE';
      final colorT = res < 0 ? '#9C0006' : '#006100';
      _texto(hFlu, fr, 1, 'Mes ${m + 1}${(m + 1) <= mesesDemora ? ' (cobro diferido)' : ''}', negrita: true);
      _numero(hFlu, fr, 2, flujoIngreso[m]);
      _numero(hFlu, fr, 3, flujoEgreso[m]);
      _numero(hFlu, fr, 4, res, fondo: colorF, fuente: colorT, negrita: true);
      _numero(hFlu, fr, 5, flujoSaldo[m],
          fondo: flujoSaldo[m] < 0 ? '#FFC7CE' : null,
          fuente: flujoSaldo[m] < 0 ? '#9C0006' : null);
      _texto(hFlu, fr, 6, res < 0 ? 'PÉRDIDA DEL MES' : 'GANANCIA DEL MES',
          fondo: colorF, fuente: colorT, negrita: true);
    }
    _texto(hFlu, 18, 1, 'SEMESTRE (meses 1 a 6)', negrita: true, fondo: _celeste);
    _numero(hFlu, 18, 4, res6, negrita: true, fondo: res6 < 0 ? '#FFC7CE' : '#C6EFCE', fuente: res6 < 0 ? '#9C0006' : '#006100');
    _texto(hFlu, 19, 1, 'AÑO (meses 1 a 12)', negrita: true, fondo: _celeste);
    _numero(hFlu, 19, 4, res12, negrita: true, fondo: res12 < 0 ? '#FFC7CE' : '#C6EFCE', fuente: res12 < 0 ? '#9C0006' : '#006100');
    _anchos(hFlu, {1: 30, 2: 22, 3: 22, 4: 24, 5: 26, 6: 22});

    // ============================== 6. GRÁFICOS ============================
    _titulo(hGra, 1, 1, 18, 'Gráficos');
    _texto(hGra, 2, 1, 'Los gráficos se arman con las tablas de la izquierda de cada uno.', borde: false);
    final charts = ChartCollection(hGra);
    var fgr = 4;

    // G1: margen por práctica
    final limite = determinaciones.take(25).toList();
    _encabezado(hGra, fgr, 1, ['Práctica', 'Margen arancel %', 'Margen obras sociales (prom.) %', 'Objetivo %']);
    var r = fgr + 1;
    for (final d in limite) {
      final costo = d.costoTotalUnit(config);
      _texto(hGra, r, 1, d.nombre);
      _numero(hGra, r, 2, d.arancelCobrado > 0 ? d.margenPct(config) : 0.0, formato: '0.0');
      final ms = <double>[];
      for (final o in osTodas) {
        final ing = ingresoOs(d, o, real: true);
        if (ing > 0) ms.add(margenDe(ing, costo));
      }
      _numero(hGra, r, 3, ms.isEmpty ? 0.0 : ms.reduce((a, b) => a + b) / ms.length, formato: '0.0');
      _numero(hGra, r, 4, meta, formato: '0.0');
      r++;
    }
    if (limite.isNotEmpty) {
      final ch = charts.add();
      ch.chartType = ExcelChartType.column;
      ch.dataRange = hGra.getRangeByIndex(fgr, 1, r - 1, 4);
      ch.isSeriesInRows = false;
      ch.chartTitle = 'Margen por práctica (%): arancel vs. obras sociales';
      ch.topRow = fgr;
      ch.bottomRow = fgr + 17;
      ch.leftColumn = 6;
      ch.rightColumn = 16;
    }
    fgr = math.max(r, fgr + 18) + 2;

    // G2: composición del costo
    _encabezado(hGra, fgr, 1, ['Práctica', 'Reactivo', 'Descartables', 'Calidad CCE', 'Estructura fija', 'Contingencia']);
    r = fgr + 1;
    for (final d in limite) {
      _texto(hGra, r, 1, d.nombre);
      _numero(hGra, r, 2, d.costoReactivoUnit);
      _numero(hGra, r, 3, d.costoConsumibles);
      _numero(hGra, r, 4, d.costoCalidadUnit(config));
      _numero(hGra, r, 5, d.costoFijoUnit(config));
      _numero(hGra, r, 6, d.contingenciaUnit(config));
      r++;
    }
    if (limite.isNotEmpty) {
      final ch = charts.add();
      ch.chartType = ExcelChartType.columnStacked;
      ch.dataRange = hGra.getRangeByIndex(fgr, 1, r - 1, 6);
      ch.isSeriesInRows = false;
      ch.chartTitle = 'Composición del costo por determinación (\$)';
      ch.topRow = fgr;
      ch.bottomRow = fgr + 17;
      ch.leftColumn = 8;
      ch.rightColumn = 18;
    }
    fgr = math.max(r, fgr + 18) + 2;

    // G3: flujo de caja
    _encabezado(hGra, fgr, 1, ['Mes', 'Resultado del mes', 'Saldo acumulado']);
    r = fgr + 1;
    for (var m = 0; m < 12; m++) {
      _texto(hGra, r, 1, 'Mes ${m + 1}');
      _numero(hGra, r, 2, flujoResultado[m], formato: '#,##0');
      _numero(hGra, r, 3, flujoSaldo[m], formato: '#,##0');
      r++;
    }
    final chF = charts.add();
    chF.chartType = ExcelChartType.lineMarkers;
    chF.dataRange = hGra.getRangeByIndex(fgr, 1, r - 1, 3);
    chF.isSeriesInRows = false;
    chF.chartTitle = 'Flujo de caja: resultado del mes y saldo acumulado (\$)';
    chF.topRow = fgr;
    chF.bottomRow = fgr + 17;
    chF.leftColumn = 5;
    chF.rightColumn = 15;
    fgr = math.max(r, fgr + 18) + 2;

    // G4: método de cobro
    if (osTodas.isNotEmpty || mcVals.isNotEmpty) {
      _encabezado(hGra, fgr, 1, ['Método de cobro', 'Margen real promedio %']);
      r = fgr + 1;
      if (mcVals.isNotEmpty) {
        _texto(hGra, r, 1, 'Contado');
        _numero(hGra, r, 2, mcVals.reduce((a, b) => a + b) / mcVals.length, formato: '0.0');
        r++;
      }
      for (var i = 0; i < osTodas.length && i < 12; i++) {
        final mp = osMargenProm[i];
        if (mp == null) continue;
        _texto(hGra, r, 1, osTodas[i].obraSocial);
        _numero(hGra, r, 2, mp, formato: '0.0');
        r++;
      }
      if (r > fgr + 1) {
        final ch = charts.add();
        ch.chartType = ExcelChartType.bar;
        ch.dataRange = hGra.getRangeByIndex(fgr, 1, r - 1, 2);
        ch.isSeriesInRows = false;
        ch.chartTitle = 'Margen real por método de cobro (%): contado vs. obras sociales';
        ch.topRow = fgr;
        ch.bottomRow = fgr + 17;
        ch.leftColumn = 5;
        ch.rightColumn = 15;
      }
    }
    hGra.charts = charts;
    _anchos(hGra, {1: 34, 2: 18, 3: 22, 4: 16, 5: 16, 6: 16});

    // ===================== 7. PARÁMETROS E INCIDENTES ======================
    _titulo(hPar, 1, 1, 4, 'Parámetros del laboratorio e incidentes');
    _seccion(hPar, 3, 1, 4, 'PARÁMETROS USADOS EN LOS CÁLCULOS');
    _encabezado(hPar, 4, 1, ['Parámetro', 'Valor']);
    final pars = <List<String>>[
      ['Costos fijos mensuales (\$)', config.costosFijosMes.toStringAsFixed(2)],
      ['Costo de calidad / CCE mensual (\$)', config.costoCceMes.toStringAsFixed(2)],
      ['Volumen total mensual (determinaciones)', config.volumenTotalMes.toStringAsFixed(0)],
      ['Fondo de contingencia (%)', config.pctContingencia.toStringAsFixed(1)],
      ['Días de cobro promedio', config.diasCobroPromedio.toStringAsFixed(0)],
      ['Débitos estimados (%)', config.pctDebitosEstimados.toStringAsFixed(1)],
      ['Inflación mensual de insumos (%)', config.inflacionInsumosMensual.toStringAsFixed(1)],
      ['Margen objetivo (%)', meta.toStringAsFixed(0)],
    ];
    var fp = 5;
    for (final p in pars) {
      _texto(hPar, fp, 1, p[0], negrita: true);
      _texto(hPar, fp, 2, p[1], h: HAlignType.right);
      fp++;
    }
    fp += 1;
    _seccion(hPar, fp, 1, 4, 'REGISTRO DE CONTINGENCIAS E INCIDENTES');
    fp++;
    _encabezado(hPar, fp, 1, ['Fecha', 'Descripción', 'Tipo', 'Costo (\$)']);
    fp++;
    if (incidentes.isEmpty) {
      _texto(hPar, fp, 1, 'Sin incidentes registrados.', borde: false);
    }
    for (final i in incidentes) {
      _texto(hPar, fp, 1, DateFormat('dd/MM/yyyy').format(i.fecha));
      _texto(hPar, fp, 2, i.descripcion);
      _texto(hPar, fp, 3, i.tipo);
      _numero(hPar, fp, 4, i.monto);
      fp++;
    }
    _anchos(hPar, {1: 42, 2: 40, 3: 24, 4: 18});

    final bytes = wb.saveAsStream();
    wb.dispose();
    final datos = Uint8List.fromList(bytes);

    final fecha = DateFormat('yyyy-MM-dd').format(DateTime.now());
    String? ruta = await FilePicker.platform.saveFile(
      dialogTitle: 'Guardar planilla de BioCostos',
      fileName: 'BioCostos_$fecha.xlsx',
      type: FileType.custom,
      allowedExtensions: ['xlsx'],
      bytes: datos,
    );
    if (ruta == null) return null; // la persona canceló

    // En Windows el diálogo solo devuelve la ruta elegida: el archivo se escribe acá.
    if (!(Platform.isAndroid || Platform.isIOS)) {
      if (!ruta.toLowerCase().endsWith('.xlsx')) ruta = '$ruta.xlsx';
      await File(ruta).writeAsBytes(datos, flush: true);
    }
    return ruta;
  }
}
