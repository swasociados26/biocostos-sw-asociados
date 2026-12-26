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
    String nombreEscenario = 'Escenario NBU',
  }) {
    final excel = Excel.createExcel();
    final String hojaDefault = excel.getDefaultSheet() ?? 'Sheet1';

    final double totalFacturacion = resultados.fold<double>(
      0.0,
      (acc, r) => acc + r.arancelNetoEstimado,
    );
    final double totalCosto = resultados.fold<double>(
      0.0,
      (acc, r) => acc + r.costoTotalReal,
    );
    final double totalUtilidad = resultados.fold<double>(
      0.0,
      (acc, r) => acc + r.utilidadNeta,
    );
    final double margenPromedio = resultados.isNotEmpty
        ? resultados.fold<double>(0.0, (acc, r) => acc + r.margenPorcentaje) /
            resultados.length
        : 0.0;
    final int cantVerde =
        resultados.where((r) => r.estadoSemaforo == 'VERDE').length;
    final int cantAmarillo =
        resultados.where((r) => r.estadoSemaforo == 'AMARILLO').length;
    final int cantRojo = resultados.where((r) => r.estaEnPerdida).length;

    final Sheet sheetResumen = excel['Resumen KPIs'];
    sheetResumen.appendRow([
      TextCellValue('BioCostos Lab - Reporte Gerencial KPIs'),
      TextCellValue('SW Asociados'),
    ]);
    sheetResumen.appendRow([
      TextCellValue('Escenario'),
      TextCellValue(nombreEscenario),
    ]);
    sheetResumen.appendRow([
      TextCellValue('Facturación Neta Total'),
      DoubleCellValue(totalFacturacion),
    ]);
    sheetResumen.appendRow([
      TextCellValue('Costo Operativo Total'),
      DoubleCellValue(totalCosto),
    ]);
    sheetResumen.appendRow([
      TextCellValue('Utilidad Neta Total'),
      DoubleCellValue(totalUtilidad),
    ]);
    sheetResumen.appendRow([
      TextCellValue('Margen Promedio (%)'),
      DoubleCellValue(margenPromedio),
    ]);
    sheetResumen.appendRow([
      TextCellValue('Prácticas Rentables (VERDE)'),
      IntCellValue(cantVerde),
    ]);
    sheetResumen.appendRow([
      TextCellValue('Prácticas Ajustadas (AMARILLO)'),
      IntCellValue(cantAmarillo),
    ]);
    sheetResumen.appendRow([
      TextCellValue('Prácticas en Pérdida (ROJO)'),
      IntCellValue(cantRojo),
    ]);

    final Sheet sheetDetalle = excel['Detalle Prácticas'];
    sheetDetalle.appendRow([
      TextCellValue('Código'),
      TextCellValue('Práctica'),
      TextCellValue('Área'),
      TextCellValue('Convenio'),
      TextCellValue('Arancel Neto'),
      TextCellValue('Costo Reactivos'),
      TextCellValue('Costo Total Real'),
      TextCellValue('Utilidad Neta Mes'),
      TextCellValue('Margen (%)'),
      TextCellValue('Semáforo'),
    ]);

    for (final r in resultados) {
      sheetDetalle.appendRow([
        TextCellValue(r.codigo),
        TextCellValue(r.nombre),
        TextCellValue(r.area),
        TextCellValue(nombreEscenario),
        DoubleCellValue(r.arancelNetoEstimado),
        DoubleCellValue(r.costoReactivos),
        DoubleCellValue(r.costoTotalReal),
        DoubleCellValue(r.utilidadNeta),
        DoubleCellValue(r.margenPorcentaje),
        TextCellValue(r.estadoSemaforo),
      ]);
    }

    final Sheet sheetPerdida = excel['Puntos de Pérdida'];
    sheetPerdida.appendRow([
      TextCellValue('Código'),
      TextCellValue('Práctica'),
      TextCellValue('Pérdida Unitaria'),
      TextCellValue('Pérdida Mensual'),
      TextCellValue('Semáforo'),
    ]);

    for (final r in resultados.where((item) => item.estaEnPerdida)) {
      final perdidaUnit = r.arancelNetoEstimado - r.costoTotalReal;
      sheetPerdida.appendRow([
        TextCellValue(r.codigo),
        TextCellValue(r.nombre),
        DoubleCellValue(perdidaUnit),
        DoubleCellValue(r.utilidadNeta),
        TextCellValue(r.estadoSemaforo),
      ]);
    }

    if (excel.sheets.containsKey(hojaDefault) && hojaDefault != 'Resumen KPIs') {
      excel.delete(hojaDefault);
    }

    final List<int>? bytes = excel.encode();
    return Uint8List.fromList(bytes ?? <int>[]);
  }
}
