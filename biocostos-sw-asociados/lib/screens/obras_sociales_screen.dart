// BioCostos - Copyright (c) 2026 SW ASOCIADOS. Todos los derechos reservados.
// Software propietario: queda prohibida su copia, modificación, distribución o
// ingeniería inversa sin autorización escrita de SW ASOCIADOS.

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:excel/excel.dart' as xl;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:path_provider/path_provider.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart' as sf_pdf;

import '../theme/app_theme.dart';

// ---------------------------------------------------------------------------
// Obras sociales: valor del UB, % de débito, plazo y forma de pago.
// Se guarda en el archivo biocostos_obras_sociales_pagos.json, que también
// leen el Catálogo (para calcular el arancel) y la pestaña Tendencias.
// ---------------------------------------------------------------------------

const List<String> _padronBase = [
  'PAMI (INSSJP)',
  'OSDE',
  'Swiss Medical',
  'Galeno',
  'IOMA',
  'APROSS',
  'DOSEP',
  'IOSFA',
  'OSECAC',
  'UPCN',
  'OSPE',
  'Accord Salud',
  'Medifé',
  'OMINT',
  'Sancor Salud',
  'Prevención Salud',
  'Jerárquicos Salud',
  'Unión Personal',
  'OSPJN',
  'DASPU / Universitaria',
];

const List<String> _tiposCobertura = [
  'Nacional / Prepaga',
  'Provincial',
  'Particular',
];

double _aNumero(dynamic raw) {
  if (raw == null) return 0.0;
  if (raw is num) return raw.toDouble().isFinite ? raw.toDouble() : 0.0;
  var s = raw
      .toString()
      .trim()
      .replaceAll('\$', '')
      .replaceAll('%', '')
      .replaceAll(' ', '');
  if (s.isEmpty) return 0.0;
  if (RegExp(r'^\d{1,3}(\.\d{3})+(,\d+)?$').hasMatch(s)) {
    s = s.replaceAll('.', '').replaceAll(',', '.');
  } else if (RegExp(r'^\d{1,3}(,\d{3})+(\.\d+)?$').hasMatch(s)) {
    s = s.replaceAll(',', '');
  } else {
    s = s.replaceAll(',', '.');
  }
  final d = double.tryParse(s) ?? 0.0;
  return d.isFinite ? d : 0.0;
}

class ObraSocialPago {
  final String id;
  String obraSocial;
  String tipo;
  String provincia;
  String practica;
  double valorUb;
  double montoPagadoDirecto;
  double debitoPct;
  int plazoDias;
  String formaPago;

  ObraSocialPago({
    required this.id,
    required this.obraSocial,
    this.tipo = 'Nacional / Prepaga',
    this.provincia = '',
    this.practica = 'Arancel / NBU',
    this.valorUb = 0.0,
    this.montoPagadoDirecto = 0.0,
    this.debitoPct = 0.0,
    this.plazoDias = 30,
    this.formaPago = '',
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'obraSocial': obraSocial,
        'tipo': tipo,
        'provincia': provincia,
        'practica': practica,
        'valorUb': valorUb,
        'ub': 0.0,
        'montoPagadoDirecto': montoPagadoDirecto,
        'debitoPct': debitoPct,
        'plazoDias': plazoDias,
        'formaPago': formaPago,
      };

  factory ObraSocialPago.fromJson(Map<String, dynamic> j) => ObraSocialPago(
        id: (j['id'] ?? DateTime.now().microsecondsSinceEpoch.toString())
            .toString(),
        obraSocial: (j['obraSocial'] ?? 'Obra social').toString(),
        tipo: (j['tipo'] ?? 'Nacional / Prepaga').toString(),
        provincia: (j['provincia'] ?? '').toString(),
        practica: (j['practica'] ?? 'Arancel / NBU').toString(),
        valorUb: _aNumero(j['valorUb']),
        montoPagadoDirecto: _aNumero(j['montoPagadoDirecto']),
        debitoPct: _aNumero(j['debitoPct']),
        plazoDias: _aNumero(j['plazoDias']).round(),
        formaPago: (j['formaPago'] ?? '').toString(),
      );

  static const String archivo = 'biocostos_obras_sociales_pagos.json';

  static Future<File> _file() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/$archivo');
  }

  static Future<List<ObraSocialPago>> cargarTodas() async {
    final res = <ObraSocialPago>[];
    try {
      final f = await _file();
      if (await f.exists()) {
        final data = jsonDecode(await f.readAsString());
        if (data is List) {
          for (final e in data) {
            if (e is Map) {
              res.add(ObraSocialPago.fromJson(Map<String, dynamic>.from(e)));
            }
          }
        }
      }
    } catch (_) {}
    return res;
  }

  static Future<void> guardarTodas(List<ObraSocialPago> lista) async {
    try {
      final f = await _file();
      await f.writeAsString(
        jsonEncode(lista.map((o) => o.toJson()).toList()),
        flush: true,
      );
    } catch (_) {}
  }
}

class ObrasSocialesScreen extends StatefulWidget {
  const ObrasSocialesScreen({super.key});

  @override
  State<ObrasSocialesScreen> createState() => _ObrasSocialesScreenState();
}

class _ObrasSocialesScreenState extends State<ObrasSocialesScreen> {
  List<ObraSocialPago> _lista = [];
  bool _cargando = true;
  bool _importando = false;
  String _busqueda = '';
  String? _mensaje;

  final NumberFormat _moneda =
      NumberFormat.currency(locale: 'es_AR', symbol: '\$', decimalDigits: 0);

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    final l = await ObraSocialPago.cargarTodas();
    if (!mounted) return;
    setState(() {
      _lista = l;
      _cargando = false;
    });
  }

  Future<void> _guardar() async {
    await ObraSocialPago.guardarTodas(_lista);
  }

  // ------------------------------ diálogo ----------------------------------

  void _abrirDialogo({ObraSocialPago? editar, String? nombreInicial}) {
    final nombreCtrl = TextEditingController(
        text: editar?.obraSocial ?? nombreInicial ?? '');
    final provinciaCtrl = TextEditingController(text: editar?.provincia ?? '');
    final valorUbCtrl = TextEditingController(
        text: editar != null && editar.valorUb > 0
            ? editar.valorUb.toString()
            : '');
    final debitoCtrl = TextEditingController(
        text: editar != null ? editar.debitoPct.toString() : '3.0');
    final plazoCtrl = TextEditingController(
        text: editar != null ? editar.plazoDias.toString() : '30');
    final formaPagoCtrl =
        TextEditingController(text: editar?.formaPago ?? '');
    String tipo = editar?.tipo ?? 'Nacional / Prepaga';
    if (!_tiposCobertura.contains(tipo)) tipo = 'Nacional / Prepaga';

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDlg) => AlertDialog(
          title: Text(editar == null ? 'Agregar obra social' : 'Editar obra social'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  value: tipo,
                  decoration:
                      const InputDecoration(labelText: 'Tipo de cobertura'),
                  items: _tiposCobertura
                      .map((t) => DropdownMenuItem<String>(
                            value: t,
                            child: Text(t),
                          ))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setDlg(() => tipo = v);
                  },
                ),
                const SizedBox(height: 8),
                Autocomplete<String>(
                  initialValue: TextEditingValue(text: nombreCtrl.text),
                  optionsBuilder: (TextEditingValue v) {
                    final q = v.text.trim().toLowerCase();
                    if (q.isEmpty) return _padronBase.take(8);
                    return _padronBase
                        .where((o) => o.toLowerCase().contains(q));
                  },
                  fieldViewBuilder: (ctx2, ctrl, node, onSubmit) {
                    return TextField(
                      controller: ctrl,
                      focusNode: node,
                      onChanged: (v) => nombreCtrl.text = v,
                      decoration: const InputDecoration(
                        labelText: 'Obra social / prepaga *',
                        hintText: 'Ej: OSDE, PAMI, IOSEP, IPSS...',
                      ),
                    );
                  },
                  onSelected: (sel) => nombreCtrl.text = sel,
                ),
                if (tipo == 'Provincial') ...[
                  const SizedBox(height: 8),
                  TextField(
                    controller: provinciaCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Provincia / jurisdicción',
                      hintText: 'Ej: Santiago del Estero',
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                TextField(
                  controller: valorUbCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Valor del UB que paga (\$) *',
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: debitoCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration:
                            const InputDecoration(labelText: '% de débito'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: plazoCtrl,
                        keyboardType: TextInputType.number,
                        decoration:
                            const InputDecoration(labelText: 'Plazo (días)'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: formaPagoCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Forma de pago',
                    hintText: 'Ej: transferencia, cheque, débito mensual',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              style:
                  ElevatedButton.styleFrom(backgroundColor: SWTheme.primaryBlue),
              onPressed: () async {
                final nombre = nombreCtrl.text.trim();
                final valorUb = _aNumero(valorUbCtrl.text);
                if (nombre.isEmpty || valorUb <= 0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Completá el nombre y el valor del UB.'),
                    ),
                  );
                  return;
                }
                final plazo = int.tryParse(plazoCtrl.text.trim()) ?? 30;
                setState(() {
                  if (editar != null) {
                    editar.obraSocial = nombre;
                    editar.tipo = tipo;
                    editar.provincia = provinciaCtrl.text.trim();
                    editar.valorUb = valorUb;
                    editar.debitoPct = _aNumero(debitoCtrl.text);
                    editar.plazoDias = plazo;
                    editar.formaPago = formaPagoCtrl.text.trim();
                  } else {
                    _lista.insert(
                      0,
                      ObraSocialPago(
                        id: DateTime.now().microsecondsSinceEpoch.toString(),
                        obraSocial: nombre,
                        tipo: tipo,
                        provincia: provinciaCtrl.text.trim(),
                        valorUb: valorUb,
                        debitoPct: _aNumero(debitoCtrl.text),
                        plazoDias: plazo,
                        formaPago: formaPagoCtrl.text.trim(),
                      ),
                    );
                  }
                });
                await _guardar();
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Guardar',
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _eliminar(ObraSocialPago o) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar obra social'),
        content: Text('¿Eliminar "${o.obraSocial}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Eliminar',
                style: TextStyle(color: SWTheme.dangerRed)),
          ),
        ],
      ),
    );
    if (ok == true) {
      setState(() => _lista.removeWhere((x) => x.id == o.id));
      await _guardar();
    }
  }

  // ------------------------------ importación ------------------------------

  Future<void> _importar() async {
    if (_importando) return;
    setState(() => _importando = true);
    try {
      final result = await FilePicker.platform.pickFiles(
        dialogTitle: 'Archivo de valores por obra social (CSV / XLSX / PDF)',
        type: FileType.custom,
        allowedExtensions: ['csv', 'xlsx', 'xls', 'pdf'],
        allowMultiple: false,
        withData: true,
      );
      if (result == null || result.files.isEmpty) {
        if (mounted) setState(() => _importando = false);
        return;
      }
      final archivo = result.files.single;
      final ext = (archivo.extension ?? '').toLowerCase();
      Uint8List? bytes = archivo.bytes;
      if (bytes == null && archivo.path != null) {
        final f = File(archivo.path!);
        if (await f.exists()) bytes = await f.readAsBytes();
      }
      if (bytes == null || bytes.isEmpty) {
        if (!mounted) return;
        setState(() {
          _importando = false;
          _mensaje = 'No se pudo leer "${archivo.name}".';
        });
        return;
      }

      final filas = <List<String>>[];
      if (ext == 'csv') {
        final contenido = utf8.decode(bytes, allowMalformed: true);
        for (final linea in const LineSplitter().convert(contenido)) {
          final l = linea.trim();
          if (l.isEmpty) continue;
          final sep = l.contains(';') ? ';' : ',';
          filas.add(l.split(sep).map((e) => e.trim()).toList());
        }
      } else if (ext == 'xlsx' || ext == 'xls') {
        final excel = xl.Excel.decodeBytes(bytes);
        for (final key in excel.tables.keys) {
          final sheet = excel.tables[key];
          if (sheet == null) continue;
          for (final row in sheet.rows) {
            final parts =
                row.map((c) => (c?.value?.toString() ?? '').trim()).toList();
            if (parts.every((p) => p.isEmpty)) continue;
            filas.add(parts);
          }
          if (filas.isNotEmpty) break;
        }
      } else if (ext == 'pdf') {
        final doc = sf_pdf.PdfDocument(inputBytes: bytes);
        final texto = sf_pdf.PdfTextExtractor(doc).extractText();
        doc.dispose();
        for (final linea in const LineSplitter().convert(texto)) {
          final l = linea.trim();
          if (l.isEmpty) continue;
          final partes = l.split(RegExp(r'\s{2,}|\t|;'));
          if (partes.length >= 2) filas.add(partes);
        }
      }

      // Formato esperado: Obra social ; Valor UB ; % débito ; Plazo (días) ; Forma de pago
      final cargadas = <ObraSocialPago>[];
      for (final c in filas) {
        if (c.isEmpty) continue;
        final nombre = c[0].trim();
        if (nombre.isEmpty || _aNumero(nombre) > 0) continue;
        final numeros = <double>[];
        String forma = '';
        for (var k = 1; k < c.length; k++) {
          final n = _aNumero(c[k]);
          if (n > 0) {
            numeros.add(n);
          } else if (c[k].trim().isNotEmpty && forma.isEmpty) {
            forma = c[k].trim();
          }
        }
        if (numeros.isEmpty) continue;
        cargadas.add(ObraSocialPago(
          id: '${DateTime.now().microsecondsSinceEpoch}_${cargadas.length}',
          obraSocial: nombre,
          valorUb: numeros[0],
          debitoPct: numeros.length > 1 && numeros[1] <= 100 ? numeros[1] : 0.0,
          plazoDias: numeros.length > 2 ? numeros[2].round() : 30,
          formaPago: forma,
        ));
      }

      if (!mounted) return;
      if (cargadas.isEmpty) {
        setState(() {
          _importando = false;
          _mensaje =
              'Se leyó "${archivo.name}" pero no se encontraron filas con nombre y valor UB.';
        });
        return;
      }
      setState(() {
        _importando = false;
        for (final nueva in cargadas) {
          final i = _lista.indexWhere((o) =>
              o.obraSocial.trim().toLowerCase() ==
              nueva.obraSocial.trim().toLowerCase());
          if (i >= 0) {
            _lista[i].valorUb = nueva.valorUb;
            _lista[i].debitoPct = nueva.debitoPct;
            _lista[i].plazoDias = nueva.plazoDias;
            if (nueva.formaPago.isNotEmpty) _lista[i].formaPago = nueva.formaPago;
          } else {
            _lista.insert(0, nueva);
          }
        }
        _mensaje =
            '${archivo.name}: se cargaron o actualizaron ${cargadas.length} obras sociales.';
      });
      await _guardar();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _importando = false;
        _mensaje = 'Error al importar: $e';
      });
    }
  }

  // --------------------------------- UI ------------------------------------

  @override
  Widget build(BuildContext context) {
    final q = _busqueda.trim().toLowerCase();
    final filtradas = _lista.where((o) {
      if (q.isEmpty) return true;
      return o.obraSocial.toLowerCase().contains(q) ||
          o.tipo.toLowerCase().contains(q) ||
          o.provincia.toLowerCase().contains(q) ||
          o.formaPago.toLowerCase().contains(q);
    }).toList();
    final yaCargadas = _lista.map((o) => o.obraSocial.toLowerCase()).toSet();
    final sugeridas = _padronBase
        .where((n) => !yaCargadas.contains(n.toLowerCase()))
        .toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(title: const Text('Obras sociales y valor del UB')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: SWTheme.primaryBlue,
        icon: const Icon(Icons.add_business, color: Colors.white),
        label: const Text('Agregar',
            style:
                TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        onPressed: () => _abrirDialogo(),
      ),
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 96),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Lo que paga cada obra social',
                          style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: SWTheme.primaryNavy),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Cargá el valor del UB, el % de débito, el plazo y la forma de pago. Con esto el Catálogo calcula el arancel de cada práctica y la pestaña Tendencias compara la rentabilidad entre obras sociales.',
                          style: TextStyle(
                              fontSize: 11, color: Colors.blueGrey.shade600),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: _importando ? null : _importar,
                                icon: const Icon(Icons.upload_file,
                                    color: Colors.white, size: 18),
                                label: const Text(
                                  'Importar archivo',
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: SWTheme.primaryBlue,
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 11),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Formato: Obra social ; Valor UB ; % débito ; Plazo (días) ; Forma de pago',
                          style: TextStyle(
                              fontSize: 10, color: Colors.blueGrey.shade500),
                        ),
                        if (_mensaje != null) ...[
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF0FDF4),
                              borderRadius: BorderRadius.circular(8),
                              border:
                                  Border.all(color: const Color(0xFF86EFAC)),
                            ),
                            child: Text(
                              _mensaje!,
                              style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF14532D)),
                            ),
                          ),
                        ],
                        const SizedBox(height: 10),
                        TextField(
                          decoration: InputDecoration(
                            hintText: 'Buscar obra social...',
                            prefixIcon: const Icon(Icons.search, size: 18),
                            isDense: true,
                            border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10)),
                          ),
                          onChanged: (v) => setState(() => _busqueda = v),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                if (filtradas.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Text(
                      _lista.isEmpty
                          ? 'Todavía no cargaste obras sociales. Tocá Agregar o elegí una del padrón de abajo.'
                          : 'No hay resultados para la búsqueda.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.blueGrey.shade600),
                    ),
                  ),
                for (final o in filtradas)
                  Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      onTap: () => _abrirDialogo(editar: o),
                      leading: CircleAvatar(
                        backgroundColor: o.tipo == 'Provincial'
                            ? Colors.amber.shade100
                            : Colors.blue.shade50,
                        child: Icon(
                          o.tipo == 'Provincial'
                              ? Icons.location_city
                              : Icons.health_and_safety,
                          color: o.tipo == 'Provincial'
                              ? Colors.amber.shade900
                              : SWTheme.primaryBlue,
                        ),
                      ),
                      title: Text(o.obraSocial,
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 14)),
                      subtitle: Text(
                        '${o.tipo}${o.provincia.isNotEmpty ? ' · ${o.provincia}' : ''}\n'
                        'Débito ${o.debitoPct.toStringAsFixed(1)} % · Plazo ${o.plazoDias} días${o.formaPago.isNotEmpty ? ' · ${o.formaPago}' : ''}',
                        style: const TextStyle(fontSize: 11),
                      ),
                      isThreeLine: true,
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                o.valorUb > 0
                                    ? 'UB ${_moneda.format(o.valorUb)}'
                                    : _moneda.format(o.montoPagadoDirecto),
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                    color: SWTheme.primaryNavy),
                              ),
                              Text(
                                o.valorUb > 0 ? 'por UB' : 'monto fijo',
                                style: TextStyle(
                                    fontSize: 10,
                                    color: Colors.blueGrey.shade500),
                              ),
                            ],
                          ),
                          IconButton(
                            tooltip: 'Eliminar',
                            icon: const Icon(Icons.delete_outline,
                                color: SWTheme.dangerRed, size: 20),
                            onPressed: () => _eliminar(o),
                          ),
                        ],
                      ),
                    ),
                  ),
                if (sugeridas.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  const Text(
                    'Padrón de obras sociales (tocá una para cargarla)',
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: SWTheme.primaryNavy),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final n in sugeridas)
                        ActionChip(
                          label: Text(n, style: const TextStyle(fontSize: 11)),
                          onPressed: () => _abrirDialogo(nombreInicial: n),
                        ),
                    ],
                  ),
                ],
              ],
            ),
    );
  }
}
