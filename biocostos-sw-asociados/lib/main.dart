// BioCostos - Copyright (c) 2026 SW ASOCIADOS. Todos los derechos reservados.
// Software propietario: queda prohibida su copia, modificación, distribución o
// ingeniería inversa sin autorización escrita de SW ASOCIADOS.

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';

import 'models/models.dart';
import 'theme/app_theme.dart';
import 'screens/login_screen.dart';
import 'screens/home_screen.dart';
import 'screens/practicas_screen.dart';
import 'screens/previsiones_screen.dart';
import 'screens/manual_screen.dart';
import 'screens/tablero_kpi_nbu_screen.dart';
import 'screens/obras_sociales_screen.dart';
import 'services/actualizacion_service.dart';
import 'screens/tendencias_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const BioCostosApp());
}

class BioCostosApp extends StatelessWidget {
  const BioCostosApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BioCostos Lab',
      debugShowCheckedModeBanner: false,
      theme: SWTheme.theme,
      home: const MainLayout(),
    );
  }
}

class MainLayout extends StatefulWidget {
  const MainLayout({super.key});

  @override
  State<MainLayout> createState() => _MainLayoutState();
}

class _MainLayoutState extends State<MainLayout> {
  int _indiceActual = 0;
  UsuarioSesion? _usuarioSesion;

  final LabConfig _config = LabConfig(
    costosFijosMes: 0.0,
    costoCceMes: 0.0,
    volumenTotalMes: 0.0,
    pctContingencia: 5.0,
    diasCobroPromedio: 30.0,
    pctDebitosEstimados: 0.0,
    inflacionInsumosMensual: 0.0,
  );

  final List<Determinacion> _determinaciones = [];
  final List<IncidenteContingencia> _incidentes = [];

  @override
  void initState() {
    super.initState();
    _cargarDatosGuardados();
  }

  Future<File> _archivoDatos(String nombre) async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/$nombre');
  }

  Future<void> _cargarDatosGuardados() async {
    try {
      final dets = <Determinacion>[];
      final incs = <IncidenteContingencia>[];

      final fd = await _archivoDatos('biocostos_determinaciones.json');
      if (await fd.exists()) {
        final data = jsonDecode(await fd.readAsString());
        if (data is List) {
          for (final e in data) {
            if (e is Map) {
              dets.add(Determinacion.fromJson(Map<String, dynamic>.from(e)));
            }
          }
        }
      }

      final fi = await _archivoDatos('biocostos_incidentes.json');
      if (await fi.exists()) {
        final data = jsonDecode(await fi.readAsString());
        if (data is List) {
          for (final e in data) {
            if (e is Map) {
              incs.add(
                  IncidenteContingencia.fromJson(Map<String, dynamic>.from(e)));
            }
          }
        }
      }

      final fc = await _archivoDatos('biocostos_config.json');
      if (await fc.exists()) {
        final data = jsonDecode(await fc.readAsString());
        if (data is Map) {
          _config.cargarDesdeJson(Map<String, dynamic>.from(data));
        }
      }

      if (!mounted) return;
      setState(() {
        _determinaciones
          ..clear()
          ..addAll(dets);
        _incidentes
          ..clear()
          ..addAll(incs);
      });
    } catch (_) {}
  }

  Future<void> _guardarDatos() async {
    try {
      final fd = await _archivoDatos('biocostos_determinaciones.json');
      await fd.writeAsString(
          jsonEncode(_determinaciones.map((d) => d.toJson()).toList()),
          flush: true);
      final fi = await _archivoDatos('biocostos_incidentes.json');
      await fi.writeAsString(
          jsonEncode(_incidentes.map((i) => i.toJson()).toList()),
          flush: true);
      final fc = await _archivoDatos('biocostos_config.json');
      await fc.writeAsString(jsonEncode(_config.toJson()), flush: true);
    } catch (_) {}
  }

  void _onGuardarDeterminacion(Determinacion d) {
    setState(() {
      final idx = _determinaciones.indexWhere((x) => x.id == d.id);
      if (idx >= 0) {
        _determinaciones[idx] = d;
      } else {
        _determinaciones.add(d);
      }
    });
    _guardarDatos();
  }

  void _onEliminarDeterminacion(String id) {
    setState(() {
      _determinaciones.removeWhere((x) => x.id == id);
    });
    _guardarDatos();
  }

  Future<void> _abrirTableroNbu() async {
    final resultado = await Navigator.of(context).push<Determinacion>(
      MaterialPageRoute(
        builder: (_) => TableroKpiNbuScreen(
          estructuraMensualInicial:
              _config.costosFijosMes > 0 ? _config.costosFijosMes : null,
          volumenMensualInicial:
              _config.volumenTotalMes > 0 ? _config.volumenTotalMes.toInt() : null,
        ),
      ),
    );
    if (resultado != null) {
      _onGuardarDeterminacion(resultado);
      setState(() => _indiceActual = 0);
    }
  }

  void _abrirManual() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const ManualScreen()),
    );
  }

  void _cerrarSesion() {
    setState(() {
      _usuarioSesion = null;
      _indiceActual = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_usuarioSesion == null) {
      return LoginScreen(
        onLoginSuccess: (usuario) {
          setState(() {
            _usuarioSesion = usuario;
            _indiceActual = 0;
          });
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) ActualizacionService.verificarYAvisar(context);
          });
        },
      );
    }

    final pantallas = <Widget>[
      HomeScreen(
        config: _config,
        determinaciones: _determinaciones,
        incidentes: _incidentes,
        usuarioSesion: _usuarioSesion!,
        onNuevaPractica: () => setState(() => _indiceActual = 1),
        onVerManual: _abrirManual,
        onCerrarSesion: _cerrarSesion,
      ),
      PracticasScreen(
        determinaciones: _determinaciones,
        config: _config,
        onGuardar: _onGuardarDeterminacion,
        onEliminar: _onEliminarDeterminacion,
      ),
      PrevisionesScreen(
        config: _config,
        determinaciones: _determinaciones,
      ),
      _ContingenciasTab(
        config: _config,
        incidentes: _incidentes,
        onChanged: () {
          setState(() {});
          _guardarDatos();
        },
      ),
      TendenciasScreen(
        determinaciones: _determinaciones,
        config: _config,
      ),
      const ObrasSocialesScreen(),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _indiceActual,
        children: pantallas,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _indiceActual,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: SWTheme.primaryNavy,
        unselectedItemColor: Colors.blueGrey.shade500,
        onTap: (idx) {
          _guardarDatos();
          setState(() => _indiceActual = idx);
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard_outlined),
            activeIcon: Icon(Icons.dashboard),
            label: 'Inicio',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.science_outlined),
            activeIcon: Icon(Icons.science),
            label: 'Catálogo',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.trending_up_outlined),
            activeIcon: Icon(Icons.trending_up),
            label: 'Previsiones',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.shield_outlined),
            activeIcon: Icon(Icons.shield),
            label: 'Contingencias',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.show_chart),
            activeIcon: Icon(Icons.show_chart),
            label: 'Tendencias',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.health_and_safety_outlined),
            activeIcon: Icon(Icons.health_and_safety),
            label: 'Obras soc.',
          ),
        ],
      ),
    );
  }
}

class _ContingenciasTab extends StatefulWidget {
  final LabConfig config;
  final List<IncidenteContingencia> incidentes;
  final VoidCallback onChanged;

  const _ContingenciasTab({
    required this.config,
    required this.incidentes,
    required this.onChanged,
  });

  @override
  State<_ContingenciasTab> createState() => _ContingenciasTabState();
}

class _ContingenciasTabState extends State<_ContingenciasTab> {
  late final TextEditingController _fijosCtrl;
  late final TextEditingController _cceCtrl;
  late final TextEditingController _volumenCtrl;
  late final TextEditingController _contingenciaPctCtrl;

  @override
  void initState() {
    super.initState();
    _fijosCtrl =
        TextEditingController(text: widget.config.costosFijosMes.toStringAsFixed(0));
    _cceCtrl =
        TextEditingController(text: widget.config.costoCceMes.toStringAsFixed(0));
    _volumenCtrl =
        TextEditingController(text: widget.config.volumenTotalMes.toStringAsFixed(0));
    _contingenciaPctCtrl =
        TextEditingController(text: widget.config.pctContingencia.toStringAsFixed(1));
  }

  @override
  void dispose() {
    _fijosCtrl.dispose();
    _cceCtrl.dispose();
    _volumenCtrl.dispose();
    _contingenciaPctCtrl.dispose();
    super.dispose();
  }

  double _num(TextEditingController c) =>
      double.tryParse(c.text.replaceAll(',', '.').trim()) ?? 0.0;

  void _guardarEstructura() {
    widget.config.costosFijosMes = _num(_fijosCtrl);
    widget.config.costoCceMes = _num(_cceCtrl);
    widget.config.volumenTotalMes = _num(_volumenCtrl);
    widget.config.pctContingencia = _num(_contingenciaPctCtrl);
    widget.onChanged();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Estructura mensual y contingencia actualizadas.'),
      ),
    );
  }

  void _agregarIncidenteDialog() {
    final descCtrl = TextEditingController();
    final montoCtrl = TextEditingController();
    String tipo = 'Rotura / Equipo';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Registrar Incidente de Mesada'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: descCtrl,
                decoration: const InputDecoration(
                  labelText: 'Descripción (ej: Lámpara fotómetro, reactivo)',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: montoCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Monto del incidente (\$)'),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: tipo,
                decoration: const InputDecoration(labelText: 'Categoría'),
                items: const [
                  DropdownMenuItem(
                      value: 'Rotura / Equipo', child: Text('Rotura / Equipo')),
                  DropdownMenuItem(
                      value: 'Merma / Cadena de frío',
                      child: Text('Merma / Cadena de frío')),
                  DropdownMenuItem(
                      value: 'Repetición / Control',
                      child: Text('Repetición / Control')),
                ],
                onChanged: (v) {
                  if (v != null) setDialogState(() => tipo = v);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () {
                final desc = descCtrl.text.trim();
                final monto = _num(montoCtrl);
                if (desc.isEmpty || monto <= 0) return;
                widget.incidentes.insert(
                  0,
                  IncidenteContingencia(
                    id: DateTime.now().millisecondsSinceEpoch.toString(),
                    descripcion: desc,
                    monto: monto,
                    fecha: DateTime.now(),
                    tipo: tipo,
                  ),
                );
                widget.onChanged();
                Navigator.pop(ctx);
              },
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currency =
        NumberFormat.currency(locale: 'es_AR', symbol: '\$', decimalDigits: 0);
    final totalIncidentes =
        widget.incidentes.fold<double>(0.0, (acc, i) => acc + i.monto);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Estructura & Contingencias'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_alert_outlined),
            tooltip: 'Registrar incidente',
            onPressed: _agregarIncidenteDialog,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Costos Fijos, Calidad CCE y Volumen Mensual',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: SWTheme.primaryNavy,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _fijosCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Costos Fijos Mensuales (\$)',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _cceCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Suscripción CCE Mensual (\$)',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _volumenCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Volumen Total Mensual (determinaciones)',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _contingenciaPctCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Fondo de Contingencia (%)',
                    ),
                  ),
                  const SizedBox(height: 14),
                  ElevatedButton.icon(
                    onPressed: _guardarEstructura,
                    icon: const Icon(Icons.save, color: Colors.white),
                    label: const Text(
                      'Guardar Estructura Mensual',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: SWTheme.primaryBlue,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Libro de Incidentes',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: SWTheme.primaryNavy,
                        ),
                      ),
                      Text(
                        'Total: ${currency.format(totalIncidentes)}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: SWTheme.dangerRed,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (widget.incidentes.isEmpty)
                    const Text(
                      'No hay incidentes registrados todavía.',
                      style: TextStyle(fontSize: 12.5, color: Colors.blueGrey),
                    )
                  else
                    ...widget.incidentes.map(
                      (inc) => ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.warning_amber_rounded,
                            color: SWTheme.alertOrange),
                        title: Text(inc.descripcion,
                            style: const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text(
                            '${inc.tipo} • ${DateFormat('dd/MM/yyyy').format(inc.fecha)}'),
                        trailing: Text(
                          currency.format(inc.monto),
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
