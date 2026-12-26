// BioCostos - Copyright (c) 2026 SW ASOCIADOS. Todos los derechos reservados.
// Software propietario: queda prohibida su copia, modificación, distribución o
// ingeniería inversa sin autorización escrita de SW ASOCIADOS.

import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat, NumberFormat;
import 'package:path_provider/path_provider.dart';

import '../models/aumentos.dart';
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
const String _archivoCfg = 'biocostos_tendencias_cfg.json';
const String _archivoSnap = 'biocostos_snapshots.json';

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

String _norm(String s) {
  var t = s.toLowerCase();
  const conTilde = 'áàäâéèëêíìïîóòöôúùüûñ';
  const sinTilde = 'aaaaeeeeiiiioooouuuun';
  for (var i = 0; i < conTilde.length; i++) {
    t = t.replaceAll(conTilde[i], sinTilde[i]);
  }
  return t.replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();
}

class _Aumento {
  final String nombre;
  final double pct;
  final String desde;
  final String hasta;
  final double precio0;
  final double precio1;

  _Aumento({
    required this.nombre,
    required this.pct,
    required this.desde,
    required this.hasta,
    required this.precio0,
    required this.precio1,
  });
}

class _OsPago {
  final String nombre;
  final String tipo;
  final double valorUb;
  final double debitoPct;
  final int plazoDias;
  final String formaPago;

  _OsPago({
    required this.nombre,
    required this.tipo,
    required this.valorUb,
    required this.debitoPct,
    required this.plazoDias,
    this.formaPago = '',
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
  double _meta = 25.0;
  double _simReactivos = 0.0;
  double _simUb = 0.0;
  Map<String, dynamic> _snapshots = {};
  AumentosMensuales _aum = AumentosMensuales();
  int _horizonte = 6;
  int _detMetodoIdx = 0;
  int _ultimoSnapshotN = -1;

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
    _tab = TabController(length: 5, vsync: this);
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
    final cfgJson = await _leerJson(_archivoCfg);
    final snapJson = await _leerJson(_archivoSnap);
    final aumentos = await AumentosMensuales.cargar();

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
          formaPago: (e['formaPago'] ?? '').toString(),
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

    var meta = 25.0;
    if (cfgJson is Map) {
      final v = _num(cfgJson['meta']);
      if (v > 0 && v < 100) meta = v;
    }
    final snaps = <String, dynamic>{};
    if (snapJson is Map) {
      snapJson.forEach((k, v) {
        snaps[k.toString()] = v;
      });
    }

    if (!mounted) return;
    setState(() {
      _meta = meta;
      _snapshots = snaps;
      _aum = aumentos;
      _mensual = mensual;
      _listas = listas;
      _os = osList;
      _osSinUb = sinUb;
      _ubPorDet = ub;
      if (_osIdx >= _os.length) _osIdx = 0;
      _cargando = false;
    });
    _registrarSnapshot();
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
    if (d.ub > 0) return d.ub;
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
    if (m >= _meta) return SWTheme.successGreen;
    if (m >= 5) return SWTheme.alertOrange;
    return SWTheme.dangerRed;
  }

  String _pct(double? v) => v == null ? '–' : '${v.toStringAsFixed(1)} %';

  // -------------------------------- UI ------------------------------------

  @override
  void didUpdateWidget(covariant TendenciasScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_cargando && widget.determinaciones.length != _ultimoSnapshotN) {
      _registrarSnapshot();
    }
  }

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
          isScrollable: true,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          indicatorColor: SWTheme.accentCyan,
          tabs: const [
            Tab(text: 'Resumen'),
            Tab(text: 'Evolución'),
            Tab(text: 'Obras sociales'),
            Tab(text: 'Simulador'),
            Tab(text: 'Proyección'),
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
                _tabSimulador(),
                _tabProyeccion(),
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
        _tarjetaAlertas(dets),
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
        _tarjetaProyeccion(dets),
        _tarjetaCompras(dets),
        _tarjetaMeta(),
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
        _tarjetaAumentos(),
        _tarjetaSnapshots(),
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
          'No hay obras sociales con valor UB cargado. Agregalas en la pestaña Obras soc., indicando el valor UB, el % de débito, el plazo y la forma de pago, y volvé a tocar actualizar.');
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
                'Valor UB ${_moneda.format(os.valorUb)}  ·  débito ${os.debitoPct.toStringAsFixed(1)} %  ·  plazo ${os.plazoDias} días${os.formaPago.isNotEmpty ? '  ·  ${os.formaPago}' : ''}  ·  inflación mensual usada ${infl.toStringAsFixed(1)} %',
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
        _tarjetaResumenOs(dets, os),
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
        _tarjetaMetodosDeCobro(dets),
        _tarjetaComparaOs(),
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
          if (_ubMinimo(d, os) != null)
            Text(
              'Valor UB mínimo para llegar al ${_meta.toStringAsFixed(0)} %: ${_moneda.format(_ubMinimo(d, os)!)} (hoy ${_moneda.format(os.valorUb)})',
              style: TextStyle(fontSize: 11, color: Colors.blueGrey.shade700),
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

  // ------------------------- métricas adicionales --------------------------

  double? _ubMinimo(Determinacion d, _OsPago os) {
    final ub = _ubDe(d);
    if (ub <= 0) return null;
    final debito =
        os.debitoPct < 0 ? 0.0 : (os.debitoPct > 100 ? 100.0 : os.debitoPct);
    final neto = 1.0 - debito / 100.0;
    final obj = 1.0 - _meta / 100.0;
    if (neto <= 0 || obj <= 0) return null;
    return d.costoTotalUnit(widget.config) / (ub * neto * obj);
  }

  double _vol(Determinacion d) =>
      d.volumenMensualEstimado > 0 ? d.volumenMensualEstimado.toDouble() : 1.0;

  Future<void> _guardarMeta() async {
    await _escribirJson(_archivoCfg, {'meta': _meta});
  }

  Future<void> _registrarSnapshot() async {
    final todas = widget.determinaciones;
    _ultimoSnapshotN = todas.length;
    final dets = todas.where((d) => d.arancelCobrado > 0).toList();
    if (dets.isEmpty) return;
    final cfg = widget.config;
    final prom =
        dets.map((d) => d.margenPct(cfg)).reduce((a, b) => a + b) / dets.length;
    final costo = dets.map((d) => d.costoTotalUnit(cfg)).reduce((a, b) => a + b) /
        dets.length;
    final mes = DateFormat('yyyy-MM').format(DateTime.now());
    _snapshots[mes] = {'margen': prom, 'costo': costo, 'n': dets.length};
    await _escribirJson(_archivoSnap, _snapshots);
    if (mounted) setState(() {});
  }

  Widget _filaDato(String etiqueta, String valor, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(etiqueta,
                style: TextStyle(fontSize: 12, color: Colors.blueGrey.shade700)),
          ),
          Text(valor,
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: color ?? SWTheme.primaryNavy)),
        ],
      ),
    );
  }

  Widget _tarjetaMeta() {
    return _tarjeta(
      titulo: 'Margen objetivo',
      nota:
          'Se usa para colorear los márgenes y para calcular el valor de UB mínimo en la pestaña Obras sociales.',
      child: SizedBox(
        width: 180,
        child: TextFormField(
          key: ValueKey('meta-${_meta.toStringAsFixed(1)}'),
          initialValue: _meta.toString(),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
              labelText: 'Margen objetivo (%)', isDense: true),
          onFieldSubmitted: (v) async {
            final n = _num(v);
            if (n > 0 && n < 100) {
              setState(() => _meta = n);
              await _guardarMeta();
            }
          },
        ),
      ),
    );
  }

  Widget _tarjetaProyeccion(List<Determinacion> dets) {
    final cfg = widget.config;
    var vol = 0.0;
    var fact = 0.0;
    var variable = 0.0;
    var costoTotal = 0.0;
    for (final d in dets) {
      final v = d.volumenMensualEstimado.toDouble();
      vol += v;
      fact += d.arancelCobrado * v;
      variable += (d.costoReactivoUnit + d.costoConsumibles) * v;
      costoTotal += d.costoTotalUnit(cfg) * v;
    }
    if (vol <= 0) {
      return _tarjeta(
        titulo: 'Proyección mensual',
        child: Text(
          'Cargá el volumen mensual estimado de cada determinación en el Catálogo para ver la facturación, el resultado y el punto de equilibrio del mes.',
          style: TextStyle(color: Colors.blueGrey.shade600, fontSize: 13),
        ),
      );
    }
    final resultado = fact - costoTotal;
    final margen = fact > 0 ? resultado / fact * 100.0 : 0.0;
    final factor = 1.0 + cfg.pctContingencia / 100.0;
    final fijos = (cfg.costosFijosMes + cfg.costoCceMes) * factor;
    final contribucionPorDet = (fact - variable * factor) / vol;
    final pe = contribucionPorDet > 0 ? fijos / contribucionPorDet : 0.0;
    final colorRes = resultado >= 0 ? SWTheme.successGreen : SWTheme.dangerRed;

    return _tarjeta(
      titulo: 'Proyección mensual',
      nota:
          'Con el arancel, el costo real y el volumen estimado de cada determinación.',
      child: Column(
        children: [
          _filaDato('Determinaciones por mes', vol.toStringAsFixed(0)),
          _filaDato('Facturación estimada', _moneda.format(fact)),
          _filaDato('Costo total estimado', _moneda.format(costoTotal)),
          _filaDato('Resultado estimado',
              '${_moneda.format(resultado)} (${margen.toStringAsFixed(1)} %)',
              color: colorRes),
          _filaDato(
            'Punto de equilibrio global',
            pe > 0 && pe.isFinite
                ? '${pe.ceil()} det./mes · ${vol >= pe ? 'superado' : 'no alcanzado'}'
                : 'sin datos suficientes',
            color: pe > 0 && vol >= pe ? SWTheme.successGreen : SWTheme.alertOrange,
          ),
        ],
      ),
    );
  }

  Widget _tarjetaCompras(List<Determinacion> dets) {
    final filas = <Map<String, dynamic>>[];
    var total = 0.0;
    for (final d in dets) {
      final vol = d.volumenMensualEstimado.toDouble();
      if (vol <= 0 || d.precioKit <= 0) continue;
      final kits = vol * (1.0 + d.tasaRepeticionPct / 100.0) / d.detUtiles;
      final costo = kits * d.precioKit;
      total += costo;
      filas.add({'n': d.nombre, 'k': kits, 'c': costo});
    }
    if (filas.isEmpty) {
      return _tarjeta(
        titulo: 'Compra mensual de reactivos',
        child: Text(
          'Cargá el volumen mensual y el precio del kit de cada determinación para estimar cuántos kits necesitás por mes.',
          style: TextStyle(color: Colors.blueGrey.shade600, fontSize: 13),
        ),
      );
    }
    filas.sort((a, b) => (b['c'] as double).compareTo(a['c'] as double));
    final mostradas = filas.take(12).toList();
    return _tarjeta(
      titulo: 'Compra mensual de reactivos',
      nota:
          'Kits por mes según volumen, repeticiones y determinaciones útiles por kit (después de calibración y controles). Redondeá hacia arriba al comprar.',
      child: Column(
        children: [
          _filaDato('Inversión mensual estimada', _moneda.format(total)),
          const Divider(height: 16),
          for (final r in mostradas)
            _filaDato(
              '${r['n']}  ·  ${(r['k'] as double).toStringAsFixed(1)} kits',
              _moneda.format(r['c'] as double),
            ),
          if (filas.length > mostradas.length)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'y ${filas.length - mostradas.length} determinaciones más',
                style: TextStyle(fontSize: 11, color: Colors.blueGrey.shade500),
              ),
            ),
        ],
      ),
    );
  }

  Widget _tarjetaSnapshots() {
    final meses = _snapshots.keys.toList()..sort();
    final valores = <double?>[];
    for (final m in meses) {
      final e = _snapshots[m];
      valores.add(e is Map ? _num(e['margen']) : null);
    }
    final series = <_Serie>[
      _Serie(nombre: 'Margen promedio (%)', color: _paleta[0], valores: valores),
      _Serie(
        nombre: 'Margen objetivo (%)',
        color: _paleta[1],
        valores: meses.map<double?>((_) => _meta).toList(),
      ),
    ];
    return _tarjeta(
      titulo: 'Tendencia del margen promedio',
      nota:
          'La app guarda sola el margen promedio de cada mes cuando la usás. Con 2 meses ya se dibuja.',
      child: meses.length < 2
          ? Text(
              meses.isEmpty
                  ? 'Todavía no hay meses registrados.'
                  : 'Hay un solo mes registrado (${meses.first}). Volvé el mes que viene para ver la tendencia.',
              style: TextStyle(color: Colors.blueGrey.shade600, fontSize: 13),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _leyenda(series),
                const SizedBox(height: 6),
                SizedBox(
                  height: 220,
                  width: double.infinity,
                  child: CustomPaint(
                    painter: _LineChartPainter(etiquetas: meses, series: series),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _tarjetaAumentos() {
    final grupos = <String, Map<String, double>>{};
    final nombres = <String, String>{};
    for (final l in _listas) {
      final prov = (l['nombreProveedor'] ?? 'Proveedor').toString();
      final per = (l['periodoMes'] ?? '').toString();
      final items = l['items'];
      if (items is! List) continue;
      for (final it in items) {
        if (it is! Map) continue;
        final desc = (it['descripcion'] ?? '').toString().trim();
        final precio = _num(it['precio']);
        if (desc.isEmpty || precio <= 0) continue;
        final clave = '$prov|${_norm(desc)}';
        nombres[clave] = '$prov · $desc';
        grupos.putIfAbsent(clave, () => <String, double>{})[per] = precio;
      }
    }
    final aumentos = <_Aumento>[];
    grupos.forEach((clave, porPeriodo) {
      if (porPeriodo.length < 2) return;
      final periodos = porPeriodo.keys.toList()..sort();
      final desde = periodos[periodos.length - 2];
      final hasta = periodos[periodos.length - 1];
      final p0 = porPeriodo[desde] ?? 0.0;
      final p1 = porPeriodo[hasta] ?? 0.0;
      if (p0 <= 0 || p1 <= 0) return;
      aumentos.add(_Aumento(
        nombre: nombres[clave] ?? clave,
        pct: (p1 / p0 - 1.0) * 100.0,
        desde: desde,
        hasta: hasta,
        precio0: p0,
        precio1: p1,
      ));
    });
    if (aumentos.isEmpty) {
      return _tarjeta(
        titulo: 'Aumentos de insumos',
        child: Text(
          'Cuando cargues la lista de un proveedor en dos períodos distintos, acá vas a ver qué reactivos subieron más.',
          style: TextStyle(color: Colors.blueGrey.shade600, fontSize: 13),
        ),
      );
    }
    aumentos.sort((a, b) => b.pct.compareTo(a.pct));
    final prom =
        aumentos.map((a) => a.pct).reduce((a, b) => a + b) / aumentos.length;
    return _tarjeta(
      titulo: 'Aumentos de insumos',
      nota:
          'Variación entre las dos últimas listas cargadas de cada proveedor. Promedio: ${prom.toStringAsFixed(1)} % en ${aumentos.length} productos.',
      child: Column(
        children: [
          for (final a in aumentos.take(10))
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(a.nombre,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 12, fontWeight: FontWeight.w600)),
                        Text(
                          '${a.desde} ${_moneda.format(a.precio0)}  →  ${a.hasta} ${_moneda.format(a.precio1)}',
                          style: TextStyle(
                              fontSize: 10, color: Colors.blueGrey.shade500),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '${a.pct >= 0 ? '+' : ''}${a.pct.toStringAsFixed(1)} %',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: a.pct > 0 ? SWTheme.dangerRed : SWTheme.successGreen,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _tarjetaResumenOs(List<Determinacion> dets, _OsPago os) {
    var ingNom = 0.0;
    var ingReal = 0.0;
    var costo = 0.0;
    var ubVol = 0.0;
    var n = 0;
    for (final d in dets) {
      final ing = _ingresoNeto(d, os, real: false);
      final ingR = _ingresoNeto(d, os, real: true);
      if (ing == null || ingR == null) continue;
      final v = _vol(d);
      ingNom += ing * v;
      ingReal += ingR * v;
      costo += d.costoTotalUnit(widget.config) * v;
      ubVol += _ubDe(d) * v;
      n++;
    }
    if (n == 0) {
      return _tarjeta(
        titulo: 'Resumen con esta obra social',
        child: Text(
          'Ninguna determinación tiene UB asignadas todavía.',
          style: TextStyle(color: Colors.blueGrey.shade600, fontSize: 13),
        ),
      );
    }
    final mNom = ingNom > 0 ? (ingNom - costo) / ingNom * 100.0 : 0.0;
    final mReal = ingReal > 0 ? (ingReal - costo) / ingReal * 100.0 : 0.0;
    final debito =
        os.debitoPct < 0 ? 0.0 : (os.debitoPct > 100 ? 100.0 : os.debitoPct);
    final neto = 1.0 - debito / 100.0;
    final obj = 1.0 - _meta / 100.0;
    final ubReq =
        (neto > 0 && obj > 0 && ubVol > 0) ? costo / (neto * obj * ubVol) : null;
    final dif = (ubReq != null && os.valorUb > 0)
        ? (ubReq / os.valorUb - 1.0) * 100.0
        : null;

    return _tarjeta(
      titulo: 'Resumen con ${os.nombre}',
      nota: 'Promedio ponderado por el volumen mensual de $n determinaciones.',
      child: Column(
        children: [
          _filaDato('Margen nominal', _pct(mNom), color: _colorMargen(mNom)),
          _filaDato('Margen real (con inflación y plazo)', _pct(mReal),
              color: _colorMargen(mReal)),
          _filaDato('Valor del UB que paga', _moneda.format(os.valorUb)),
          if (ubReq != null)
            _filaDato(
              'UB necesario para el ${_meta.toStringAsFixed(0)} %',
              '${_moneda.format(ubReq)}${dif != null ? ' (${dif >= 0 ? '+' : ''}${dif.toStringAsFixed(1)} %)' : ''}',
              color: (dif != null && dif > 0)
                  ? SWTheme.alertOrange
                  : SWTheme.successGreen,
            ),
        ],
      ),
    );
  }

  Widget _barraProporcional(double valor, double maximo, Color color) {
    final f = maximo > 0 ? math.min(1.0, math.max(0.0, valor / maximo)) : 0.0;
    return ClipRRect(
      borderRadius: BorderRadius.circular(3),
      child: Stack(
        children: [
          Container(height: 8, color: Colors.blueGrey.shade100),
          FractionallySizedBox(
            widthFactor: f,
            child: Container(height: 8, color: color),
          ),
        ],
      ),
    );
  }

  Widget _tarjetaComparaOs() {
    final infl = _inflacionMensual();
    final netos = <double>[];
    final reales = <double>[];
    for (final o in _os) {
      final debito =
          o.debitoPct < 0 ? 0.0 : (o.debitoPct > 100 ? 100.0 : o.debitoPct);
      final neto = o.valorUb * (1.0 - debito / 100.0);
      final factor = math.pow(1.0 + infl / 100.0, o.plazoDias / 30.0);
      netos.add(neto);
      reales.add(factor > 0 ? neto / factor : neto);
    }
    final maximo = netos.isEmpty ? 0.0 : netos.reduce(math.max);
    return _tarjeta(
      titulo: 'Qué paga cada obra social por UB',
      nota:
          'Barra azul: valor neto después del débito. Barra naranja: valor real, descontando la inflación durante el plazo de cobro.',
      child: Column(
        children: [
          for (var i = 0; i < _os.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '${_os[i].nombre}  ·  ${_os[i].plazoDias} días${_os[i].formaPago.isNotEmpty ? '  ·  ${_os[i].formaPago}' : ''}',
                    style: const TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 3),
                  _barraProporcional(netos[i], maximo, _paleta[0]),
                  const SizedBox(height: 3),
                  _barraProporcional(reales[i], maximo, _paleta[1]),
                  const SizedBox(height: 2),
                  Text(
                    'neto ${_moneda.format(netos[i])}  ·  real ${_moneda.format(reales[i])}',
                    style: TextStyle(fontSize: 10, color: Colors.blueGrey.shade600),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  // ----------------------------- pestaña Simulador -------------------------

  double _costoSimulado(Determinacion d, double rx) {
    final cfg = widget.config;
    final subtotal = d.costoReactivoUnit * (1.0 + rx / 100.0) +
        d.costoConsumibles +
        d.costoCalidadUnit(cfg) +
        d.costoFijoUnit(cfg);
    return subtotal * (1.0 + cfg.pctContingencia / 100.0);
  }

  double _margenSimulado(Determinacion d, double rx, double ubPct) {
    final ar = d.arancelCobrado * (1.0 + ubPct / 100.0);
    if (ar <= 0) return 0.0;
    return (ar - _costoSimulado(d, rx)) / ar * 100.0;
  }

  Widget _tabSimulador() {
    final dets = widget.determinaciones.where((d) => d.arancelCobrado > 0).toList();
    if (dets.isEmpty) {
      return _vacio(
          'Cargá determinaciones con arancel en el Catálogo para simular qué pasa si suben los reactivos o el valor del UB.');
    }
    double promedio(double rx, double ubPct) =>
        dets.map((d) => _margenSimulado(d, rx, ubPct)).reduce((a, b) => a + b) /
        dets.length;

    final base = promedio(0.0, 0.0);
    final sim = promedio(_simReactivos, _simUb);
    final bajoBase = dets.where((d) => _margenSimulado(d, 0.0, 0.0) < _meta).length;
    final bajoSim =
        dets.where((d) => _margenSimulado(d, _simReactivos, _simUb) < _meta).length;

    var lo = -50.0;
    var hi = 300.0;
    for (var i = 0; i < 40; i++) {
      final mid = (lo + hi) / 2.0;
      if (promedio(_simReactivos, mid) < base) {
        lo = mid;
      } else {
        hi = mid;
      }
    }
    final necesario = (lo + hi) / 2.0;

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        _tarjeta(
          titulo: 'Simulador',
          nota:
              'Probá qué pasa con el margen si suben los reactivos (por ejemplo por el dólar) o si cambia el valor del UB.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Reactivos: ${_simReactivos >= 0 ? '+' : ''}${_simReactivos.toStringAsFixed(0)} %',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              Slider(
                value: _simReactivos,
                min: -20,
                max: 100,
                divisions: 120,
                label: '${_simReactivos.toStringAsFixed(0)} %',
                onChanged: (v) => setState(() => _simReactivos = v),
              ),
              Text('Valor del UB / aranceles: ${_simUb >= 0 ? '+' : ''}${_simUb.toStringAsFixed(0)} %',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              Slider(
                value: _simUb,
                min: -20,
                max: 100,
                divisions: 120,
                label: '${_simUb.toStringAsFixed(0)} %',
                onChanged: (v) => setState(() => _simUb = v),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => setState(() {
                    _simReactivos = 0.0;
                    _simUb = 0.0;
                  }),
                  child: const Text('Restablecer'),
                ),
              ),
            ],
          ),
        ),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            _kpi('Margen promedio actual', _pct(base), color: _colorMargen(base)),
            _kpi('Margen promedio simulado', _pct(sim), color: _colorMargen(sim)),
            _kpi('Bajo el objetivo (actual)', '$bajoBase de ${dets.length}'),
            _kpi('Bajo el objetivo (simulado)', '$bajoSim de ${dets.length}',
                color: bajoSim > bajoBase ? SWTheme.dangerRed : SWTheme.successGreen),
          ],
        ),
        const SizedBox(height: 12),
        _tarjeta(
          titulo: 'Para mantener el margen',
          child: Text(
            'Con reactivos ${_simReactivos >= 0 ? '+' : ''}${_simReactivos.toStringAsFixed(0)} %, el valor del UB (y los aranceles) tendría que cambiar ${necesario >= 0 ? '+' : ''}${necesario.toStringAsFixed(1)} % para conservar el margen promedio actual de ${_pct(base)}.',
            style: const TextStyle(fontSize: 13),
          ),
        ),
        _tarjeta(
          titulo: 'Margen por determinación',
          child: Column(
            children: [
              for (final d in dets)
                Builder(builder: (context) {
                  final m0 = _margenSimulado(d, 0.0, 0.0);
                  final m1 = _margenSimulado(d, _simReactivos, _simUb);
                  return _filaDato(
                    d.nombre,
                    '${_pct(m0)} → ${_pct(m1)}',
                    color: _colorMargen(m1),
                  );
                }),
            ],
          ),
        ),
      ],
    );
  }

  // --------------------- contado, métodos de cobro y proyección ------------

  Widget _tarjetaAlertas(List<Determinacion> dets) {
    final perdidas = <String>[];
    final bajas = <String>[];
    for (final d in dets) {
      final valores = <double>[];
      final nombres = <String>[];
      final mc = _margenContado(d);
      if (mc != null) {
        valores.add(mc);
        nombres.add('contado');
      }
      for (final o in _os) {
        final m = _margenOs(d, o, real: true);
        if (m != null) {
          valores.add(m);
          nombres.add(o.nombre);
        }
      }
      if (valores.isEmpty) continue;
      var k = 0;
      for (var i = 1; i < valores.length; i++) {
        if (valores[i] < valores[k]) k = i;
      }
      final txt = '${d.nombre}: ${valores[k].toStringAsFixed(1)} % con ${nombres[k]}';
      if (valores[k] < 0) {
        perdidas.add(txt);
      } else if (valores[k] < _meta) {
        bajas.add(txt);
      }
    }
    if (perdidas.isEmpty && bajas.isEmpty) {
      return _tarjeta(
        titulo: 'Alertas de rentabilidad',
        child: Row(
          children: [
            const Icon(Icons.check_circle, color: SWTheme.successGreen, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Ninguna determinación pierde dinero ni queda bajo el margen objetivo (${_meta.toStringAsFixed(0)} %).',
                style: const TextStyle(fontSize: 12),
              ),
            ),
          ],
        ),
      );
    }
    final color = perdidas.isNotEmpty ? SWTheme.dangerRed : SWTheme.alertOrange;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: color),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  perdidas.isNotEmpty
                      ? 'Alerta: ${perdidas.length} analito(s) NO RENTABLE(S)'
                      : 'Atención: ${bajas.length} analito(s) con margen bajo',
                  style: TextStyle(
                      fontSize: 14, fontWeight: FontWeight.bold, color: color),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          for (final t in perdidas)
            Text('⛔ $t',
                style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: SWTheme.dangerRed)),
          for (final t in bajas)
            Text('⚠ $t (objetivo ${_meta.toStringAsFixed(0)} %)',
                style: const TextStyle(fontSize: 12)),
          const SizedBox(height: 4),
          Text(
            'Margen real: incluye inflación y plazo de cobro de cada obra social. Se toma el peor método de cobro de cada analito.',
            style: TextStyle(fontSize: 10, color: Colors.blueGrey.shade600),
          ),
        ],
      ),
    );
  }

  double? _margenContado(Determinacion d) {
    final c = d.precioContado;
    if (c <= 0) return null;
    return (c - d.costoTotalUnit(widget.config)) / c * 100.0;
  }

  Widget _tarjetaMetodosDeCobro(List<Determinacion> dets) {
    if (dets.isEmpty) return const SizedBox.shrink();
    final idx = _detMetodoIdx < dets.length ? _detMetodoIdx : 0;
    final d = dets[idx];
    final nombres = <String>[];
    final valores = <double>[];
    final detalles = <String>[];

    final mc = _margenContado(d);
    if (mc != null) {
      nombres.add('Contado / particular');
      valores.add(mc);
      detalles.add('cobra ${_moneda.format(d.precioContado)} en el momento');
    }
    for (final o in _os) {
      final mr = _margenOs(d, o, real: true);
      final ing = _ingresoNeto(d, o, real: false);
      if (mr == null || ing == null) continue;
      nombres.add(o.nombre);
      valores.add(mr);
      detalles.add(
          'cobra ${_moneda.format(ing)} a ${o.plazoDias} días${o.formaPago.isNotEmpty ? ' · ${o.formaPago}' : ''}');
    }
    var maximo = 1.0;
    for (final v in valores) {
      if (v.abs() > maximo) maximo = v.abs();
    }

    return _tarjeta(
      titulo: 'Diferencia por método de cobro',
      nota:
          'Margen real de una determinación según cómo se cobra: contado u obra social (con inflación y plazo).',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DropdownButtonFormField<int>(
            value: idx,
            isExpanded: true,
            decoration:
                const InputDecoration(labelText: 'Determinación', isDense: true),
            items: [
              for (var i = 0; i < dets.length; i++)
                DropdownMenuItem<int>(
                  value: i,
                  child: Text(dets[i].nombre, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (v) {
              if (v != null) setState(() => _detMetodoIdx = v);
            },
          ),
          const SizedBox(height: 10),
          if (nombres.isEmpty)
            Text(
              'Cargá el precio contado y las UB de esta determinación (en el Catálogo) para comparar los métodos de cobro.',
              style: TextStyle(fontSize: 12, color: Colors.blueGrey.shade600),
            ),
          for (var i = 0; i < nombres.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(nombres[i],
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 12, fontWeight: FontWeight.w600)),
                      ),
                      Text(
                        '${valores[i].toStringAsFixed(1)} %'
                        '${(mc != null && i > 0) ? '  (${(valores[i] - mc) >= 0 ? '+' : ''}${(valores[i] - mc).toStringAsFixed(1)} pts vs contado)' : ''}',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: _colorMargen(valores[i])),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  _barraProporcional(
                      math.max(0.0, valores[i]), maximo, _colorMargen(valores[i])),
                  const SizedBox(height: 2),
                  Text(detalles[i],
                      style: TextStyle(
                          fontSize: 10, color: Colors.blueGrey.shade500)),
                ],
              ),
            ),
        ],
      ),
    );
  }

  double _costoProyectado(Determinacion d, int m) {
    final cfg = widget.config;
    final r = _aum.pctLista(d.proveedor) / 100.0;
    final react = d.costoReactivoUnit * math.pow(1.0 + r, m);
    final sub = react +
        d.costoConsumibles +
        d.costoCalidadUnit(cfg) +
        d.costoFijoUnit(cfg);
    return sub * (1.0 + cfg.pctContingencia / 100.0);
  }

  double? _margenProyContado(Determinacion d, int m) {
    final c0 = d.precioContado;
    if (c0 <= 0) return null;
    final ing = c0 * math.pow(1.0 + _aum.contado / 100.0, m);
    if (ing <= 0) return null;
    return (ing - _costoProyectado(d, m)) / ing * 100.0;
  }

  double? _margenProyOs(Determinacion d, _OsPago os, int m) {
    final ub = _ubDe(d);
    if (ub <= 0) return null;
    final deb =
        os.debitoPct < 0 ? 0.0 : (os.debitoPct > 100 ? 100.0 : os.debitoPct);
    final r = _aum.pctUb(os.nombre) / 100.0;
    var ing = ub * os.valorUb * math.pow(1.0 + r, m) * (1.0 - deb / 100.0);
    final factor =
        math.pow(1.0 + _inflacionMensual() / 100.0, os.plazoDias / 30.0);
    if (factor > 0) ing = ing / factor;
    if (ing <= 0) return null;
    return (ing - _costoProyectado(d, m)) / ing * 100.0;
  }

  double? _promedioNullable(Iterable<double?> xs) {
    final v = xs.whereType<double>().toList();
    if (v.isEmpty) return null;
    return v.reduce((a, b) => a + b) / v.length;
  }

  Widget _tabProyeccion() {
    final dets = widget.determinaciones;
    if (dets.isEmpty) {
      return _vacio(
          'Cargá determinaciones en el Catálogo para proyectar costos y rentabilidad mes a mes.');
    }
    final h = _horizonte;
    final etiquetas = <String>['Hoy', for (var m = 1; m <= h; m++) '+$m'];

    final costos = <double>[];
    final contado = <double?>[];
    final osPromedio = <double?>[];
    for (var m = 0; m <= h; m++) {
      costos.add(dets.map((d) => _costoProyectado(d, m)).reduce((a, b) => a + b) /
          dets.length);
      contado.add(_promedioNullable(dets.map((d) => _margenProyContado(d, m))));
      final porOs = <double?>[];
      for (final os in _os) {
        porOs.addAll(dets.map((d) => _margenProyOs(d, os, m)));
      }
      osPromedio.add(_promedioNullable(porOs));
    }

    const colores = [0, 1, 3, 4, 5];
    final series = <_Serie>[];
    if (contado.any((v) => v != null)) {
      series.add(_Serie(nombre: 'Contado', color: _paleta[2], valores: contado));
    }
    var k = 0;
    for (final os in _os.take(5)) {
      final vals = <double?>[
        for (var m = 0; m <= h; m++)
          _promedioNullable(dets.map((d) => _margenProyOs(d, os, m))),
      ];
      if (vals.any((v) => v != null)) {
        series.add(_Serie(
          nombre: os.nombre,
          color: _paleta[colores[k % colores.length]],
          valores: vals,
        ));
      }
      k++;
    }

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        _tarjeta(
          titulo: 'Proyección mensual',
          nota: _aum.hayAumentos
              ? 'Usa los aumentos que cargaste en Catálogo, Aumentos %: listas de precios, valor del UB y precio contado.'
              : 'Todavía no cargaste aumentos. En Catálogo, botón Aumentos %, ponés el % mensual de cada lista de precios, del UB y del contado.',
          child: Wrap(
            spacing: 8,
            children: [
              for (final n in const [3, 6, 12])
                ChoiceChip(
                  label: Text('$n meses'),
                  selected: _horizonte == n,
                  onSelected: (_) => setState(() => _horizonte = n),
                ),
            ],
          ),
        ),
        _tarjeta(
          titulo: 'Margen real proyectado por método de cobro',
          nota:
              'Promedio de todas las determinaciones. Las obras sociales usan UB × valor del UB, con débito, plazo e inflación.',
          child: series.isEmpty
              ? Text(
                  'Cargá el precio contado o las UB y las obras sociales para ver las líneas.',
                  style:
                      TextStyle(fontSize: 12, color: Colors.blueGrey.shade600),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _leyenda(series),
                    const SizedBox(height: 6),
                    SizedBox(
                      height: 240,
                      width: double.infinity,
                      child: CustomPaint(
                        painter: _LineChartPainter(
                            etiquetas: etiquetas, series: series),
                      ),
                    ),
                  ],
                ),
        ),
        _tarjeta(
          titulo: 'Costo y margen mes a mes',
          child: Column(
            children: [
              for (var m = 0; m <= h; m++)
                _filaDato(
                  m == 0 ? 'Hoy' : 'Dentro de $m ${m == 1 ? 'mes' : 'meses'}',
                  'costo ${_moneda.format(costos[m])}'
                  '${contado[m] != null ? '  ·  contado ${contado[m]!.toStringAsFixed(1)} %' : ''}'
                  '${osPromedio[m] != null ? '  ·  obras sociales ${osPromedio[m]!.toStringAsFixed(1)} %' : ''}',
                  color: _colorMargen(osPromedio[m] ?? contado[m]),
                ),
            ],
          ),
        ),
      ],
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
          const DataColumn(
              label: Text('Contado',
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
                DataCell(Builder(builder: (context) {
                  final mc = _margenContado(d);
                  return Text(
                    _pct(mc),
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: _colorMargen(mc)),
                  );
                })),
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
