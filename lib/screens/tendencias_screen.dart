import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat, NumberFormat;
import 'package:path_provider/path_provider.dart';

import '../models/models.dart';
import '../models/nomenclador_bioquimico.dart';
import '../theme/app_theme.dart';

// ---------------------------------------------------------------------------
// Pantalla "Tendencias": KPIs, evolución en el tiempo y rentabilidad por
// obra social. Lee los mismos archivos que guarda el Catálogo (listas de
// precios y obras sociales) y guarda dos archivos propios (historial mensual
// y UB por determinación). No modifica nada del resto de la app.
// ---------------------------------------------------------------------------

const String _archivoMensual = 'biocostos_historial_mensual.json';
const String _archivoListas = 'biocostos_historial_listas.json';
const String _archivoObrasSociales = 'biocostos_obras_sociales_pagos.json';
const String _archivoUb = 'biocostos_ub_determinaciones.json';

double _num(dynamic v) {
  if (v == null) return 0.0;
  if (v is num) return v.toDouble();
  var s = v.toString().trim().replaceAll('\$', '').replaceAll(' ', '');
  if (s.isEmpty) return 0.0;
  if (RegExp(r'^\d{1,3}(\.\d{3})+(,\d+)?$').hasMatch(s)) {
    s = s.replaceAll('.', '');
  }
  s = s.replaceAll(',', '.');
  final d = double.tryParse(s) ?? 0.0;
  return d.isFinite ? d : 0.0;
}

class _RegistroMensual {
  String mes;
  double valorUb;
  double inflacion;

  _RegistroMensual({
    required this.mes,
    required this.valorUb,
    required this.inflacion,
  });

  Map<String, dynamic> toJson() => {
        'mes': mes,
        'valorUb': valorUb,
        'inflacion': inflacion,
      };

  factory _RegistroMensual.fromJson(Map<String, dynamic> j) => _RegistroMensual(
        mes: (j['mes'] ?? '').toString(),
        valorUb: _num(j['valorUb']),
        inflacion: _num(j['inflacion']),
      );
}

class _OsPago {
  final String nombre;
  final String tipo;
  final double valorUb;
  final double debitoPct;
  final int plazoDias;

  _OsPago({
    required this.nombre,
    required this.tipo,
    required this.valorUb,
    required this.debitoPct,
    required this.plazoDias,
  });
}

class _Serie {
  final String nombre;
  final Color color;
  final List<double?> valores;

  _Serie({required this.nombre, required this.color, required this.valores});
}

class TendenciasScreen extends StatefulWidget {
  final List<Determinacion> determinaciones;
  final LabConfig config;

  const TendenciasScreen({
    super.key,
    required this.determinaciones,
    required this.config,
  });

  @override
  State<TendenciasScreen> createState() => _TendenciasScreenState();
}

class _TendenciasScreenState extends State<TendenciasScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tab;

  bool _cargando = true;
  List<_RegistroMensual> _mensual = [];
  List<Map<String, dynamic>> _listas = [];
  List<_OsPago> _os = [];
  int _osSinUb = 0;
  Map<String, double> _ubPorDet = {};

  String? _insumoSel;
  int _osIdx = 0;

  final TextEditingController _mesCtrl = TextEditingController();
  final TextEditingController _ubCtrl = TextEditingController();
  final TextEditingController _infCtrl = TextEditingController();

  final NumberFormat _moneda =
      NumberFormat.currency(locale: 'es_AR', symbol: '\$', decimalDigits: 0);

  static const List<Color> _paleta = [
    Color(0xFF1E3A8A),
    Color(0xFFD97706),
    Color(0xFF059669),
    Color(0xFF8B5CF6),
    Color(0xFFDC2626),
    Color(0xFF0284C7),
  ];

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 3, vsync: this);
    _mesCtrl.text = DateFormat('yyyy-MM').format(DateTime.now());
    _cargar();
  }

  @override
  void dispose() {
    _tab.dispose();
    _mesCtrl.dispose();
    _ubCtrl.dispose();
    _infCtrl.dispose();
    super.dispose();
  }

  // ----------------------------- archivos ---------------------------------

  Future<dynamic> _leerJson(String nombre) async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final f = File('${dir.path}/$nombre');
      if (await f.exists()) {
        return jsonDecode(await f.readAsString());
      }
    } catch (_) {}
    return null;
  }

  Future<void> _escribirJson(String nombre, Object data) async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final f = File('${dir.path}/$nombre');
      await f.writeAsString(jsonEncode(data), flush: true);
    } catch (_) {}
  }

  Future<void> _cargar() async {
    final m = await _leerJson(_archivoMensual);
    final l = await _leerJson(_archivoListas);
    final o = await _leerJson(_archivoObrasSociales);
    final u = await _leerJson(_archivoUb);

    final mensual = <_RegistroMensual>[];
    if (m is List) {
      for (final e in m) {
        if (e is Map) {
          mensual.add(_RegistroMensual.fromJson(Map<String, dynamic>.from(e)));
        }
      }
    }
    mensual.sort((a, b) => a.mes.compareTo(b.mes));

    final listas = <Map<String, dynamic>>[];
    if (l is List) {
      for (final e in l) {
        if (e is Map) listas.add(Map<String, dynamic>.from(e));
      }
    }

    final osList = <_OsPago>[];
    var sinUb = 0;
    if (o is List) {
      for (final e in o) {
        if (e is! Map) continue;
        final valorUb = _num(e['valorUb']);
        if (valorUb <= 0) {
          sinUb++;
          continue;
        }
        osList.add(_OsPago(
          nombre: (e['obraSocial'] ?? 'Obra social').toString(),
          tipo: (e['tipo'] ?? '').toString(),
          valorUb: valorUb,
          debitoPct: _num(e['debitoPct']),
          plazoDias: _num(e['plazoDias']).round(),
        ));
      }
    }

    final ub = <String, double>{};
    if (u is Map) {
      u.forEach((k, v) {
        final n = _num(v);
        if (n > 0) ub[k.toString()] = n;
      });
    }

    if (!mounted) return;
    setState(() {
      _mensual = mensual;
      _listas = listas;
      _os = osList;
      _osSinUb = sinUb;
      _ubPorDet = ub;
      if (_osIdx >= _os.length) _osIdx = 0;
      _cargando = false;
    });
  }

  Future<void> _guardarMensual() async {
    _mensual.sort((a, b) => a.mes.compareTo(b.mes));
    await _escribirJson(_archivoMensual, _mensual.map((r) => r.toJson()).toList());
  }

  Future<void> _guardarUb() async {
    await _escribirJson(_archivoUb, _ubPorDet);
  }

  // ------------------------------ cálculos --------------------------------

  double _inflacionMensual() {
    if (_mensual.isNotEmpty) return _mensual.last.inflacion;
    final c = widget.config.inflacionInsumosMensual;
    return c.isFinite ? c : 0.0;
  }

  double _ubSugerido(Determinacion d) {
    final m = RegExp(r'^\s*([0-9]+)').firstMatch(d.nombre);
    if (m != null) {
      final e = NomencladorBioquimico.buscarPorCodigo(m.group(1) ?? '');
      if (e != null) return e.ub;
    }
    final e2 = NomencladorBioquimico.buscarPorNombre(d.nombre);
    return e2 != null ? e2.ub : 0.0;
  }

  double _ubDe(Determinacion d) {
    final g = _ubPorDet[d.id];
    if (g != null && g > 0) return g;
    return _ubSugerido(d);
  }

  double? _ingresoNeto(Determinacion d, _OsPago os, {required bool real}) {
    final ub = _ubDe(d);
    if (ub <= 0) return null;
    final debito = os.debitoPct < 0 ? 0.0 : (os.debitoPct > 100 ? 100.0 : os.debitoPct);
    var ing = ub * os.valorUb * (1.0 - debito / 100.0);
    if (real) {
      final factor = math.pow(1.0 + _inflacionMensual() / 100.0, os.plazoDias / 30.0);
      if (factor > 0) ing = ing / factor;
    }
    return ing > 0 ? ing : null;
  }

  double? _margenOs(Determinacion d, _OsPago os, {required bool real}) {
    final ing = _ingresoNeto(d, os, real: real);
    if (ing == null) return null;
    final costo = d.costoTotalUnit(widget.config);
    return (ing - costo) / ing * 100.0;
  }

  Color _colorMargen(double? m) {
    if (m == null) return Colors.blueGrey;
    if (m >= 25) return SWTheme.successGreen;
    if (m >= 5) return SWTheme.alertOrange;
    return SWTheme.dangerRed;
  }

  String _pct(double? v) => v == null ? '–' : '${v.toStringAsFixed(1)} %';

  // -------------------------------- UI ------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tendencias y rentabilidad'),
        actions: [
          IconButton(
            tooltip: 'Actualizar datos',
            icon: const Icon(Icons.refresh),
            onPressed: _cargar,
          ),
        ],
        bottom: TabBar(
          controller: _tab,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          indicatorColor: SWTheme.accentCyan,
          tabs: const [
            Tab(text: 'Resumen'),
            Tab(text: 'Evolución'),
            Tab(text: 'Obras sociales'),
          ],
        ),
      ),
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tab,
              children: [
                _tabResumen(),
                _tabEvolucion(),
                _tabObrasSociales(),
              ],
            ),
    );
  }

  Widget _vacio(String texto) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Text(
          texto,
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.blueGrey.shade600, fontSize: 14),
        ),
      ),
    );
  }

  Widget _tarjeta({required String titulo, required Widget child, String? nota}) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              titulo,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: SWTheme.primaryNavy,
              ),
            ),
            if (nota != null) ...[
              const SizedBox(height: 4),
              Text(nota,
                  style: TextStyle(fontSize: 11, color: Colors.blueGrey.shade600)),
            ],
            const SizedBox(height: 10),
            child,
          ],
        ),
      ),
    );
  }

  Widget _kpi(String titulo, String valor, {Color? color}) {
    return SizedBox(
      width: 160,
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                valor,
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                  color: color ?? SWTheme.primaryNavy,
                ),
              ),
              const SizedBox(height: 2),
              Text(titulo,
                  style: TextStyle(fontSize: 11, color: Colors.blueGrey.shade600)),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------- pestaña Resumen ----------------------------

  Widget _tabResumen() {
    final dets = widget.determinaciones;
    if (dets.isEmpty) {
      return _vacio(
          'Todavía no hay determinaciones cargadas. Cargalas en la pestaña Catálogo y vas a ver acá el resumen y la composición del costo.');
    }
    final cfg = widget.config;
    final conArancel = dets.where((d) => d.arancelCobrado > 0).toList();
    final margenes = conArancel.map((d) => d.margenPct(cfg)).toList();
    final prom = margenes.isEmpty
        ? 0.0
        : margenes.reduce((a, b) => a + b) / margenes.length;
    final enRojo = margenes.where((m) => m < 5).length;
    final costoProm =
        dets.map((d) => d.costoTotalUnit(cfg)).reduce((a, b) => a + b) /
            dets.length;

    const segmentos = <String>[
      'Reactivo',
      'Descartables',
      'Calidad (CCE)',
      'Estructura fija',
      'Contingencia',
    ];
    const coloresSeg = <Color>[
      SWTheme.primaryBlue,
      SWTheme.accentCyan,
      Color(0xFF8B5CF6),
      Colors.blueGrey,
      SWTheme.alertOrange,
    ];

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            _kpi('Determinaciones cargadas', '${dets.length}'),
            _kpi('Margen promedio', '${prom.toStringAsFixed(1)} %',
                color: _colorMargen(prom)),
            _kpi('Con margen menor al 5 %', '$enRojo de ${conArancel.length}',
                color: enRojo > 0 ? SWTheme.dangerRed : SWTheme.successGreen),
            _kpi('Costo real promedio', _moneda.format(costoProm)),
            _kpi('Inflación último mes', '${_inflacionMensual().toStringAsFixed(1)} %'),
          ],
        ),
        const SizedBox(height: 12),
        _tarjeta(
          titulo: 'Composición del costo real por determinación',
          nota: 'Cada barra es el 100 % del costo de una determinación.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 10,
                runSpacing: 4,
                children: [
                  for (var i = 0; i < segmentos.length; i++)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(width: 10, height: 10, color: coloresSeg[i]),
                        const SizedBox(width: 4),
                        Text(segmentos[i], style: const TextStyle(fontSize: 11)),
                      ],
                    ),
                ],
              ),
              const SizedBox(height: 10),
              for (final d in dets) _barraComposicion(d, coloresSeg),
            ],
          ),
        ),
      ],
    );
  }

  Widget _barraComposicion(Determinacion d, List<Color> colores) {
    final cfg = widget.config;
    final valores = <double>[
      d.costoReactivoUnit,
      d.costoConsumibles,
      d.costoCalidadUnit(cfg),
      d.costoFijoUnit(cfg),
      d.contingenciaUnit(cfg),
    ];
    final total = d.costoTotalUnit(cfg);
    final segs = <Widget>[];
    if (total > 0) {
      for (var i = 0; i < valores.length; i++) {
        final v = valores[i];
        if (v.isFinite && v > 0) {
          final flex = math.max(1, ((v / total) * 1000).round());
          segs.add(Expanded(flex: flex, child: Container(color: colores[i])));
        }
      }
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(d.nombre,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w600)),
              ),
              Text(_moneda.format(total),
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 3),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: SizedBox(
              height: 14,
              child: segs.isEmpty
                  ? Container(color: Colors.blueGrey.shade100)
                  : Row(children: segs),
            ),
          ),
        ],
      ),
    );
  }

  // --------------------------- pestaña Evolución ---------------------------

  Widget _tabEvolucion() {
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        _tarjetaUbInflacion(),
        _tarjetaPrecioInsumo(),
      ],
    );
  }

  Widget _tarjetaUbInflacion() {
    final h = _mensual;
    var acc = 100.0;
    final inflacion = <double?>[];
    final ub = <double?>[];
    for (var i = 0; i < h.length; i++) {
      if (i > 0) acc = acc * (1.0 + h[i].inflacion / 100.0);
      inflacion.add(acc);
      final base = h.first.valorUb;
      ub.add(base > 0 ? h[i].valorUb / base * 100.0 : null);
    }

    return _tarjeta(
      titulo: 'Valor del UB vs. inflación acumulada (base 100)',
      nota:
          'Si la línea del UB queda debajo de la inflación, el valor de tus prestaciones pierde poder de compra.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (h.length < 2)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'Cargá al menos 2 meses para ver el gráfico.',
                style: TextStyle(color: Colors.blueGrey.shade600, fontSize: 13),
              ),
            )
          else ...[
            _leyenda([
              _Serie(nombre: 'Valor UB', color: _paleta[0], valores: ub),
              _Serie(
                  nombre: 'Inflación acumulada',
                  color: _paleta[1],
                  valores: inflacion),
            ]),
            const SizedBox(height: 6),
            SizedBox(
              height: 220,
              width: double.infinity,
              child: CustomPaint(
                painter: _LineChartPainter(
                  etiquetas: h.map((r) => r.mes).toList(),
                  series: [
                    _Serie(nombre: 'Valor UB', color: _paleta[0], valores: ub),
                    _Serie(
                        nombre: 'Inflación acumulada',
                        color: _paleta[1],
                        valores: inflacion),
                  ],
                ),
              ),
            ),
          ],
          const Divider(height: 24),
          const Text('Agregar o actualizar un mes',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.end,
            children: [
              SizedBox(
                width: 110,
                child: TextField(
                  controller: _mesCtrl,
                  decoration: const InputDecoration(
                      labelText: 'Mes (AAAA-MM)', isDense: true),
                ),
              ),
              SizedBox(
                width: 110,
                child: TextField(
                  controller: _ubCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                      labelText: 'Valor UB (\$)', isDense: true),
                ),
              ),
              SizedBox(
                width: 110,
                child: TextField(
                  controller: _infCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                      labelText: 'Inflación (%)', isDense: true),
                ),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                    backgroundColor: SWTheme.primaryBlue),
                onPressed: _agregarMes,
                child: const Text('Guardar mes',
                    style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
          if (h.isNotEmpty) ...[
            const SizedBox(height: 10),
            for (final r in h.reversed.take(6))
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${r.mes}  ·  UB ${_moneda.format(r.valorUb)}  ·  inflación ${r.inflacion.toStringAsFixed(1)} %',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Eliminar',
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.close, size: 18),
                    onPressed: () async {
                      setState(() => _mensual.remove(r));
                      await _guardarMensual();
                    },
                  ),
                ],
              ),
          ],
        ],
      ),
    );
  }

  Future<void> _agregarMes() async {
    final mes = _mesCtrl.text.trim();
    if (!RegExp(r'^\d{4}-(0[1-9]|1[0-2])$').hasMatch(mes)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('El mes debe tener el formato AAAA-MM, por ejemplo 2026-12.')),
      );
      return;
    }
    final ub = _num(_ubCtrl.text);
    if (ub <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ingresá el valor del UB de ese mes.')),
      );
      return;
    }
    final inf = _num(_infCtrl.text);
    setState(() {
      final idx = _mensual.indexWhere((r) => r.mes == mes);
      if (idx >= 0) {
        _mensual[idx] = _RegistroMensual(mes: mes, valorUb: ub, inflacion: inf);
      } else {
        _mensual.add(_RegistroMensual(mes: mes, valorUb: ub, inflacion: inf));
      }
      _mensual.sort((a, b) => a.mes.compareTo(b.mes));
    });
    await _guardarMensual();
    _infCtrl.clear();
  }

  Widget _leyenda(List<_Serie> series) {
    return Wrap(
      spacing: 12,
      runSpacing: 4,
      children: [
        for (final s in series)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 14, height: 3, color: s.color),
              const SizedBox(width: 5),
              Text(s.nombre, style: const TextStyle(fontSize: 11)),
            ],
          ),
      ],
    );
  }

  Widget _tarjetaPrecioInsumo() {
    final descripciones = <String>{};
    for (final l in _listas) {
      final items = l['items'];
      if (items is List) {
        for (final it in items) {
          if (it is Map) {
            final d = (it['descripcion'] ?? '').toString().trim();
            if (d.isNotEmpty) descripciones.add(d);
          }
        }
      }
    }
    final opciones = descripciones.toList()..sort();

    if (opciones.isEmpty) {
      return _tarjeta(
        titulo: 'Evolución del precio de un insumo',
        child: Text(
          'Cargá listas de precios en el Catálogo (Subir Excel / CSV o PDF) en distintos meses y acá vas a ver cómo evoluciona cada insumo por proveedor.',
          style: TextStyle(color: Colors.blueGrey.shade600, fontSize: 13),
        ),
      );
    }

    final sel = (_insumoSel != null && opciones.contains(_insumoSel))
        ? _insumoSel!
        : opciones.first;

    final porProveedor = <String, Map<String, double>>{};
    final periodos = <String>{};
    for (final l in _listas) {
      final prov = (l['nombreProveedor'] ?? 'Proveedor').toString();
      final per = (l['periodoMes'] ?? '').toString();
      final items = l['items'];
      if (items is! List) continue;
      for (final it in items) {
        if (it is! Map) continue;
        if ((it['descripcion'] ?? '').toString().trim() != sel) continue;
        final precio = _num(it['precio']);
        if (precio <= 0) continue;
        porProveedor.putIfAbsent(prov, () => <String, double>{})[per] = precio;
        periodos.add(per);
      }
    }
    final etiquetas = periodos.toList()..sort();
    final series = <_Serie>[];
    var i = 0;
    for (final e in porProveedor.entries.take(6)) {
      series.add(_Serie(
        nombre: e.key,
        color: _paleta[i % _paleta.length],
        valores: etiquetas.map((p) => e.value[p]).toList(),
      ));
      i++;
    }

    return _tarjeta(
      titulo: 'Evolución del precio de un insumo',
      nota: 'Una línea por lista de proveedor, según el período con que la cargaste.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DropdownButtonFormField<String>(
            value: sel,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Insumo', isDense: true),
            items: opciones
                .map((d) => DropdownMenuItem<String>(
                      value: d,
                      child: Text(d, overflow: TextOverflow.ellipsis),
                    ))
                .toList(),
            onChanged: (v) {
              if (v != null) setState(() => _insumoSel = v);
            },
          ),
          const SizedBox(height: 10),
          if (etiquetas.length < 2)
            Text(
              'Este insumo aparece en un solo período. Cargá otra lista de un mes distinto para ver la tendencia.',
              style: TextStyle(color: Colors.blueGrey.shade600, fontSize: 13),
            )
          else ...[
            _leyenda(series),
            const SizedBox(height: 6),
            SizedBox(
              height: 220,
              width: double.infinity,
              child: CustomPaint(
                painter: _LineChartPainter(etiquetas: etiquetas, series: series),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ------------------------ pestaña Obras sociales -------------------------

  Widget _tabObrasSociales() {
    final dets = widget.determinaciones;
    if (dets.isEmpty) {
      return _vacio('Cargá determinaciones en el Catálogo para ver su rentabilidad por obra social.');
    }
    if (_os.isEmpty) {
      return _vacio(
          'No hay obras sociales con valor UB cargado. Agregalas en Catálogo, pestaña Obras Sociales, indicando el valor UB, el % de débito y el plazo de pago, y volvé a tocar actualizar.');
    }
    final os = _os[_osIdx];
    final infl = _inflacionMensual();

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        _tarjeta(
          titulo: 'Obra social',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DropdownButtonFormField<int>(
                value: _osIdx,
                isExpanded: true,
                decoration: const InputDecoration(isDense: true),
                items: [
                  for (var i = 0; i < _os.length; i++)
                    DropdownMenuItem<int>(
                      value: i,
                      child: Text(
                          '${_os[i].nombre}${_os[i].tipo.isNotEmpty ? ' (${_os[i].tipo})' : ''}',
                          overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _osIdx = v);
                },
              ),
              const SizedBox(height: 8),
              Text(
                'Valor UB ${_moneda.format(os.valorUb)}  ·  débito ${os.debitoPct.toStringAsFixed(1)} %  ·  plazo ${os.plazoDias} días  ·  inflación mensual usada ${infl.toStringAsFixed(1)} %',
                style: TextStyle(fontSize: 12, color: Colors.blueGrey.shade700),
              ),
              if (_osSinUb > 0)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    '$_osSinUb obra(s) social(es) con monto fijo y sin valor UB no se incluyen acá.',
                    style: TextStyle(fontSize: 11, color: Colors.blueGrey.shade500),
                  ),
                ),
            ],
          ),
        ),
        _tarjeta(
          titulo: 'Margen por determinación con esta obra social',
          nota:
              'Real = descontando la inflación durante el plazo de cobro. Las UB se toman del nomenclador por el código de la práctica; si no se encuentran, cargalas a mano y tocá Enter.',
          child: Column(
            children: [for (final d in dets) _filaDeterminacion(d, os)],
          ),
        ),
        _tarjeta(
          titulo: 'Margen real por obra social (todas)',
          child: _matriz(dets),
        ),
      ],
    );
  }

  Widget _filaDeterminacion(Determinacion d, _OsPago os) {
    final ub = _ubDe(d);
    final nominal = _margenOs(d, os, real: false);
    final real = _margenOs(d, os, real: true);
    final ing = _ingresoNeto(d, os, real: false);
    final costo = d.costoTotalUnit(widget.config);
    final barra = real == null ? 0.0 : (real < 0 ? 0.0 : (real > 100 ? 100.0 : real)) / 100.0;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(d.nombre,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.bold)),
              ),
              SizedBox(
                width: 78,
                child: TextFormField(
                  key: ValueKey('ub-${d.id}-${ub.toStringAsFixed(2)}'),
                  initialValue: ub > 0 ? ub.toString() : '',
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  textAlign: TextAlign.right,
                  decoration:
                      const InputDecoration(labelText: 'UB', isDense: true),
                  onFieldSubmitted: (v) async {
                    final n = _num(v);
                    setState(() {
                      if (n > 0) {
                        _ubPorDet[d.id] = n;
                      } else {
                        _ubPorDet.remove(d.id);
                      }
                    });
                    await _guardarUb();
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            ing == null
                ? 'Sin UB: ingresá las unidades bioquímicas para calcular.'
                : 'Ingreso neto ${_moneda.format(ing)}  ·  costo real ${_moneda.format(costo)}',
            style: TextStyle(fontSize: 11, color: Colors.blueGrey.shade600),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: barra,
                    minHeight: 8,
                    backgroundColor: Colors.blueGrey.shade100,
                    color: _colorMargen(real),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 150,
                child: Text(
                  'Nominal ${_pct(nominal)}  ·  Real ${_pct(real)}',
                  textAlign: TextAlign.right,
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: _colorMargen(real)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _matriz(List<Determinacion> dets) {
    final osMostradas = _os.take(6).toList();
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        columnSpacing: 16,
        headingRowHeight: 38,
        dataRowMinHeight: 34,
        dataRowMaxHeight: 40,
        columns: [
          const DataColumn(
              label: Text('Determinación',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold))),
          for (final o in osMostradas)
            DataColumn(
              label: Text(o.nombre,
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.bold)),
            ),
        ],
        rows: [
          for (final d in dets)
            DataRow(
              cells: [
                DataCell(SizedBox(
                  width: 150,
                  child: Text(d.nombre,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12)),
                )),
                for (final o in osMostradas)
                  DataCell(Builder(builder: (context) {
                    final m = _margenOs(d, o, real: true);
                    return Text(
                      _pct(m),
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: _colorMargen(m)),
                    );
                  })),
              ],
            ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Gráfico de líneas simple (sin dependencias externas)
// ---------------------------------------------------------------------------

class _LineChartPainter extends CustomPainter {
  final List<String> etiquetas;
  final List<_Serie> series;

  _LineChartPainter({required this.etiquetas, required this.series});

  String _fmt(double v) {
    final a = v.abs();
    if (a >= 1000000) return '${(v / 1000000).toStringAsFixed(1)} M';
    if (a >= 10000) return '${(v / 1000).toStringAsFixed(0)} k';
    if (a >= 1000) return '${(v / 1000).toStringAsFixed(1)} k';
    if (a >= 100) return v.toStringAsFixed(0);
    return v.toStringAsFixed(1);
  }

  void _texto(Canvas canvas, String t, Offset pos,
      {double size = 10, Color color = const Color(0xFF64748B), int align = 0}) {
    final tp = TextPainter(
      text: TextSpan(text: t, style: TextStyle(fontSize: size, color: color)),
      textDirection: ui.TextDirection.ltr,
    )..layout();
    double dx = pos.dx;
    if (align == 1) dx = pos.dx - tp.width / 2;
    if (align == 2) dx = pos.dx - tp.width;
    tp.paint(canvas, Offset(dx, pos.dy - tp.height / 2));
  }

  @override
  void paint(Canvas canvas, Size size) {
    const izq = 46.0;
    const der = 12.0;
    const arriba = 10.0;
    const abajo = 26.0;
    final w = size.width - izq - der;
    final h = size.height - arriba - abajo;
    if (w <= 0 || h <= 0 || etiquetas.isEmpty) return;

    var minV = double.infinity;
    var maxV = -double.infinity;
    for (final s in series) {
      for (final v in s.valores) {
        if (v != null && v.isFinite) {
          if (v < minV) minV = v;
          if (v > maxV) maxV = v;
        }
      }
    }
    if (!minV.isFinite || !maxV.isFinite) return;
    if ((maxV - minV).abs() < 1e-9) {
      final pad = maxV.abs() < 1e-9 ? 1.0 : maxV.abs() * 0.05;
      minV -= pad;
      maxV += pad;
    } else {
      final pad = (maxV - minV) * 0.08;
      minV -= pad;
      maxV += pad;
    }

    final grid = Paint()
      ..color = const Color(0xFFE2E8F0)
      ..strokeWidth = 1;
    for (var i = 0; i <= 4; i++) {
      final y = arriba + h * i / 4;
      canvas.drawLine(Offset(izq, y), Offset(izq + w, y), grid);
      final valor = maxV - (maxV - minV) * i / 4;
      _texto(canvas, _fmt(valor), Offset(izq - 6, y), align: 2);
    }

    final n = etiquetas.length;
    double xDe(int i) => n == 1 ? izq + w / 2 : izq + w * i / (n - 1);
    double yDe(double v) => arriba + h * (1 - (v - minV) / (maxV - minV));

    final paso = (n / 6).ceil() < 1 ? 1 : (n / 6).ceil();
    for (var i = 0; i < n; i += paso) {
      _texto(canvas, etiquetas[i], Offset(xDe(i), arriba + h + 14), align: 1, size: 9);
    }

    for (final s in series) {
      final linea = Paint()
        ..color = s.color
        ..strokeWidth = 2.2
        ..style = PaintingStyle.stroke;
      final punto = Paint()..color = s.color;
      Path? path;
      for (var i = 0; i < n && i < s.valores.length; i++) {
        final v = s.valores[i];
        if (v == null || !v.isFinite) {
          if (path != null) {
            canvas.drawPath(path, linea);
            path = null;
          }
          continue;
        }
        final p = Offset(xDe(i), yDe(v));
        if (path == null) {
          path = Path()..moveTo(p.dx, p.dy);
        } else {
          path.lineTo(p.dx, p.dy);
        }
        canvas.drawCircle(p, 3.2, punto);
      }
      if (path != null) canvas.drawPath(path, linea);
    }
  }

  @override
  bool shouldRepaint(covariant _LineChartPainter oldDelegate) => true;
}
