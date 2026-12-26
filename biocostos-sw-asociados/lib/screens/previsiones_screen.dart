// BioCostos - Copyright (c) 2026 SW ASOCIADOS. Todos los derechos reservados.
// Software propietario: queda prohibida su copia, modificación, distribución o
// ingeniería inversa sin autorización escrita de SW ASOCIADOS.

import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';

class _FilaProyeccion {
  final int mes;
  final double ingreso;
  final double egreso;
  final double flujoNeto;
  final double saldoAcumulado;
  final bool demorado;

  const _FilaProyeccion({
    required this.mes,
    required this.ingreso,
    required this.egreso,
    required this.flujoNeto,
    required this.saldoAcumulado,
    required this.demorado,
  });
}

class PrevisionesScreen extends StatefulWidget {
  final LabConfig config;
  final List<Determinacion> determinaciones;

  const PrevisionesScreen({
    super.key,
    required this.config,
    required this.determinaciones,
  });

  @override
  State<PrevisionesScreen> createState() => _PrevisionesScreenState();
}

class _PrevisionesScreenState extends State<PrevisionesScreen> {
  final int _mesesProyeccion = 6;
  late double _diasCobro;
  late double _inflacionInsumos;
  late double _pctDebitos;

  @override
  void initState() {
    super.initState();
    _cargarDesdeConfig();
  }

  @override
  void didUpdateWidget(covariant PrevisionesScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.config != widget.config) {
      _cargarDesdeConfig();
    }
  }

  void _cargarDesdeConfig() {
    _diasCobro = widget.config.diasCobroPromedio.clamp(15.0, 120.0);
    _inflacionInsumos = widget.config.inflacionInsumosMensual.clamp(0.0, 15.0);
    _pctDebitos = widget.config.pctDebitosEstimados.clamp(0.0, 10.0);
  }

  void _aplicarCambiosConfig() {
    widget.config.diasCobroPromedio = _diasCobro;
    widget.config.inflacionInsumosMensual = _inflacionInsumos;
    widget.config.pctDebitosEstimados = _pctDebitos;
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final formatCurrency = NumberFormat.currency(
      locale: 'es_AR',
      symbol: '\$',
      decimalDigits: 0,
    );

    double facturacionBaseMes = 0;
    double egresoInsumosBaseMes = 0;
    for (var d in widget.determinaciones) {
      facturacionBaseMes += d.arancelCobrado * d.volumenMensualEstimado;
      egresoInsumosBaseMes +=
          (d.costoReactivoUnit + d.costoConsumibles) * d.volumenMensualEstimado;
    }
    final egresoEstructuraBaseMes =
        widget.config.costosFijosMes + widget.config.costoCceMes;

    final mesesDemora = ((_diasCobro - 30.0) / 30.0).ceil().clamp(0, 5);
    final factorCobroDemorado =
        (30.0 / (_diasCobro <= 0 ? 30.0 : _diasCobro)).clamp(0.25, 1.0);

    final ingresoLiquidoPleno =
        facturacionBaseMes * (1.0 - (_pctDebitos / 100.0));

    final proyecciones = [];
    double saldoAcumulado = 0;

    for (int m = 1; m <= _mesesProyeccion; m++) {
      final factorInflacion = math.pow(1 + (_inflacionInsumos / 100.0), m - 1).toDouble();
      final egresoInsumosMes = egresoInsumosBaseMes * factorInflacion;
      final egresoTotalMes = egresoInsumosMes + egresoEstructuraBaseMes;

      final bool estaDemorado = m <= mesesDemora;
      final ingresoEfectivoMes = estaDemorado
          ? ingresoLiquidoPleno * factorCobroDemorado
          : ingresoLiquidoPleno;

      final flujoNetoMes = ingresoEfectivoMes - egresoTotalMes;
      saldoAcumulado += flujoNetoMes;

      proyecciones.add(
        _FilaProyeccion(
          mes: m,
          ingreso: ingresoEfectivoMes,
          egreso: egresoTotalMes,
          flujoNeto: flujoNetoMes,
          saldoAcumulado: saldoAcumulado,
          demorado: estaDemorado,
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Previsiones y Flujo de Caja'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Parámetros Financieros & Cobranzas',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: SWTheme.primaryNavy,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Plazo de cobranza de Obras Sociales: ${_diasCobro.toInt()} días'
                    '${mesesDemora > 0 ? ' (impacto en meses 1 a $mesesDemora)' : ' (cobro al día)'}',
                  ),
                  Slider(
                    value: _diasCobro,
                    min: 15,
                    max: 120,
                    divisions: 7,
                    activeColor: SWTheme.primaryBlue,
                    label: '${_diasCobro.toInt()} días',
                    onChanged: (v) {
                      _diasCobro = v;
                      _aplicarCambiosConfig();
                    },
                  ),
                  Text(
                    'Débitos estimados por auditoría médica: ${_pctDebitos.toStringAsFixed(1)}%',
                  ),
                  Slider(
                    value: _pctDebitos,
                    min: 0,
                    max: 10,
                    divisions: 20,
                    activeColor: SWTheme.accentCyan,
                    label: '${_pctDebitos.toStringAsFixed(1)}%',
                    onChanged: (v) {
                      _pctDebitos = v;
                      _aplicarCambiosConfig();
                    },
                  ),
                  Text(
                    'Ajuste inflacionario mensual en reactivos: ${_inflacionInsumos.toStringAsFixed(1)}%',
                  ),
                  Slider(
                    value: _inflacionInsumos,
                    min: 0,
                    max: 15,
                    divisions: 30,
                    activeColor: SWTheme.alertOrange,
                    label: '${_inflacionInsumos.toStringAsFixed(1)}%',
                    onChanged: (v) {
                      _inflacionInsumos = v;
                      _aplicarCambiosConfig();
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Proyección de Caja Operativa (1 a 6 Meses)',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: SWTheme.primaryNavy,
            ),
          ),
          const SizedBox(height: 10),
          ...proyecciones.map((item) {
            final p = item as _FilaProyeccion;
            final esPositivo = p.flujoNeto >= 0;
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Mes ${p.mes}${p.demorado ? ' • Cobro diferido' : ''}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: SWTheme.primaryNavy,
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              esPositivo ? 'GANANCIA DEL MES' : 'PÉRDIDA DEL MES',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 10,
                                letterSpacing: 0.5,
                                color: esPositivo
                                    ? SWTheme.successGreen
                                    : SWTheme.dangerRed,
                              ),
                            ),
                            Text(
                              formatCurrency.format(p.flujoNeto),
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                                color: esPositivo
                                    ? SWTheme.successGreen
                                    : SWTheme.dangerRed,
                              ),
                            ),
                            Text(
                              'cobranza líquida − egresos totales',
                              style: TextStyle(
                                  fontSize: 9, color: Colors.blueGrey.shade500),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Cobranza líquida: ${formatCurrency.format(p.ingreso)}',
                          style: TextStyle(
                            color: Colors.blueGrey.shade700,
                            fontSize: 12,
                          ),
                        ),
                        Text(
                          'Egresos totales: ${formatCurrency.format(p.egreso)}',
                          style: TextStyle(
                            color: Colors.blueGrey.shade700,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Saldo de caja proyectado: ${formatCurrency.format(p.saldoAcumulado)}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: p.saldoAcumulado >= 0
                            ? SWTheme.primaryBlue
                            : SWTheme.dangerRed,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ],
      ),
    );
  }
}
