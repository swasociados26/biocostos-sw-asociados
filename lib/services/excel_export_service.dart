import 'dart:math' as math;
import 'dart:io';
import 'package:excel/excel.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../models/models.dart';

class ExcelExportService {
  static Future<String?> exportarPlanillaCompleta({
    required LabConfig config,
    required List<Determinacion> determinaciones,
    required List<IncidenteContingencia> incidentes,
  }) async {
    final fNum = NumberFormat('#,##0.00', 'es_AR');
    final fInt = NumberFormat('#,##0', 'es_AR');

    final excel = Excel.createExcel();
    const nombreHojaPrincipal = 'Costeo Bioquímico';
    final hojaDefault = excel.getDefaultSheet();
    if (hojaDefault != null && hojaDefault != nombreHojaPrincipal) {
      excel.rename(hojaDefault, nombreHojaPrincipal);
    }
    final Sheet sheet = excel[nombreHojaPrincipal];

    void agregarFila(List<dynamic> valores) {
      sheet.appendRow(
        valores.map((v) => v == null ? null : TextCellValue(v.toString())).toList(),
      );
    }

    agregarFila(['COSTEO BIOQUÍMICO PARA BIOQUÍMICOS - S&W ASOCIADOS']);
    agregarFila(['REPORTE INTEGRAL DE COSTOS, CALIDAD, HEMOSTASIA Y PREVISIONES']);
    agregarFila(['Fecha de exportación:', DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now())]);
    agregarFila([]);

    agregarFila(['1. PARÁMETROS ESTRUCTURALES Y CALIDAD EXTERNA']);
    agregarFila(['Parámetro', 'Valor Base', 'Unidad']);
    agregarFila(['Costos Fijos Mensuales (Alquiler, Sueldos, LIS)', fNum.format(config.costosFijosMes), '\$ / mes']);
    agregarFila(['Suscripción CCE Mensual (PEEC, RIQAS)', fNum.format(config.costoCceMes), '\$ / mes']);
    agregarFila(['Volumen Total del Laboratorio', fInt.format(config.volumenTotalMes), 'determinaciones / mes']);
    agregarFila(['Prorrateo Costo Fijo por Determinación', fNum.format(config.costosFijosMes / config.volumenTotalMes), '\$ / det.']);
    agregarFila(['Prorrateo CCE por Determinación', fNum.format(config.costoCceMes / config.volumenTotalMes), '\$ / det.']);
    agregarFila(['Fondo de Contingencia Elegido', config.pctContingencia.toStringAsFixed(1), '%']);
    agregarFila(['Plazo Promedio de Cobranza Obras Sociales', config.diasCobroPromedio.toInt(), 'días']);
    agregarFila(['Débitos Estimados por Auditoría', config.pctDebitosEstimados.toStringAsFixed(1), '%']);
    agregarFila(['Inflación Mensual de Reactivos', config.inflacionInsumosMensual.toStringAsFixed(1), '%']);
    agregarFila([]);

    agregarFila(['2. MATRIZ DE COSTEO POR DETERMINACIÓN Y PORCENTAJES REALES DE COSTO']);
    agregarFila([
      'Determinación',
      'Área',
      'Arancel Cobrado',
      'Costo Total Real',
      'Margen Unitario',
      'Margen %',
      'Estado',
      'Punto Equilibrio (det/mes)',
      'Det. Útiles Kit',
      '% Reactivo Real',
      '% Consumibles',
      '% CCE Calidad',
      '% Costo Fijo',
      '% Contingencia',
      'Volumen Mes Est.',
      'Facturación Mes Est.',
      'Costo Mes Est.',
    ]);

    for (var d in determinaciones) {
      final cTotal = d.costoTotalUnit(config);
      final mUnit = d.margenUnit(config);
      final mPct = d.margenPct(config);
      final estado = mPct >= 25
          ? 'RENTABLE (>25%)'
          : (mPct >= 5 ? 'AJUSTADO (5-25%)' : 'CRÍTICO (<5%)');
      final pe = d.puntoEquilibrio(config).isFinite
          ? d.puntoEquilibrio(config).ceil().toString()
          : 'Inalcanzable';

      agregarFila([
        d.nombre,
        d.area,
        fNum.format(d.arancelCobrado),
        fNum.format(cTotal),
        fNum.format(mUnit),
        '${mPct.toStringAsFixed(1)}%',
        estado,
        pe,
        d.detUtiles.toStringAsFixed(0),
        '${d.pctReactivo(config).toStringAsFixed(1)}%',
        '${d.pctConsumibles(config).toStringAsFixed(1)}%',
        '${d.pctCalidadCCE(config).toStringAsFixed(1)}%',
        '${d.pctFijos(config).toStringAsFixed(1)}%',
        '${d.pctContingencia(config).toStringAsFixed(1)}%',
        d.volumenMensualEstimado,
        fNum.format(d.arancelCobrado * d.volumenMensualEstimado),
        fNum.format(cTotal * d.volumenMensualEstimado),
      ]);
    }
    agregarFila([]);

    agregarFila(['3. PREVISIONES DE CAJA Y COBRANZAS (1 A 6 MESES)']);
    agregarFila(['Mes', 'Ingreso Líquido Estimado', 'Egreso Proyectado (Reactivos + Fijos)', 'Flujo Neto del Mes', 'Saldo Acumulado en Caja']);

    double factBase = 0;
    double egresoInsumosBase = 0;
    for (var d in determinaciones) {
      factBase += d.arancelCobrado * d.volumenMensualEstimado;
      egresoInsumosBase += (d.costoReactivoUnit + d.costoConsumibles) * d.volumenMensualEstimado;
    }
    final egresoFijoBase = config.costosFijosMes + config.costoCceMes;
    double saldoAcum = 0;

    for (int m = 1; m <= 6; m++) {
      final inflacionFactor = math.pow(1 + (config.inflacionInsumosMensual / 100.0), m - 1).toDouble();
      final egresoMes = (egresoInsumosBase * inflacionFactor) + egresoFijoBase;
      final ingresoMes = factBase * (1.0 - (config.pctDebitosEstimados / 100.0));
      final flujoMes = ingresoMes - egresoMes;
      saldoAcum += flujoMes;

      agregarFila([
        'Mes $m',
        fNum.format(ingresoMes),
        fNum.format(egresoMes),
        fNum.format(flujoMes),
        fNum.format(saldoAcum),
      ]);
    }
    agregarFila([]);

    agregarFila(['4. REGISTRO DE CONTINGENCIAS E INCIDENTES']);
    agregarFila(['Fecha', 'Descripción', 'Tipo de Imprevisto', 'Costo Erogado']);
    if (incidentes.isEmpty) {
      agregarFila(['Sin registros de siniestros en este período', '', '', '0']);
    } else {
      for (var inc in incidentes) {
        agregarFila([
          DateFormat('dd/MM/yyyy').format(inc.fecha),
          inc.descripcion,
          inc.tipo,
          fNum.format(inc.monto),
        ]);
      }
    }

    final bytes = excel.encode();
    if (bytes == null) return null;

    String? rutaGuardada;
    try {
      final dirDescargas = Directory('/storage/emulated/0/Download');
      if (await dirDescargas.exists()) {
        final archivoDescargas = File('${dirDescargas.path}/Costeo_Bioquimico_SW.xlsx');
        await archivoDescargas.writeAsBytes(bytes, flush: true);
        rutaGuardada = archivoDescargas.path;
      }
    } catch (_) {}

    final tempDir = await getTemporaryDirectory();
    final archivoTemp = File('${tempDir.path}/Costeo_Bioquimico_SW.xlsx');
    await archivoTemp.writeAsBytes(bytes, flush: true);

    await Share.shareXFiles(
      [XFile(archivoTemp.path)],
      text: 'Planilla Excel de Costeo Bioquímico - S&W Asociados',
      subject: 'Reporte Excel Costeo Bioquímico',
    );

    return rutaGuardada ?? archivoTemp.path;
  }
}
