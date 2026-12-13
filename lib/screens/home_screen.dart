import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';
import '../services/excel_export_service.dart';
import '../services/envio_automatico_sheets_service.dart';
import 'login_screen.dart';
import 'manual_screen.dart';
import 'tablero_kpi_nbu_screen.dart';

class HomeScreen extends StatefulWidget {
  final LabConfig config;
  final List<Determinacion> determinaciones;
  final List<IncidenteContingencia> incidentes;
  final UsuarioSesion usuarioSesion;
  final VoidCallback onNuevaPractica;
  final VoidCallback onVerManual;
  final VoidCallback onCerrarSesion;
  final String versionLabel;

  const HomeScreen({
    super.key,
    required this.config,
    required this.determinaciones,
    required this.incidentes,
    required this.usuarioSesion,
    required this.onNuevaPractica,
    required this.onVerManual,
    required this.onCerrarSesion,
    this.versionLabel = 'v1.0.0',
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Future<void> _abrirTableroKpiNbu(BuildContext context) async {
    final nuevaDet = await Navigator.push<Determinacion>(
      context,
      MaterialPageRoute(
        builder: (context) => TableroKpiNbuScreen(
          estructuraMensualInicial: widget.config.costosFijosMes > 0
              ? widget.config.costosFijosMes
              : null,
          volumenMensualInicial: widget.config.volumenTotalMes > 0
              ? widget.config.volumenTotalMes.toInt()
              : null,
        ),
      ),
    );

    if (nuevaDet != null && mounted) {
      setState(() {
        final idx =
            widget.determinaciones.indexWhere((d) => d.id == nuevaDet.id);
        if (idx >= 0) {
          widget.determinaciones[idx] = nuevaDet;
        } else {
          widget.determinaciones.add(nuevaDet);
        }
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Se guardó "${nuevaDet.nombre}" en la lista y en la tendencia.',
          ),
          backgroundColor: Colors.green.shade700,
        ),
      );
    }
  }

  Future<void> _exportarYRegistrar(
    BuildContext context,
    double facturacion,
    double costoTotal,
  ) async {
    try {
      await ExcelExportService.exportarPlanillaCompleta(
        config: widget.config,
        determinaciones: widget.determinaciones,
        incidentes: widget.incidentes,
      );

      final margenCalculado = facturacion > 0
          ? ((facturacion - costoTotal) / facturacion) * 100
          : 0.0;

      final enviado = await EnvioAutomaticoSheetsService.enviarRegistro(
        correoUsuario: widget.usuarioSesion.etiquetaParaSheets,
        nombrePractica:
            'Resumen General (${widget.determinaciones.length} determinaciones)',
        arancelCobrado: facturacion,
        costoTotal: costoTotal,
        margenPorcentual: margenCalculado,
      );

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            enviado
                ? 'Planilla Excel generada y datos sincronizados con Google Sheets.'
                : 'Planilla Excel generada. Error al conectar con Google Sheets.',
          ),
          backgroundColor:
              enviado ? Colors.green.shade700 : Colors.orange.shade800,
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al generar la planilla: $e'),
          backgroundColor: Colors.red.shade700,
        ),
      );
    }
  }

  void _mostrarCalculadoraMesada(
      BuildContext context, double facturacion, double costoTotal) {
    final currency =
        NumberFormat.currency(locale: 'es_AR', symbol: '\$', decimalDigits: 0);
    double arancelSimulado = facturacion;
    double costoSimulado = costoTotal;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final utilidad = arancelSimulado - costoSimulado;
            final margenPct =
                arancelSimulado > 0 ? (utilidad / arancelSimulado) * 100 : 0.0;

            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.calculate,
                              color: SWTheme.primaryNavy, size: 24),
                          SizedBox(width: 8),
                          Text(
                            'Simulador Rápido de Mesada',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              color: SWTheme.primaryNavy,
                            ),
                          ),
                        ],
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.grey),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFF132A5E),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'UTILIDAD NETA ESTIMADA',
                          style: TextStyle(
                              color: Colors.white70,
                              fontSize: 11,
                              fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${currency.format(utilidad)} \$',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Text(
                              'Margen: ${margenPct.toStringAsFixed(1)}%',
                              style: TextStyle(
                                color: margenPct >= 25
                                    ? const Color(0xFF86EFAC)
                                    : (margenPct >= 5
                                        ? Colors.orange.shade300
                                        : Colors.red.shade300),
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                            const Spacer(),
                            Text(
                              '${widget.determinaciones.length} determinaciones activas',
                              style: const TextStyle(
                                  color: Colors.white60, fontSize: 11),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Simular ajuste porcentual de aranceles:',
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      OutlinedButton(
                        onPressed: () {
                          setModalState(() {
                            arancelSimulado = facturacion * 0.95;
                          });
                        },
                        child: const Text('-5%'),
                      ),
                      OutlinedButton(
                        onPressed: () {
                          setModalState(() {
                            arancelSimulado = facturacion;
                            costoSimulado = costoTotal;
                          });
                        },
                        child: const Text('Original'),
                      ),
                      OutlinedButton(
                        onPressed: () {
                          setModalState(() {
                            arancelSimulado = facturacion * 1.10;
                          });
                        },
                        child: const Text('+10%'),
                      ),
                      OutlinedButton(
                        onPressed: () {
                          setModalState(() {
                            arancelSimulado = facturacion * 1.20;
                          });
                        },
                        child: const Text('+20%'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      widget.onNuevaPractica();
                    },
                    icon: const Icon(Icons.add, color: Colors.white),
                    label: const Text(
                      'Costear Determinación Detallada',
                      style: TextStyle(
                          color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: SWTheme.primaryNavy,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final formatCurrency =
        NumberFormat.currency(locale: 'es_AR', symbol: '\$', decimalDigits: 0);

    final double facturacionMensual = widget.determinaciones.fold(
      0.0,
      (acc, d) => acc + (d.arancelCobrado * d.volumenMensualEstimado),
    );

    final double costoTotalMes = widget.determinaciones.fold(
      0.0,
      (acc, d) =>
          acc + (d.costoTotalUnit(widget.config) * d.volumenMensualEstimado),
    );

    final double utilidadOperativa = facturacionMensual - costoTotalMes;

    int rentables = 0;
    int ajustadas = 0;
    int enPerdida = 0;

    for (var d in widget.determinaciones) {
      final margen = d.margenPct(widget.config);
      if (margen >= 25.0) {
        rentables++;
      } else if (margen >= 5.0) {
        ajustadas++;
      } else {
        enPerdida++;
      }
    }

    final double totalFondoContingencia = widget.determinaciones.fold(
      0.0,
      (acc, d) =>
          acc + (d.contingenciaUnit(widget.config) * d.volumenMensualEstimado),
    );

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F9),
      appBar: AppBar(
        backgroundColor: SWTheme.primaryNavy,
        elevation: 0,
        leading: Padding(
          padding: const EdgeInsets.all(8.0),
          child: CircleAvatar(
            backgroundColor: SWTheme.accentCyan,
            child: const Icon(Icons.science, color: Colors.white, size: 20),
          ),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Costeo Bioquímico',
              style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 17,
                  color: Colors.white),
            ),
            Text(
              'Para Bioquímicos • SW Asociados',
              style:
                  TextStyle(fontSize: 12, color: Colors.white.withOpacity(0.8)),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.analytics_outlined, color: Colors.white),
            tooltip: 'Tablero Obras Sociales & KPIs',
            onPressed: () => _abrirTableroKpiNbu(context),
          ),
          IconButton(
            icon: const Icon(Icons.calculate_outlined, color: Colors.white),
            tooltip: 'Calculadora de Mesada',
            onPressed: () => _mostrarCalculadoraMesada(
                context, facturacionMensual, costoTotalMes),
          ),
          IconButton(
            icon: const Icon(Icons.help_outline, color: Colors.white),
            tooltip: 'Manual Operativo',
            onPressed: widget.onVerManual,
          ),
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.white),
            tooltip: 'Cerrar sesión',
            onPressed: widget.onCerrarSesion,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              onTap: () => _abrirTableroKpiNbu(context),
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF1E3A8A), Color(0xFF0D9488)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 6,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.18),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.account_balance,
                          color: Colors.white, size: 24),
                    ),
                    const SizedBox(width: 14),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Módulo Obras Sociales & NBU',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Costeo multirreactivo, 1.573 códigos y semáforo de rentabilidad',
                            style:
                                TextStyle(fontSize: 11, color: Colors.white70),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.arrow_forward_ios,
                        size: 14, color: Colors.white70),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Tendencia de Determinaciones',
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: SWTheme.primaryNavy),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Container(
                            width: 12, height: 3, color: Colors.blue.shade600),
                        const SizedBox(width: 4),
                        const Text('Arancel', style: TextStyle(fontSize: 11)),
                        const SizedBox(width: 14),
                        Container(
                            width: 12,
                            height: 3,
                            color: Colors.orange.shade700),
                        const SizedBox(width: 4),
                        const Text('Costo real unit.',
                            style: TextStyle(fontSize: 11)),
                      ],
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      height: 120,
                      child: CustomPaint(
                        size: const Size(double.infinity, 120),
                        painter: _TrendChartPainter(
                          determinaciones: widget.determinaciones,
                          config: widget.config,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Container(
              decoration: BoxDecoration(
                color: const Color(0xFF132A5E),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.08),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'ESTADO FINANCIERO DEL LABORATORIO',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                          letterSpacing: 0.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.science, color: Colors.white, size: 12),
                            SizedBox(width: 4),
                            Text(
                              'Mesada Real',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '${formatCurrency.format(utilidadOperativa)} \$',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    'Utilidad operativa mensual neta estimada',
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                  const SizedBox(height: 16),
                  const Divider(color: Colors.white24, height: 1),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Facturación mensual',
                              style: TextStyle(
                                  color: Colors.white70, fontSize: 12)),
                          const SizedBox(height: 4),
                          Text(
                            '${formatCurrency.format(facturacionMensual)} \$',
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Text('Costo total mes',
                              style: TextStyle(
                                  color: Colors.white70, fontSize: 12)),
                          const SizedBox(height: 4),
                          Text(
                            '${formatCurrency.format(costoTotalMes)} \$',
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            InkWell(
              onTap: () => _exportarYRegistrar(
                  context, facturacionMensual, costoTotalMes),
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0FDF4),
                  border: Border.all(color: const Color(0xFF86EFAC)),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.green.shade600,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.file_download_outlined,
                          color: Colors.white, size: 22),
                    ),
                    const SizedBox(width: 14),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Bajar planilla completa a Excel',
                            style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF14532D)),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Descarga fórmulas, % reales de costos, preanálisis y previsiones a 6 meses',
                            style: TextStyle(
                                fontSize: 11, color: Color(0xFF166534)),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.arrow_forward_ios,
                        size: 14, color: Color(0xFF166534)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Salud de Aranceles (Semáforo de Mesada)',
                      style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: SWTheme.primaryNavy),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _SemaforoItem(
                          cantidad: rentables,
                          label: 'Rentables (>25%)',
                          color: const Color(0xFF059669),
                          bgColor: const Color(0xFFD1FAE5),
                        ),
                        _SemaforoItem(
                          cantidad: ajustadas,
                          label: 'Ajustadas (5-25%)',
                          color: const Color(0xFFD97706),
                          bgColor: const Color(0xFFFEF3C7),
                        ),
                        _SemaforoItem(
                          cantidad: enPerdida,
                          label: 'En pérdida (<5%)',
                          color: const Color(0xFFDC2626),
                          bgColor: const Color(0xFFFEE2E2),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.amber.shade100,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.shield_outlined,
                          color: Colors.amber.shade900, size: 22),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Fondo de Contingencias Acumulado',
                            style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: SWTheme.primaryNavy),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${formatCurrency.format(totalFondoContingencia)} \$ reservados este mes',
                            style: TextStyle(
                                fontSize: 12, color: Colors.grey.shade700),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: widget.onNuevaPractica,
                    icon: const Icon(Icons.add, color: Colors.white),
                    label: const Text(
                      'Nueva Práctica',
                      style: TextStyle(
                          color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: SWTheme.primaryNavy,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Center(
              child: Text(
                'Costeo Bioquímico ${widget.versionLabel} • S&W Asociados',
                style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SemaforoItem extends StatelessWidget {
  final int cantidad;
  final String label;
  final Color color;
  final Color bgColor;

  const _SemaforoItem({
    required this.cantidad,
    required this.label,
    required this.color,
    required this.bgColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            color: bgColor,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Text(
            '$cantidad',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}

class _TrendChartPainter extends CustomPainter {
  final List<Determinacion> determinaciones;
  final LabConfig config;

  _TrendChartPainter({required this.determinaciones, required this.config});

  @override
  void paint(Canvas canvas, Size size) {
    if (determinaciones.isEmpty) {
      final textPainter = TextPainter(
        text: const TextSpan(
          text: 'No hay determinaciones cargadas para graficar',
          style: TextStyle(color: Colors.grey, fontSize: 12),
        ),
        textDirection: ui.TextDirection.ltr,
      )..layout();
      textPainter.paint(
        canvas,
        Offset((size.width - textPainter.width) / 2,
            (size.height - textPainter.height) / 2),
      );
      return;
    }

    double obtenerCosto(Determinacion d) {
      try {
        final costo = d.costoTotalUnit(config);
        return costo > 0 ? costo : 0.0;
      } catch (_) {
        return 0.0;
      }
    }

    final double maxArancel = determinaciones
        .map((d) => d.arancelCobrado)
        .fold<double>(0.0, (prev, val) => math.max(prev, val));
    final double maxCosto = determinaciones
        .map(obtenerCosto)
        .fold<double>(0.0, (prev, val) => math.max(prev, val));
    final double maxValor = math.max(1.0, math.max(maxArancel, maxCosto));

    final paintArancel = Paint()
      ..color = Colors.blue.shade600
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;

    final paintCosto = Paint()
      ..color = Colors.orange.shade700
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;

    final stepX = determinaciones.length > 1
        ? size.width / (determinaciones.length - 1)
        : size.width;

    final pathArancel = Path();
    final pathCosto = Path();

    for (int i = 0; i < determinaciones.length; i++) {
      final x = determinaciones.length > 1 ? i * stepX : size.width / 2;
      final costoDet = obtenerCosto(determinaciones[i]);
      final yArancel = size.height -
          ((determinaciones[i].arancelCobrado / maxValor) * size.height * 0.85);
      final yCosto =
          size.height - ((costoDet / maxValor) * size.height * 0.85);

      if (i == 0) {
        pathArancel.moveTo(x, yArancel);
        pathCosto.moveTo(x, yCosto);
      } else {
        pathArancel.lineTo(x, yArancel);
        pathCosto.lineTo(x, yCosto);
      }

      canvas.drawCircle(
          Offset(x, yArancel), 3.5, Paint()..color = Colors.blue.shade600);
      canvas.drawCircle(
          Offset(x, yCosto), 3.5, Paint()..color = Colors.orange.shade700);
    }

    canvas.drawPath(pathArancel, paintArancel);
    canvas.drawPath(pathCosto, paintCosto);
  }

  @override
  bool shouldRepaint(covariant _TrendChartPainter oldDelegate) {
    return oldDelegate.determinaciones != determinaciones;
  }
}
