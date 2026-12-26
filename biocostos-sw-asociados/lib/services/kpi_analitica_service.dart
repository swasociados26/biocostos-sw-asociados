// BioCostos - Copyright (c) 2026 SW ASOCIADOS. Todos los derechos reservados.
// Software propietario: queda prohibida su copia, modificación, distribución o
// ingeniería inversa sin autorización escrita de SW ASOCIADOS.

import '../models/nomenclador_nbu.dart';

class ResultadoAnalisisPractica {
  final String codigo;
  final String nombre;
  final String area;
  final double costoReactivos;
  final double otrosCostosDirectos;
  final double costoFijoProrrateado;
  final double arancelBruto;
  final double arancelNetoEstimado;
  final double utilidadNeta;
  final double margenPorcentaje;
  final String estadoSemaforo; // 'VERDE', 'AMARILLO', 'ROJO'

  const ResultadoAnalisisPractica({
    required this.codigo,
    required this.nombre,
    required this.area,
    required this.costoReactivos,
    required this.otrosCostosDirectos,
    required this.costoFijoProrrateado,
    required this.arancelBruto,
    required this.arancelNetoEstimado,
    required this.utilidadNeta,
    required this.margenPorcentaje,
    required this.estadoSemaforo,
  });

  double get costoTotalReal =>
      costoReactivos + otrosCostosDirectos + costoFijoProrrateado;

  bool get estaEnPerdida => utilidadNeta < 0;
}

class ResumenKpiLaboratorio {
  final int totalPracticasAnalizadas;
  final int practicasEnPerdida;
  final double facturacionNetaEstimada;
  final double costoTotalEstimado;
  final double utilidadOperativaTotal;
  final double puntoEquilibrioDeterminaciones;

  const ResumenKpiLaboratorio({
    required this.totalPracticasAnalizadas,
    required this.practicasEnPerdida,
    required this.facturacionNetaEstimada,
    required this.costoTotalEstimado,
    required this.utilidadOperativaTotal,
    required this.puntoEquilibrioDeterminaciones,
  });
}

class KpiAnaliticaService {
  static double calcularCostoMultirreactivo(List<ReactivoComponente> componentes) {
    double total = 0;
    for (final comp in componentes) {
      total += comp.costoPorTest;
    }
    return total;
  }

  static ResultadoAnalisisPractica evaluarPractica({
    required String codigo,
    required String nombre,
    required String area,
    required List<ReactivoComponente> componentesReactivo,
    double costoReactivoFallback = 0,
    double descartablesYCalibracion = 0,
    double costoFijoUnitario = 0,
    double? unidadesNBU,
    ConvenioObraSocial? convenio,
    double? precioContadoPesos,
    int volumenMensualEstimado = 1,
  }) {
    final double costoReactivos = componentesReactivo.isNotEmpty
        ? calcularCostoMultirreactivo(componentesReactivo)
        : costoReactivoFallback;

    final double costoTotalUnitario =
        costoReactivos + descartablesYCalibracion + costoFijoUnitario;

    double arancelBruto = 0;
    double arancelNeto = 0;

    if (convenio != null && unidadesNBU != null && unidadesNBU > 0) {
      arancelBruto = unidadesNBU * convenio.valorUB;
      arancelNeto = convenio.calcularArancelNetoEstimado(unidadesNBU);
    } else if (precioContadoPesos != null) {
      arancelBruto = precioContadoPesos;
      arancelNeto = precioContadoPesos;
    }

    final double utilidadUnitaria = arancelNeto - costoTotalUnitario;
    final double utilidadTotal = utilidadUnitaria * volumenMensualEstimado;

    final double margenPct = arancelNeto > 0
        ? (utilidadUnitaria / arancelNeto) * 100
        : (costoTotalUnitario > 0 ? -100 : 0);

    String semaforo = 'VERDE';
    if (utilidadUnitaria < 0) {
      semaforo = 'ROJO';
    } else if (margenPct < 15) {
      semaforo = 'AMARILLO';
    }

    return ResultadoAnalisisPractica(
      codigo: codigo,
      nombre: nombre,
      area: area,
      costoReactivos: costoReactivos,
      otrosCostosDirectos: descartablesYCalibracion,
      costoFijoProrrateado: costoFijoUnitario,
      arancelBruto: arancelBruto,
      arancelNetoEstimado: arancelNeto,
      utilidadNeta: utilidadTotal,
      margenPorcentaje: margenPct,
      estadoSemaforo: semaforo,
    );
  }

  static ResumenKpiLaboratorio resumirLaboratorio({
    required List<ResultadoAnalisisPractica> resultados,
    required double costosFijosMensualesTotales,
    required int volumenMensualTotal,
  }) {
    double facturacion = 0;
    double costos = 0;
    double utilidad = 0;
    int enPerdida = 0;

    for (final r in resultados) {
      facturacion += r.arancelNetoEstimado;
      costos += r.costoTotalReal;
      utilidad += r.utilidadNeta;
      if (r.estaEnPerdida) enPerdida++;
    }

    final double margenContribucionPromedio =
        volumenMensualTotal > 0 ? (facturacion - costos) / volumenMensualTotal : 0;

    final double puntoEquilibrio = margenContribucionPromedio > 0
        ? (costosFijosMensualesTotales / margenContribucionPromedio).ceilToDouble()
        : 0;

    return ResumenKpiLaboratorio(
      totalPracticasAnalizadas: resultados.length,
      practicasEnPerdida: enPerdida,
      facturacionNetaEstimada: facturacion,
      costoTotalEstimado: costos,
      utilidadOperativaTotal: utilidad,
      puntoEquilibrioDeterminaciones: puntoEquilibrio,
    );
  }
}
