// BioCostos - Copyright (c) 2026 SW ASOCIADOS. Todos los derechos reservados.
// Software propietario: queda prohibida su copia, modificación, distribución o
// ingeniería inversa sin autorización escrita de SW ASOCIADOS.

import 'dart:typed_data';
import 'package:excel/excel.dart';
import 'kpi_analitica_service.dart';

class KpiExcelExportService {
  static Uint8List generarReporteExcel({
    required ResumenKpiLaboratorio resumen,
    required List<ResultadoAnalisisPractica> resultados,
    String nombreEscenario = 'Análisis General',
  }) {
    final excel = Excel.createExcel();

    // 1. Hoja Resumen KPIs
    final sheetResumen = excel['Resumen KPIs'];
    if (excel.tables.containsKey('Sheet1')) {
      excel.delete('Sheet1');
    }

    sheetResumen.appendRow([
      TextCellValue('BioCostos Lab - Reporte Gerencial y KPIs'),
    ]);
    sheetResumen.appendRow([
      TextCellValue('Escenario / Convenio:'),
      TextCellValue(nombreEscenario),
    ]);
    sheetResumen.appendRow([TextCellValue('')]);

    sheetResumen.appendRow([
      TextCellValue('Indicador (KPI)'),
      TextCellValue('Valor'),
    ]);
    sheetResumen.appendRow([
      TextCellValue('Total de prácticas analizadas'),
      IntCellValue(resumen.totalPracticasAnalizadas),
    ]);
    sheetResumen.appendRow([
      TextCellValue('Prácticas en pérdida (Alerta Roja)'),
      IntCellValue(resumen.practicasEnPerdida),
    ]);
    sheetResumen.appendRow([
      TextCellValue('Facturación neta estimada (\$)'),
      DoubleCellValue(_redondear(resumen.facturacionNetaEstimada)),
    ]);
    sheetResumen.appendRow([
      TextCellValue('Costo total estimado (\$)'),
      DoubleCellValue(_redondear(resumen.costoTotalEstimado)),
    ]);
    sheetResumen.appendRow([
      TextCellValue('Utilidad operativa total (\$)'),
      DoubleCellValue(_redondear(resumen.utilidadOperativaTotal)),
    ]);
    sheetResumen.appendRow([
      TextCellValue('Punto de equilibrio (determinaciones/mes)'),
      DoubleCellValue(_redondear(resumen.puntoEquilibrioDeterminaciones)),
    ]);

    // 2. Hoja Detalle por Práctica
    final sheetDetalle = excel['Detalle Prácticas'];
    sheetDetalle.appendRow([
      TextCellValue('Código'),
      TextCellValue('Práctica'),
      TextCellValue('Área'),
      TextCellValue('Costo Reactivos (\$)'),
      TextCellValue('Otros Costos Directos (\$)'),
      TextCellValue('Costo Fijo Prorrateado (\$)'),
      TextCellValue('Costo Total Real (\$)'),
      TextCellValue('Arancel Bruto (\$)'),
      TextCellValue('Arancel Neto Estimado (\$)'),
      TextCellValue('Utilidad Neta (\$)'),
      TextCellValue('Margen (%)'),
      TextCellValue('Semáforo'),
    ]);

    for (final r in resultados) {
      sheetDetalle.appendRow([
        TextCellValue(r.codigo),
        TextCellValue(r.nombre),
        TextCellValue(r.area),
        DoubleCellValue(_redondear(r.costoReactivos)),
        DoubleCellValue(_redondear(r.otrosCostosDirectos)),
        DoubleCellValue(_redondear(r.costoFijoProrrateado)),
        DoubleCellValue(_redondear(r.costoTotalReal)),
        DoubleCellValue(_redondear(r.arancelBruto)),
        DoubleCellValue(_redondear(r.arancelNetoEstimado)),
        DoubleCellValue(_redondear(r.utilidadNeta)),
        DoubleCellValue(_redondear(r.margenPorcentaje)),
        TextCellValue(r.estadoSemaforo),
      ]);
    }

    // 3. Hoja Puntos de Pérdida
    final sheetPerdidas = excel['Puntos de Pérdida'];
    sheetPerdidas.appendRow([
      TextCellValue('Código'),
      TextCellValue('Práctica en Pérdida'),
      TextCellValue('Área'),
      TextCellValue('Costo Total Real (\$)'),
      TextCellValue('Arancel Neto (\$)'),
      TextCellValue('Diferencia / Pérdida (\$)'),
    ]);

    for (final r in resultados.where((item) => item.estaEnPerdida)) {
      sheetPerdidas.appendRow([
        TextCellValue(r.codigo),
        TextCellValue(r.nombre),
        TextCellValue(r.area),
        DoubleCellValue(_redondear(r.costoTotalReal)),
        DoubleCellValue(_redondear(r.arancelNetoEstimado)),
        DoubleCellValue(_redondear(r.utilidadNeta)),
      ]);
    }

    final bytes = excel.encode();
    return Uint8List.fromList(bytes ?? []);
  }

  static double _redondear(double valor) {
    return (valor * 100).roundToDouble() / 100;
  }
}
