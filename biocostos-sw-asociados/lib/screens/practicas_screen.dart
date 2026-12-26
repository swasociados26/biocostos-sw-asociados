// BioCostos - Copyright (c) 2026 SW ASOCIADOS. Todos los derechos reservados.
// Software propietario: queda prohibida su copia, modificación, distribución o
// ingeniería inversa sin autorización escrita de SW ASOCIADOS.

import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:excel/excel.dart' as xl;
import 'package:syncfusion_flutter_pdf/pdf.dart' as sf_pdf;
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import '../models/models.dart';
import '../models/nomenclador_bioquimico.dart';
import '../models/aumentos.dart';
import 'obras_sociales_screen.dart';
import '../theme/app_theme.dart';
import '../services/excel_export_service.dart';

class _ItemPrecioImportado {
  final String codigo;
  final String descripcion;
  final String presentacion;
  final double precio;
  final String areaSugerida;

  _ItemPrecioImportado({
    required this.codigo,
    required this.descripcion,
    required this.presentacion,
    required this.precio,
    required this.areaSugerida,
  });

  Map<String, dynamic> toJson() => {
        'codigo': codigo,
        'descripcion': descripcion,
        'presentacion': presentacion,
        'precio': precio,
        'areaSugerida': areaSugerida,
      };

  factory _ItemPrecioImportado.fromJson(Map<String, dynamic> json) =>
      _ItemPrecioImportado(
        codigo: json['codigo'] ?? '',
        descripcion: json['descripcion'] ?? '',
        presentacion: json['presentacion'] ?? '',
        precio: (json['precio'] as num?)?.toDouble() ?? 0.0,
        areaSugerida: json['areaSugerida'] ?? 'Otros',
      );
}

class _ListaHistorica {
  final String id;
  String nombreProveedor;
  String periodoMes;
  final DateTime fechaCarga;
  List<_ItemPrecioImportado> items;

  _ListaHistorica({
    required this.id,
    required this.nombreProveedor,
    required this.periodoMes,
    required this.fechaCarga,
    required this.items,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'nombreProveedor': nombreProveedor,
        'periodoMes': periodoMes,
        'fechaCarga': fechaCarga.toIso8601String(),
        'items': items.map((i) => i.toJson()).toList(),
      };

  factory _ListaHistorica.fromJson(Map<String, dynamic> json) =>
      _ListaHistorica(
        id: json['id'] ?? DateTime.now().millisecondsSinceEpoch.toString(),
        nombreProveedor: json['nombreProveedor'] ?? 'Proveedor General',
        periodoMes: json['periodoMes'] ?? 'Sin período',
        fechaCarga: DateTime.tryParse(json['fechaCarga'] ?? '') ?? DateTime.now(),
        items: (json['items'] as List<dynamic>?)
                ?.map((e) => _ItemPrecioImportado.fromJson(e))
                .toList() ??
            [],
      );
}

/// Guarda las UB de una determinación para que la pestaña Tendencias las use.
Future<void> _guardarUbDeterminacion(String id, double ub) async {
  try {
    final dir = await getApplicationDocumentsDirectory();
    final f = File('${dir.path}/biocostos_ub_determinaciones.json');
    Map<String, dynamic> m = {};
    if (await f.exists()) {
      final d = jsonDecode(await f.readAsString());
      if (d is Map) m = Map<String, dynamic>.from(d);
    }
    m[id] = ub;
    await f.writeAsString(jsonEncode(m), flush: true);
  } catch (_) {}
}

class _ReactivoItemForm {
  final TextEditingController nombre;
  final TextEditingController precioEnvase;
  final TextEditingController rendimientoTests;

  _ReactivoItemForm({
    required String nombreVal,
    required double precioVal,
    required int rendimientoVal,
  })  : nombre = TextEditingController(text: nombreVal),
        precioEnvase = TextEditingController(
            text: precioVal > 0 ? precioVal.toStringAsFixed(0) : ''),
        rendimientoTests = TextEditingController(
            text: rendimientoVal > 0 ? rendimientoVal.toString() : '');

  double get costoPorTest {
    final precio =
        double.tryParse(precioEnvase.text.replaceAll(',', '.')) ?? 0.0;
    final rend = int.tryParse(rendimientoTests.text.trim()) ?? 0;
    if (rend <= 0) return 0.0;
    return precio / rend;
  }

  void dispose() {
    nombre.dispose();
    precioEnvase.dispose();
    rendimientoTests.dispose();
  }
}

class PracticasScreen extends StatefulWidget {
  final List<Determinacion> determinaciones;
  final LabConfig config;
  final Function(Determinacion) onGuardar;
  final Function(String) onEliminar;

  const PracticasScreen({
    super.key,
    required this.determinaciones,
    required this.config,
    required this.onGuardar,
    required this.onEliminar,
  });

  @override
  State<PracticasScreen> createState() => _PracticasScreenState();
}

class _PracticasScreenState extends State<PracticasScreen> {
  String _filtroArea = 'Todas';
  late List<Determinacion> _items;
  String? _mensajeImportacion;
  List<ObraSocialPago> _osConUb = [];
  double _metaMargen = 25.0;
  Map<String, double> _ubGuardadas = {};
  bool _importando = false;

  final List<_ListaHistorica> _historialListas = [];
  _ListaHistorica? _listaActiva;

  @override
  void initState() {
    super.initState();
    _items = List<Determinacion>.from(widget.determinaciones);
    _cargarHistorialLocal();
    _cargarObrasYUb();
  }

  @override
  void didUpdateWidget(covariant PracticasScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Se resincroniza siempre: la lista del padre es la misma instancia y también
    // se modifica desde otras pantallas (tablero NBU) o al cargar datos guardados.
    _items = List<Determinacion>.from(widget.determinaciones);
    _cargarObrasYUb();
  }

  Future<File> _getHistorialFile() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/biocostos_historial_listas.json');
  }

  Future<void> _cargarHistorialLocal() async {
    try {
      final file = await _getHistorialFile();
      if (await file.exists()) {
        final content = await file.readAsString();
        final List<dynamic> decoded = jsonDecode(content);
        if (!mounted) return;
        setState(() {
          _historialListas.clear();
          for (final item in decoded) {
            _historialListas.add(_ListaHistorica.fromJson(item));
          }
          if (_historialListas.isNotEmpty) {
            _listaActiva = _historialListas.first;
          }
        });
      }
    } catch (_) {}
  }

  Future<void> _guardarHistorialLocal() async {
    try {
      final file = await _getHistorialFile();
      final encoded =
          jsonEncode(_historialListas.map((l) => l.toJson()).toList());
      await file.writeAsString(encoded, flush: true);
    } catch (_) {}
  }

  double _parseNumero(dynamic raw) {
    if (raw == null) return 0.0;
    if (raw is num) return raw.toDouble();
    final str = raw.toString().trim();
    if (str.isEmpty) return 0.0;

    final limpio = str
        .replaceAll('\$', '')
        .replaceAll('%', '')
        .replaceAll('ARS', '')
        .replaceAll('USD', '')
        .replaceAll(' ', '')
        .trim();

    // Miles con punto, formato argentino (ej. 1.500 o 1.250.000,50).
    if (RegExp(r'^\d{1,3}(\.\d{3})+(,\d+)?$').hasMatch(limpio)) {
      return double.tryParse(
              limpio.replaceAll('.', '').replaceAll(',', '.')) ??
          0.0;
    }

    if (limpio.contains(',') && limpio.contains('.')) {
      if (limpio.lastIndexOf(',') > limpio.lastIndexOf('.')) {
        return double.tryParse(
                limpio.replaceAll('.', '').replaceAll(',', '.')) ??
            0.0;
      } else {
        return double.tryParse(limpio.replaceAll(',', '')) ?? 0.0;
      }
    } else if (limpio.contains(',')) {
      return double.tryParse(limpio.replaceAll(',', '.')) ?? 0.0;
    }
    return double.tryParse(limpio) ?? 0.0;
  }

  String _inferirArea(String texto) {
    final t = texto.toLowerCase();
    if (t.contains('tp ') ||
        t.contains('quick') ||
        t.contains('kptt') ||
        t.contains('ttpa') ||
        t.contains('fibrinogen') ||
        t.contains('coagula') ||
        t.contains('dimero')) {
      return 'Hemostasia';
    }
    if (t.contains('glucosa') ||
        t.contains('urea') ||
        t.contains('uremia') ||
        t.contains('creatinina') ||
        t.contains('colesterol') ||
        t.contains('triglicer') ||
        t.contains('got') ||
        t.contains('gpt') ||
        t.contains('ast') ||
        t.contains('alt') ||
        t.contains('fal') ||
        t.contains('amilasa') ||
        t.contains('bilirrubina') ||
        t.contains('albumina') ||
        t.contains('proteinas') ||
        t.contains('acido urico')) {
      return 'Química Clínica';
    }
    if (t.contains('hemoglobina') ||
        t.contains('hematocrito') ||
        t.contains('leucocitos') ||
        t.contains('plaquetas') ||
        t.contains('counter') ||
        t.contains('reticulocitos')) {
      return 'Hematología';
    }
    if (t.contains('troponina') ||
        t.contains('pcr') ||
        t.contains('ferritina') ||
        t.contains('elisa') ||
        t.contains('chagas') ||
        t.contains('toxo') ||
        t.contains('vdrl') ||
        t.contains('latex') ||
        t.contains('aso')) {
      return 'Inmunoensayos';
    }
    if (t.contains('tsh') ||
        t.contains('t3') ||
        t.contains('t4') ||
        t.contains('cortisol') ||
        t.contains('insulina') ||
        t.contains('prolactina')) {
      return 'Endocrinología';
    }
    if (t.contains('orina') ||
        t.contains('sedimento') ||
        t.contains('tiras reactivas')) {
      return 'Urianálisis';
    }
    return 'Otros';
  }

  List<_ItemPrecioImportado> _extraerDeHoja(xl.Sheet sheet) {
    final List<_ItemPrecioImportado> itemsHoja = [];
    if (sheet.rows.isEmpty) return itemsHoja;

    int colCod = -1;
    int colArt = -1;
    int colPres = -1;
    int colPrecio = -1;

    for (int r = 0; r < sheet.rows.length && r < 25; r++) {
      final row = sheet.rows[r];
      for (int c = 0; c < row.length; c++) {
        final val = (row[c]?.value?.toString() ?? '').toLowerCase().trim();
        if (val.isEmpty) continue;
        if (colCod == -1 && (val.contains('cód') || val.contains('cod'))) {
          colCod = c;
        }
        if (colArt == -1 &&
            (val.contains('artíc') ||
                val.contains('artic') ||
                val.contains('descrip') ||
                val.contains('reactiv') ||
                val.contains('determ') ||
                val.contains('práct') ||
                val.contains('pract') ||
                val.contains('nombre'))) {
          colArt = c;
        }
        if (colPres == -1 &&
            (val.contains('present') || val.contains('envase'))) {
          colPres = c;
        }
        if (colPrecio == -1 &&
            (val.contains('precio') ||
                val.contains('arancel') ||
                val.contains('importe') ||
                val.contains('valor') ||
                val.contains('ars') ||
                val.contains('s/iva'))) {
          colPrecio = c;
        }
      }
      if (colArt != -1 && colPrecio != -1) break;
    }

    for (int r = 0; r < sheet.rows.length; r++) {
      final row = sheet.rows[r];
      if (row.isEmpty) continue;

      double precio = 0.0;
      int idxPrecioUsado = -1;

      if (colPrecio != -1 && colPrecio < row.length) {
        precio = _parseNumero(row[colPrecio]?.value);
        if (precio > 0) idxPrecioUsado = colPrecio;
      }

      if (precio <= 0) {
        for (int c = row.length - 1; c >= 0; c--) {
          if (c == colCod) continue;
          final n = _parseNumero(row[c]?.value);
          if (n > 0) {
            precio = n;
            idxPrecioUsado = c;
            break;
          }
        }
      }

      if (precio <= 0) continue;

      String desc = '';
      if (colArt != -1 && colArt < row.length && colArt != idxPrecioUsado) {
        desc = (row[colArt]?.value?.toString() ?? '').trim();
      }

      if (desc.isEmpty) {
        for (int c = 0; c < row.length; c++) {
          if (c == idxPrecioUsado || c == colCod || c == colPres) continue;
          final txt = (row[c]?.value?.toString() ?? '').trim();
          if (txt.isNotEmpty && _parseNumero(txt) == 0.0) {
            desc = txt;
            break;
          }
        }
      }

      if (desc.isEmpty) continue;

      final cod = (colCod != -1 && colCod < row.length)
          ? (row[colCod]?.value?.toString() ?? '').trim()
          : '';
      final pres = (colPres != -1 && colPres < row.length)
          ? (row[colPres]?.value?.toString() ?? '').trim()
          : '';

      itemsHoja.add(_ItemPrecioImportado(
        codigo: cod,
        descripcion: desc,
        presentacion: pres,
        precio: precio,
        areaSugerida: _inferirArea('$desc $pres'),
      ));
    }

    return itemsHoja;
  }

  Future<void> _importarLista({
    required List<String> extensiones,
    required String tipoEtiqueta,
  }) async {
    if (_importando) return;
    setState(() => _importando = true);

    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: extensiones,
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
        if (await f.exists()) {
          bytes = await f.readAsBytes();
        }
      }

      if (bytes == null || bytes.isEmpty) {
        if (!mounted) return;
        setState(() {
          _importando = false;
          _mensajeImportacion =
              'No se pudo leer el contenido de "${archivo.name}".';
        });
        return;
      }

      final List<_ItemPrecioImportado> nuevosItems = [];

      if (ext == 'xlsx' || ext == 'xls') {
        final excel = xl.Excel.decodeBytes(bytes);
        final vistos = <String>{};
        for (final k in excel.tables.keys) {
          final sheet = excel.tables[k];
          if (sheet == null) continue;
          for (final it in _extraerDeHoja(sheet)) {
            final clave = '${it.codigo}|${it.descripcion}|${it.precio}';
            if (vistos.add(clave)) nuevosItems.add(it);
          }
        }
      } else if (ext == 'csv') {
        final contenido = utf8.decode(bytes, allowMalformed: true);
        final lineas = const LineSplitter().convert(contenido);

        for (int i = 0; i < lineas.length; i++) {
          final fila = lineas[i].trim();
          if (fila.isEmpty) continue;

          final sep = fila.contains(';') ? ';' : ',';
          final c = fila.split(sep).map((x) => x.trim()).toList();
          if (c.length < 2) continue;

          if (i == 0 &&
              (c[0].toLowerCase().contains('nom') ||
                  c[0].toLowerCase().contains('art') ||
                  c[0].toLowerCase().contains('cod'))) {
            continue;
          }

          final desc = c.length > 1 ? c[1] : c[0];
          final cod = c.length > 1 ? c[0] : '';
          final precio =
              c.length > 2 ? _parseNumero(c[2]) : _parseNumero(c[1]);

          if (desc.isNotEmpty && precio > 0) {
            nuevosItems.add(_ItemPrecioImportado(
              codigo: cod,
              descripcion: desc,
              presentacion: c.length > 3 ? c[3] : '',
              precio: precio,
              areaSugerida: _inferirArea(desc),
            ));
          }
        }
      } else if (ext == 'pdf') {
        final sf_pdf.PdfDocument document = sf_pdf.PdfDocument(inputBytes: bytes);
        final extractor = sf_pdf.PdfTextExtractor(document);
        final textoCompleto = extractor.extractText();
        document.dispose();

        final lineas = const LineSplitter().convert(textoCompleto);
        for (final linea in lineas) {
          final l = linea.trim();
          if (l.isEmpty) continue;

          final tokens = l.split(RegExp(r'\s{2,}|\t'));
          if (tokens.length >= 2) {
            double p = 0.0;
            String desc = '';
            for (final t in tokens.reversed) {
              final n = _parseNumero(t);
              if (n > 0 && p == 0.0) {
                p = n;
              } else if (desc.isEmpty) {
                desc = t;
              }
            }
            if (desc.isNotEmpty && p > 0) {
              nuevosItems.add(_ItemPrecioImportado(
                codigo: tokens.first,
                descripcion: desc,
                presentacion: '',
                precio: p,
                areaSugerida: _inferirArea(desc),
              ));
            }
          }
        }
      }

      if (!mounted) return;

      if (nuevosItems.isNotEmpty) {
        final now = DateTime.now();
        final defaultMes = DateFormat('yyyy-MM').format(now);
        final nombreBase =
            archivo.name.replaceAll(RegExp(r'\.[a-zA-Z0-9]+$'), '');

        final nuevaLista = _ListaHistorica(
          id: now.millisecondsSinceEpoch.toString(),
          nombreProveedor: nombreBase,
          periodoMes: defaultMes,
          fechaCarga: now,
          items: nuevosItems,
        );

        setState(() {
          _importando = false;
          _historialListas.insert(0, nuevaLista);
          _listaActiva = nuevaLista;
          _mensajeImportacion =
              '${archivo.name} ($defaultMes): ${nuevosItems.length} productos agregados al historial.';
        });
        await _guardarHistorialLocal();
      } else {
        setState(() {
          _importando = false;
          _mensajeImportacion =
              'Se leyó "${archivo.name}" pero no se detectaron filas con precio.';
        });
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(nuevosItems.isNotEmpty
              ? 'Se guardaron ${nuevosItems.length} productos en el historial (${archivo.name}).'
              : 'No se detectaron productos con precio en ${archivo.name}.'),
          backgroundColor: nuevosItems.isNotEmpty
              ? Colors.green.shade700
              : Colors.orange.shade800,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _importando = false;
        _mensajeImportacion = 'Error al procesar archivo: $e';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al leer el archivo: $e'),
          backgroundColor: SWTheme.dangerRed,
        ),
      );
    }
  }

  void _abrirHistorialYComparador() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _ModalHistorialYComparador(
        listas: _historialListas,
        listaActivaId: _listaActiva?.id,
        onSeleccionarParaUso: (lista, item) {
          setState(() => _listaActiva = lista);
          Navigator.pop(ctx);
          if (item != null) {
            _abrirFormulario(context, null, itemLista: item);
          }
        },
        onGuardarNuevaListaPorPct: (nuevaLista) async {
          setState(() {
            _historialListas.insert(0, nuevaLista);
            _listaActiva = nuevaLista;
          });
          await _guardarHistorialLocal();
        },
        onEditarLista: (lista) async {
          setState(() {});
          await _guardarHistorialLocal();
        },
        onEliminarLista: (id) async {
          setState(() {
            _historialListas.removeWhere((l) => l.id == id);
            if (_listaActiva?.id == id) {
              _listaActiva =
                  _historialListas.isNotEmpty ? _historialListas.first : null;
            }
          });
          await _guardarHistorialLocal();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final formatCurrency =
        NumberFormat.currency(locale: 'es_AR', symbol: '\$', decimalDigits: 2);

    final Set<String> areasSet = {
      'Todas',
      'Hemostasia',
      'Química Clínica',
      'Hematología',
      'Inmunoensayos',
      'Inmunología',
      'Microbiología',
      'Endocrinología',
      'Urianálisis',
      'Otros',
    };
    for (final d in _items) {
      final a = d.area.trim();
      if (a.isNotEmpty) areasSet.add(a);
    }
    final areas = areasSet.toList();

    final filtradas = _filtroArea == 'Todas'
        ? _items
        : _items.where((d) => d.area.trim() == _filtroArea.trim()).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text('Catálogo & Rendimiento'),
        actions: [
          IconButton(
            icon: const Icon(Icons.calculate_outlined),
            tooltip: 'Calculadora de precio',
            onPressed: _abrirCalculadora,
          ),
          IconButton(
            icon: const Icon(Icons.file_download_outlined),
            tooltip: 'Exportar a Excel',
            onPressed: () {
              ExcelExportService.exportarPlanillaCompleta(
                config: widget.config,
                determinaciones: _items,
                incidentes: [],
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'Agregar determinación',
            onPressed: () => _abrirFormulario(context, null),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 96),
        children: [
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Listas de Precios de Proveedores',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: SWTheme.primaryNavy,
                          ),
                        ),
                        if (_listaActiva != null)
                          Text(
                            'Activa: ${_listaActiva!.nombreProveedor} (${_listaActiva!.periodoMes})',
                            style: TextStyle(
                                fontSize: 11,
                                color: Colors.blueGrey.shade600,
                                fontWeight: FontWeight.w500),
                          ),
                      ],
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextButton.icon(
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            visualDensity: VisualDensity.compact,
                          ),
                          icon: const Icon(Icons.trending_up,
                              size: 16, color: SWTheme.primaryBlue),
                          label: const Text(
                            'Aumentos %',
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: SWTheme.primaryBlue),
                          ),
                          onPressed: _abrirDialogoAumentos,
                        ),
                        TextButton.icon(
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            visualDensity: VisualDensity.compact,
                          ),
                          icon: const Icon(Icons.history_toggle_off,
                              size: 16, color: SWTheme.primaryBlue),
                          label: Text(
                            'Historial (${_historialListas.length})',
                            style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: SWTheme.primaryBlue),
                          ),
                          onPressed: _abrirHistorialYComparador,
                        ),
                      ],
                    ),
                  ],
                ),
                if (_historialListas.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    value: _listaActiva?.id,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Lista de precios activa (la que se usa para costear)',
                      isDense: true,
                    ),
                    items: [
                      for (final l in _historialListas)
                        DropdownMenuItem<String>(
                          value: l.id,
                          child: Text(
                            '${l.nombreProveedor} · ${l.periodoMes} · ${l.items.length} productos',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (v) {
                      for (final l in _historialListas) {
                        if (l.id == v) setState(() => _listaActiva = l);
                      }
                    },
                  ),
                ],
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _importando
                            ? null
                            : () => _importarLista(
                                  extensiones: ['xlsx', 'xls', 'csv'],
                                  tipoEtiqueta: 'Excel / CSV',
                                ),
                        icon: const Icon(Icons.upload_file,
                            color: Colors.white, size: 18),
                        label: const Text(
                          'Subir Excel / CSV',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: SWTheme.primaryBlue,
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _importando
                            ? null
                            : () => _importarLista(
                                  extensiones: ['pdf'],
                                  tipoEtiqueta: 'PDF',
                                ),
                        icon: Icon(Icons.picture_as_pdf,
                            color: Colors.red.shade700, size: 18),
                        label: Text(
                          'Subir Lista PDF',
                          style: TextStyle(
                            color: Colors.red.shade700,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: Colors.red.shade300),
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                if (_mensajeImportacion != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0FDF4),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFF86EFAC)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.check_circle_outline,
                            size: 16, color: Color(0xFF14532D)),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            _mensajeImportacion!,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF14532D),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const Divider(height: 1),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: Colors.white,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: areas.map((area) {
                  final seleccionada = _filtroArea == area;
                  final esHemostasia = area == 'Hemostasia';
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (esHemostasia) ...[
                            Icon(
                              Icons.water_drop,
                              size: 14,
                              color: seleccionada
                                  ? Colors.white
                                  : Colors.red.shade700,
                            ),
                            const SizedBox(width: 4),
                          ],
                          Text(area),
                        ],
                      ),
                      selected: seleccionada,
                      selectedColor: esHemostasia
                          ? Colors.red.shade800
                          : SWTheme.primaryNavy,
                      labelStyle: TextStyle(
                        color:
                            seleccionada ? Colors.white : SWTheme.primaryNavy,
                        fontWeight:
                            seleccionada ? FontWeight.bold : FontWeight.normal,
                        fontSize: 12,
                      ),
                      onSelected: (val) {
                        if (val) setState(() => _filtroArea = area);
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          _bannerAlertas(),
          if (filtradas.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 64, horizontal: 24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.science_outlined,
                      size: 48, color: Colors.blueGrey.shade300),
                  const SizedBox(height: 10),
                  Text(
                    'No hay determinaciones cargadas en "$_filtroArea".',
                    style: TextStyle(
                        color: Colors.blueGrey.shade600, fontSize: 14),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    icon: const Icon(Icons.add),
                    label: Text('Agregar determinación en $_filtroArea'),
                    onPressed: () => _abrirFormulario(
                      context,
                      null,
                      areaPredefinida:
                          _filtroArea != 'Todas' ? _filtroArea : null,
                    ),
                  ),
                ],
              ),
            )
          else
            ...filtradas.map((item) {
              final mPct = item.margenPct(widget.config);
              final Color tagColor = mPct >= 25
                  ? SWTheme.successGreen
                  : (mPct >= 5 ? SWTheme.alertOrange : SWTheme.dangerRed);
              final esHemostasia = item.area.trim() == 'Hemostasia';

              return Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: Card(
                  color: Colors.white,
                  elevation: 1,
                  child: ExpansionTile(
                    leading: CircleAvatar(
                      backgroundColor: esHemostasia
                          ? Colors.red.shade50
                          : tagColor.withOpacity(0.15),
                      child: Icon(
                        esHemostasia ? Icons.water_drop : Icons.science,
                        color: esHemostasia
                            ? Colors.red.shade700
                            : SWTheme.primaryBlue,
                      ),
                    ),
                    title: Text(
                      item.nombre,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    subtitle: Builder(builder: (context) {
                      final est = _estadoRentabilidad(item);
                      final perdida = est != null && est.peor < 0;
                      final bajo =
                          est != null && !perdida && est.peor < _metaMargen;
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${item.area} | Arancel: ${formatCurrency.format(item.arancelCobrado)}',
                            style: TextStyle(
                                color: Colors.blueGrey.shade600, fontSize: 12),
                          ),
                          if (perdida)
                            Text(
                              '⛔ NO RENTABLE: pierde dinero con ${est!.metodo} (${est.peor.toStringAsFixed(1)} %)',
                              style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: SWTheme.dangerRed),
                            ),
                          if (bajo)
                            Text(
                              '⚠ Margen bajo con ${est!.metodo} (${est.peor.toStringAsFixed(1)} %)',
                              style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: SWTheme.alertOrange),
                            ),
                        ],
                      );
                    }),
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: tagColor.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${mPct.toStringAsFixed(1)}%',
                        style: TextStyle(
                            color: tagColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 13),
                      ),
                    ),
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Divider(),
                            _seccionRentabilidadOs(item, formatCurrency),
                            _filaDetalle(
                                'Costo Real Unitario (CPD)',
                                formatCurrency
                                    .format(item.costoTotalUnit(widget.config)),
                                negrita: true),
                            _filaDetalle(
                                'Margen Bruto Unitario',
                                formatCurrency
                                    .format(item.margenUnit(widget.config)),
                                color: tagColor,
                                negrita: true),
                            _filaDetalle('Determinaciones Útiles / Kit',
                                '${item.detUtiles.toStringAsFixed(0)} (descontando calib/CCI)'),
                            _filaDetalle('Punto de Equilibrio Específico',
                                '${item.puntoEquilibrio(widget.config).ceil()} det./mes'),
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(10),
                                border:
                                    Border.all(color: Colors.blueGrey.shade200),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Row(
                                    children: [
                                      Icon(Icons.pie_chart_outline,
                                          size: 16, color: SWTheme.primaryNavy),
                                      SizedBox(width: 6),
                                      Text(
                                        'Composición Real del Costo Total (100%):',
                                        style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 12,
                                            color: SWTheme.primaryNavy),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  _porcentajeBarra(
                                      'Reactivo Puro + Merma',
                                      item.pctReactivo(widget.config),
                                      formatCurrency
                                          .format(item.costoReactivoUnit),
                                      SWTheme.primaryBlue),
                                  _porcentajeBarra(
                                      'Consumibles / Descartables',
                                      item.pctConsumibles(widget.config),
                                      formatCurrency
                                          .format(item.costoConsumibles),
                                      SWTheme.accentCyan),
                                  _porcentajeBarra(
                                      'Prorrateo CCE Calidad',
                                      item.pctCalidadCCE(widget.config),
                                      formatCurrency.format(
                                          item.costoCalidadUnit(widget.config)),
                                      const Color(0xFF8B5CF6)),
                                  _porcentajeBarra(
                                      'Estructura Fija / Alquiler',
                                      item.pctFijos(widget.config),
                                      formatCurrency.format(
                                          item.costoFijoUnit(widget.config)),
                                      Colors.blueGrey),
                                  _porcentajeBarra(
                                      'Fondo Contingencias',
                                      item.pctContingencia(widget.config),
                                      formatCurrency.format(item
                                          .contingenciaUnit(widget.config)),
                                      SWTheme.alertOrange),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                TextButton.icon(
                                  icon: const Icon(Icons.edit, size: 18),
                                  label: const Text('Editar'),
                                  onPressed: () =>
                                      _abrirFormulario(context, item),
                                ),
                                TextButton.icon(
                                  icon: const Icon(Icons.delete,
                                      color: SWTheme.dangerRed, size: 18),
                                  label: const Text('Eliminar',
                                      style:
                                          TextStyle(color: SWTheme.dangerRed)),
                                  onPressed: () {
                                    setState(() {
                                      _items
                                          .removeWhere((d) => d.id == item.id);
                                    });
                                    widget.onEliminar(item.id);
                                  },
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: SWTheme.primaryBlue,
        child: const Icon(Icons.add, color: Colors.white),
        onPressed: () => _abrirFormulario(
          context,
          null,
          areaPredefinida: _filtroArea != 'Todas' ? _filtroArea : null,
        ),
      ),
    );
  }

  Widget _porcentajeBarra(String label, double pct, String monto, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                  child: Text(label,
                      style: const TextStyle(
                          fontSize: 11, fontWeight: FontWeight.w500))),
              Text('$monto (${pct.toStringAsFixed(1)}%)',
                  style: TextStyle(
                      fontSize: 11, fontWeight: FontWeight.bold, color: color)),
            ],
          ),
          const SizedBox(height: 2),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: (pct / 100.0).clamp(0.0, 1.0),
              backgroundColor: Colors.blueGrey.shade100,
              color: color,
              minHeight: 5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _filaDetalle(String label, String valor,
      {bool negrita = false, Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: TextStyle(fontSize: 13, color: Colors.blueGrey.shade800)),
          Text(
            valor,
            style: TextStyle(
              fontSize: 13,
              fontWeight: negrita || color != null
                  ? FontWeight.bold
                  : FontWeight.normal,
              color: color ?? Colors.blueGrey.shade900,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _cargarObrasYUb() async {
    final os = (await ObraSocialPago.cargarTodas())
        .where((o) => o.valorUb > 0)
        .toList();
    final ub = <String, double>{};
    try {
      final dir = await getApplicationDocumentsDirectory();
      final f = File('${dir.path}/biocostos_ub_determinaciones.json');
      if (await f.exists()) {
        final d = jsonDecode(await f.readAsString());
        if (d is Map) {
          d.forEach((k, v) {
            final n = v is num
                ? v.toDouble()
                : (double.tryParse(v.toString().replaceAll(',', '.')) ?? 0.0);
            if (n > 0) ub[k.toString()] = n;
          });
        }
      }
    } catch (_) {}
    var meta = 25.0;
    try {
      final dir = await getApplicationDocumentsDirectory();
      final f = File('${dir.path}/biocostos_tendencias_cfg.json');
      if (await f.exists()) {
        final d = jsonDecode(await f.readAsString());
        if (d is Map) {
          final v = double.tryParse((d['meta'] ?? '').toString());
          if (v != null && v > 0 && v < 100) meta = v;
        }
      }
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _osConUb = os;
      _ubGuardadas = ub;
      _metaMargen = meta;
    });
  }

  /// UB de la práctica: la cargada a mano o, si no hay, la del nomenclador
  /// (por el código que va al inicio del nombre, o por el nombre).
  double _ubDe(Determinacion d) {
    if (d.ub > 0) return d.ub;
    final g = _ubGuardadas[d.id];
    if (g != null && g > 0) return g;
    final m = RegExp(r'^\s*([0-9]+)').firstMatch(d.nombre);
    if (m != null) {
      final e = NomencladorBioquimico.buscarPorCodigo(m.group(1) ?? '');
      if (e != null) return e.ub;
    }
    final e2 = NomencladorBioquimico.buscarPorNombre(d.nombre);
    return e2 != null ? e2.ub : 0.0;
  }

  /// Peor margen real de la práctica entre contado y obras sociales.
  _EstadoRent? _estadoRentabilidad(Determinacion d) {
    final costo = d.costoTotalUnit(widget.config);
    final valores = <double>[];
    final nombres = <String>[];
    if (d.precioContado > 0) {
      valores.add((d.precioContado - costo) / d.precioContado * 100.0);
      nombres.add('contado');
    } else if (d.arancelCobrado > 0) {
      valores.add(d.margenPct(widget.config));
      nombres.add('el arancel cargado');
    }
    final ub = _ubDe(d);
    if (ub > 0) {
      final infl = widget.config.inflacionInsumosMensual;
      for (final o in _osConUb) {
        final deb =
            o.debitoPct < 0 ? 0.0 : (o.debitoPct > 100 ? 100.0 : o.debitoPct);
        final neto = ub * o.valorUb * (1.0 - deb / 100.0);
        final factor = math.pow(
            1.0 + (infl.isFinite ? infl : 0.0) / 100.0, o.plazoDias / 30.0);
        final real = factor > 0 ? neto / factor : neto;
        if (real > 0) {
          valores.add((real - costo) / real * 100.0);
          nombres.add(o.obraSocial);
        }
      }
    }
    if (valores.isEmpty) return null;
    var k = 0;
    for (var i = 1; i < valores.length; i++) {
      if (valores[i] < valores[k]) k = i;
    }
    return _EstadoRent(valores[k], nombres[k]);
  }

  Widget _bannerAlertas() {
    final perdidas = <String>[];
    final bajas = <String>[];
    for (final d in _items) {
      final e = _estadoRentabilidad(d);
      if (e == null) continue;
      final txt = '${d.nombre}: ${e.peor.toStringAsFixed(1)} % con ${e.metodo}';
      if (e.peor < 0) {
        perdidas.add(txt);
      } else if (e.peor < _metaMargen) {
        bajas.add(txt);
      }
    }
    if (perdidas.isEmpty && bajas.isEmpty) return const SizedBox.shrink();
    final hayPerdida = perdidas.isNotEmpty;
    final color = hayPerdida ? SWTheme.dangerRed : SWTheme.alertOrange;
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 10, 12, 2),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: color, size: 20),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  hayPerdida
                      ? '${perdidas.length} práctica(s) NO RENTABLE(S): pierden dinero'
                      : '${bajas.length} práctica(s) con margen bajo el objetivo',
                  style: TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 13, color: color),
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
            Text('⚠ $t', style: const TextStyle(fontSize: 12)),
          const SizedBox(height: 4),
          Text(
            'Margen real (con inflación y plazo de cobro). Objetivo: ${_metaMargen.toStringAsFixed(0)} %.',
            style: TextStyle(fontSize: 10, color: Colors.blueGrey.shade600),
          ),
        ],
      ),
    );
  }

  Future<void> _abrirCalculadora() async {
    await _cargarObrasYUb();
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _CalculadoraPrecioScreen(
          listas: List<_ListaHistorica>.from(_historialListas),
          listaActivaId: _listaActiva?.id,
          config: widget.config,
          onGuardar: widget.onGuardar,
        ),
      ),
    );
    if (mounted) _cargarObrasYUb();
  }

  Future<void> _actualizarDeterminacion(Determinacion nueva) async {
    setState(() {
      final idx = _items.indexWhere((d) => d.id == nueva.id);
      if (idx >= 0) _items[idx] = nueva;
    });
    widget.onGuardar(nueva);
  }

  Widget _campoNumericoFicha(
    String etiqueta,
    double valor,
    String clave,
    Future<void> Function(double) alGuardar,
  ) {
    return SizedBox(
      width: 96,
      child: TextFormField(
        key: ValueKey('$clave-${valor.toStringAsFixed(2)}'),
        initialValue: valor > 0 ? valor.toString() : '',
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        textAlign: TextAlign.right,
        decoration: InputDecoration(labelText: etiqueta, isDense: true),
        onFieldSubmitted: (v) async {
          final n = double.tryParse(v.trim().replaceAll(',', '.')) ?? 0.0;
          if (n > 0) await alGuardar(n);
        },
      ),
    );
  }

  Widget _filaMetodo({
    required String nombre,
    required String detalle,
    required double mNom,
    required double mReal,
    double? mContadoRef,
  }) {
    final c = mReal >= 25
        ? SWTheme.successGreen
        : (mReal >= 5 ? SWTheme.alertOrange : SWTheme.dangerRed);
    final dif = mContadoRef == null ? null : mReal - mContadoRef;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(nombre,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 12, fontWeight: FontWeight.bold)),
                Text(detalle,
                    style: TextStyle(
                        fontSize: 10, color: Colors.blueGrey.shade600)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${mNom.toStringAsFixed(1)} %  ·  real ${mReal.toStringAsFixed(1)} %',
                style: TextStyle(
                    fontSize: 12, fontWeight: FontWeight.bold, color: c),
              ),
              if (dif != null)
                Text(
                  '${dif >= 0 ? '+' : ''}${dif.toStringAsFixed(1)} pts vs contado',
                  style: TextStyle(
                      fontSize: 10, color: Colors.blueGrey.shade600),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _seccionRentabilidadOs(Determinacion item, NumberFormat fmt) {
    final ub = _ubDe(item);
    final contado = item.precioContado;
    final costo = item.costoTotalUnit(widget.config);
    final infl = widget.config.inflacionInsumosMensual;
    final filas = <Widget>[];

    double? mContado;
    if (contado > 0) {
      mContado = (contado - costo) / contado * 100.0;
      filas.add(_filaMetodo(
        nombre: 'Contado / particular',
        detalle: 'Cobra ${fmt.format(contado)}  ·  en el momento',
        mNom: mContado,
        mReal: mContado,
      ));
    } else {
      filas.add(Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(
          'Cargá el precio contado (casillero de arriba) para compararlo con las obras sociales.',
          style: TextStyle(fontSize: 11, color: Colors.blueGrey.shade600),
        ),
      ));
    }

    if (_osConUb.isEmpty) {
      filas.add(Text(
        'Cargá obras sociales con su valor de UB en la pestaña "Obras soc." para compararlas acá.',
        style: TextStyle(fontSize: 11, color: Colors.blueGrey.shade600),
      ));
    } else if (ub <= 0) {
      filas.add(Text(
        'Ingresá las UB de esta práctica (casillero de arriba) para calcular su rentabilidad con cada obra social.',
        style: TextStyle(fontSize: 11, color: Colors.blueGrey.shade600),
      ));
    } else {
      for (final o in _osConUb) {
        final deb =
            o.debitoPct < 0 ? 0.0 : (o.debitoPct > 100 ? 100.0 : o.debitoPct);
        final neto = ub * o.valorUb * (1.0 - deb / 100.0);
        final factor = math.pow(
            1.0 + (infl.isFinite ? infl : 0.0) / 100.0, o.plazoDias / 30.0);
        final real = factor > 0 ? neto / factor : neto;
        final mNom = neto > 0 ? (neto - costo) / neto * 100.0 : 0.0;
        final mReal = real > 0 ? (real - costo) / real * 100.0 : 0.0;
        filas.add(_filaMetodo(
          nombre: o.obraSocial,
          detalle:
              'Cobra ${fmt.format(neto)}  ·  ${o.plazoDias} días${o.formaPago.isNotEmpty ? '  ·  ${o.formaPago}' : ''}',
          mNom: mNom,
          mReal: mReal,
          mContadoRef: mContado,
        ));
      }
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.blueGrey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Contado vs. obras sociales',
            style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: SWTheme.primaryNavy),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _campoNumericoFicha('Contado (\$)', contado, 'cont-${item.id}',
                  (n) async {
                await _actualizarDeterminacion(item.copyWith(precioContado: n));
              }),
              _campoNumericoFicha('UB', ub, 'ubcat-${item.id}', (n) async {
                await _guardarUbDeterminacion(item.id, n);
                if (!mounted) return;
                setState(() => _ubGuardadas[item.id] = n);
                await _actualizarDeterminacion(item.copyWith(ub: n));
              }),
            ],
          ),
          const SizedBox(height: 8),
          ...filas,
        ],
      ),
    );
  }

  Future<void> _abrirDialogoAumentos() async {
    final aum = await AumentosMensuales.cargar();
    final osLista = await ObraSocialPago.cargarTodas();
    if (!mounted) return;
    final proveedores = <String>{
      ..._historialListas.map((l) => l.nombreProveedor),
      ..._items.map((d) => d.proveedor).where((p) => p.isNotEmpty),
    }.toList()
      ..sort();

    String txt(double v) => v == 0 ? '' : v.toString();
    final ctrlListas = <String, TextEditingController>{
      for (final p in proveedores)
        p: TextEditingController(text: txt(aum.pctLista(p))),
    };
    final ctrlOs = <String, TextEditingController>{
      for (final o in osLista)
        o.obraSocial: TextEditingController(
            text: aum.ubPorOs.containsKey(o.obraSocial)
                ? txt(aum.ubPorOs[o.obraSocial] ?? 0.0)
                : ''),
    };
    final ctrlUb = TextEditingController(text: txt(aum.ubGeneral));
    final ctrlContado = TextEditingController(text: txt(aum.contado));
    double n(TextEditingController c) =>
        double.tryParse(c.text.trim().replaceAll(',', '.')) ?? 0.0;

    Widget campo(String etiqueta, TextEditingController c) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: TextField(
            controller: c,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: etiqueta,
              suffixText: '% por mes',
              isDense: true,
            ),
          ),
        );

    var guardado = false;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Aumentos mensuales (%)',
            style: TextStyle(fontSize: 16)),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Con estos porcentajes la pestaña Tendencias, Proyección, calcula mes a mes los costos, los ingresos y la rentabilidad. Dejá vacío lo que no aumenta.',
                  style: TextStyle(
                      fontSize: 11, color: Colors.blueGrey.shade600),
                ),
                const SizedBox(height: 10),
                const Text('Listas de precios / proveedores',
                    style:
                        TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                if (proveedores.isEmpty)
                  Text('Todavía no hay listas cargadas.',
                      style: TextStyle(
                          fontSize: 11, color: Colors.blueGrey.shade500)),
                for (final p in proveedores) campo(p, ctrlListas[p]!),
                const SizedBox(height: 6),
                const Text('Valor del UB (NBU)',
                    style:
                        TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                campo('Todas las obras sociales', ctrlUb),
                for (final o in osLista)
                  campo('${o.obraSocial} (si es distinto)', ctrlOs[o.obraSocial]!),
                const SizedBox(height: 6),
                const Text('Precio contado / particular',
                    style:
                        TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                campo('Aumento del precio contado', ctrlContado),
              ],
            ),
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
              aum.listas.clear();
              for (final p in proveedores) {
                final v = n(ctrlListas[p]!);
                if (v != 0) aum.listas[p] = v;
              }
              aum.ubPorOs.clear();
              for (final o in osLista) {
                final v = n(ctrlOs[o.obraSocial]!);
                if (v != 0) aum.ubPorOs[o.obraSocial] = v;
              }
              aum.ubGeneral = n(ctrlUb);
              aum.contado = n(ctrlContado);
              await aum.guardar();
              guardado = true;
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Guardar',
                style: TextStyle(
                    color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
    if (!mounted || !guardado) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Aumentos guardados.')),
    );
  }

  Future<void> _abrirFormulario(
    BuildContext context,
    Determinacion? editando, {
    String? areaPredefinida,
    _ItemPrecioImportado? itemLista,
  }) async {
    final obrasSociales = (await ObraSocialPago.cargarTodas())
        .where((o) => o.valorUb > 0)
        .toList();
    if (!mounted) return;
    await showDialog(
      context: context,
      builder: (ctx) => Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        child: _FormularioDeterminacion(
          itemInicial: editando,
          areaSugerida: areaPredefinida,
          itemPrecargadoDeLista: itemLista,
          listaPrecios: _listaActiva?.items ?? [],
          nombreListaActiva: _listaActiva != null
              ? '${_listaActiva!.nombreProveedor} (${_listaActiva!.periodoMes})'
              : 'Sin lista activa',
          obrasSociales: obrasSociales,
          proveedorLista: _listaActiva?.nombreProveedor ?? '',
          listas: List<_ListaHistorica>.from(_historialListas),
          listaActivaId: _listaActiva?.id,
          config: widget.config,
          onGuardar: (det) {
            setState(() {
              final idx = _items.indexWhere((d) => d.id == det.id);
              if (idx >= 0) {
                _items[idx] = det;
              } else {
                _items.add(det);
              }
              _filtroArea = 'Todas';
            });
            widget.onGuardar(det);
            Navigator.pop(ctx);
          },
        ),
      ),
    );
    if (mounted) _cargarObrasYUb();
  }
}

class _ModalHistorialYComparador extends StatefulWidget {
  final List<_ListaHistorica> listas;
  final String? listaActivaId;
  final Function(_ListaHistorica, _ItemPrecioImportado?) onSeleccionarParaUso;
  final Function(_ListaHistorica) onGuardarNuevaListaPorPct;
  final Function(String) onEliminarLista;
  final Function(_ListaHistorica) onEditarLista;

  const _ModalHistorialYComparador({
    required this.listas,
    required this.listaActivaId,
    required this.onSeleccionarParaUso,
    required this.onGuardarNuevaListaPorPct,
    required this.onEliminarLista,
    required this.onEditarLista,
  });

  @override
  State<_ModalHistorialYComparador> createState() =>
      _ModalHistorialYComparadorState();
}

class _ModalHistorialYComparadorState extends State<_ModalHistorialYComparador>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;
  String _busqueda = '';

  String? _idListaA;
  String? _idListaB;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
    if (widget.listas.isNotEmpty) {
      _idListaA = widget.listaActivaId ?? widget.listas.first.id;
      if (widget.listas.length > 1) {
        _idListaB = widget.listas[1].id;
      }
    }
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  void _abrirDialogoEditarLista(_ListaHistorica lista) {
    final nombreCtrl = TextEditingController(text: lista.nombreProveedor);
    final periodoCtrl = TextEditingController(text: lista.periodoMes);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Editar lista de precios'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: nombreCtrl,
              decoration: const InputDecoration(
                  labelText: 'Nombre (proveedor / línea de reactivos)'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: periodoCtrl,
              decoration:
                  const InputDecoration(labelText: 'Período (AAAA-MM)'),
            ),
            const SizedBox(height: 8),
            const Text(
              'Si cambiás el nombre, volvé a cargar su % en el botón Aumentos %.',
              style: TextStyle(fontSize: 11),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () {
              final nombre = nombreCtrl.text.trim();
              final periodo = periodoCtrl.text.trim();
              if (nombre.isEmpty ||
                  !RegExp(r'^\d{4}-(0[1-9]|1[0-2])$').hasMatch(periodo)) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text('Completá el nombre y el período (por ejemplo 2026-12).')),
                );
                return;
              }
              lista.nombreProveedor = nombre;
              lista.periodoMes = periodo;
              widget.onEditarLista(lista);
              setState(() {});
              Navigator.pop(ctx);
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
  }

  void _abrirDialogoAjustePct(_ListaHistorica origen) {
    final pctCtrl = TextEditingController(text: '8.5');
    final nombreCtrl =
        TextEditingController(text: '${origen.nombreProveedor} (+8.5%)');
    final periodoCtrl = TextEditingController(
        text: DateFormat('yyyy-MM').format(DateTime.now()));

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Actualizar por %: ${origen.nombreProveedor}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nombreCtrl,
              decoration:
                  const InputDecoration(labelText: 'Nombre nueva lista'),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: periodoCtrl,
                    decoration: const InputDecoration(
                        labelText: 'Período (ej: 2026-12)'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: pctCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration:
                        const InputDecoration(labelText: '% Ajuste (+ / -)'),
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style:
                ElevatedButton.styleFrom(backgroundColor: SWTheme.primaryBlue),
            onPressed: () {
              final pct =
                  double.tryParse(pctCtrl.text.replaceAll(',', '.')) ?? 0.0;
              final factor = 1.0 + (pct / 100.0);

              final nuevosItems = origen.items.map((it) {
                return _ItemPrecioImportado(
                  codigo: it.codigo,
                  descripcion: it.descripcion,
                  presentacion: it.presentacion,
                  precio: (it.precio * factor).roundToDouble(),
                  areaSugerida: it.areaSugerida,
                );
              }).toList();

              final nueva = _ListaHistorica(
                id: DateTime.now().millisecondsSinceEpoch.toString(),
                nombreProveedor: nombreCtrl.text.trim().isEmpty
                    ? '${origen.nombreProveedor} ($pct%)'
                    : nombreCtrl.text.trim(),
                periodoMes: periodoCtrl.text.trim().isEmpty
                    ? DateFormat('yyyy-MM').format(DateTime.now())
                    : periodoCtrl.text.trim(),
                fechaCarga: DateTime.now(),
                items: nuevosItems,
              );

              widget.onGuardarNuevaListaPorPct(nueva);
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                      'Se generó "${nueva.nombreProveedor}" con ajuste de $pct%.'),
                  backgroundColor: Colors.green.shade700,
                ),
              );
            },
            child: const Text('Generar Lista',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currency =
        NumberFormat.currency(locale: 'es_AR', symbol: '\$', decimalDigits: 2);

    return Container(
      height: MediaQuery.of(context).size.height * 0.90,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Gestor de Listas de Precios',
                style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: SWTheme.primaryNavy),
              ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          TabBar(
            controller: _tabCtrl,
            labelColor: SWTheme.primaryBlue,
            unselectedLabelColor: Colors.blueGrey,
            indicatorColor: SWTheme.primaryBlue,
            tabs: const [
              Tab(
                  icon: Icon(Icons.list_alt, size: 18),
                  text: 'Historial & Cotizador'),
              Tab(
                  icon: Icon(Icons.compare_arrows, size: 18),
                  text: 'Comparar Listas'),
            ],
          ),
          const SizedBox(height: 8),
          Expanded(
            child: TabBarView(
              controller: _tabCtrl,
              children: [
                _buildTabHistorial(currency),
                _buildTabComparador(currency),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabHistorial(NumberFormat currency) {
    if (widget.listas.isEmpty) {
      return const Center(
        child: Text('No hay listas en el historial. Subí un Excel o PDF.'),
      );
    }

    final _ListaHistorica activa = widget.listas.firstWhere(
      (l) => l.id == (_idListaA ?? widget.listas.first.id),
      orElse: () => widget.listas.first,
    );

    final filtrados = activa.items.where((i) {
      if (_busqueda.isEmpty) return true;
      final q = _busqueda.toLowerCase();
      return i.descripcion.toLowerCase().contains(q) ||
          i.codigo.toLowerCase().contains(q) ||
          i.presentacion.toLowerCase().contains(q);
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              const Icon(Icons.folder_open,
                  size: 18, color: SWTheme.primaryNavy),
              const SizedBox(width: 8),
              Expanded(
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: activa.id,
                    isExpanded: true,
                    items: widget.listas.map((l) {
                      return DropdownMenuItem<String>(
                        value: l.id,
                        child: Text(
                          '${l.nombreProveedor} [${l.periodoMes}] (${l.items.length} prod.)',
                          style: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.bold),
                        ),
                      );
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _idListaA = val);
                    },
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Editar nombre y período',
                icon: const Icon(Icons.edit_outlined,
                    color: SWTheme.primaryBlue, size: 20),
                onPressed: () => _abrirDialogoEditarLista(activa),
              ),
              IconButton(
                tooltip: 'Actualizar esta lista por %',
                icon: const Icon(Icons.percent,
                    color: SWTheme.primaryBlue, size: 20),
                onPressed: () => _abrirDialogoAjustePct(activa),
              ),
              IconButton(
                tooltip: 'Eliminar esta lista',
                icon: const Icon(Icons.delete_outline,
                    color: SWTheme.dangerRed, size: 20),
                onPressed: () => widget.onEliminarLista(activa.id),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          decoration: InputDecoration(
            hintText: 'Buscar en ${activa.nombreProveedor}...',
            prefixIcon: const Icon(Icons.search, size: 18),
            suffixIcon: _busqueda.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear, size: 16),
                    onPressed: () => setState(() => _busqueda = ''),
                  )
                : null,
            contentPadding: EdgeInsets.zero,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          ),
          onChanged: (val) => setState(() => _busqueda = val),
        ),
        const SizedBox(height: 6),
        Text(
          '${filtrados.length} productos listados:',
          style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: Colors.blueGrey.shade700),
        ),
        const SizedBox(height: 4),
        Expanded(
          child: ListView.separated(
            itemCount: filtrados.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (ctx, idx) {
              final it = filtrados[idx];
              return ListTile(
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                title: Text(it.descripcion,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 13)),
                subtitle: Text(
                  '${it.codigo.isNotEmpty ? 'Cód: ${it.codigo} • ' : ''}${it.presentacion.isNotEmpty ? '${it.presentacion} • ' : ''}Área: ${it.areaSugerida}',
                  style:
                      TextStyle(fontSize: 11, color: Colors.blueGrey.shade600),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      currency.format(it.precio),
                      style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: SWTheme.primaryNavy),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: SWTheme.primaryBlue,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        visualDensity: VisualDensity.compact,
                      ),
                      onPressed: () =>
                          widget.onSeleccionarParaUso(activa, it),
                      child: const Text('Cotizar',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildTabComparador(NumberFormat currency) {
    if (widget.listas.length < 2) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Se necesitan al menos 2 listas en el historial para comparar.\nSubí otra lista o generá una por porcentaje.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    final _ListaHistorica listaA = widget.listas.firstWhere(
      (l) => l.id == _idListaA,
      orElse: () => widget.listas.first,
    );

    final _ListaHistorica listaB = widget.listas.firstWhere(
      (l) => l.id == _idListaB,
      orElse: () => widget.listas[1],
    );

    final filas = _construirFilasComparacion(listaA, listaB).where((f) {
      if (_busqueda.isEmpty) return true;
      final q = _busqueda.toLowerCase();
      final it = f.a ?? f.b;
      if (it == null) return false;
      return it.descripcion.toLowerCase().contains(q) ||
          it.codigo.toLowerCase().contains(q);
    }).toList();

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue.shade200),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: listaA.id,
                    isExpanded: true,
                    items: widget.listas.map((l) {
                      return DropdownMenuItem<String>(
                        value: l.id,
                        child: Text(
                          'A: ${l.nombreProveedor} (${l.periodoMes})',
                          style: const TextStyle(
                              fontSize: 11, fontWeight: FontWeight.bold),
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _idListaA = val);
                    },
                  ),
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 6),
              child: Icon(Icons.compare, color: Colors.blueGrey, size: 20),
            ),
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  color: Colors.purple.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.purple.shade200),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: listaB.id,
                    isExpanded: true,
                    items: widget.listas.map((l) {
                      return DropdownMenuItem<String>(
                        value: l.id,
                        child: Text(
                          'B: ${l.nombreProveedor} (${l.periodoMes})',
                          style: const TextStyle(
                              fontSize: 11, fontWeight: FontWeight.bold),
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _idListaB = val);
                    },
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        TextField(
          decoration: InputDecoration(
            hintText: 'Filtrar comparación por reactivo...',
            prefixIcon: const Icon(Icons.search, size: 18),
            contentPadding: EdgeInsets.zero,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          ),
          onChanged: (val) => setState(() => _busqueda = val),
        ),
        const SizedBox(height: 6),
        Expanded(
          child: ListView.separated(
            itemCount: filas.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (ctx, idx) {
              final f = filas[idx];
              final itA = f.a;
              final itB = f.b;
              final base = itA ?? itB!;

              double diffPct = 0.0;
              double diffNominal = 0.0;
              final ambos = itA != null && itB != null;
              if (itA != null && itB != null && itA.precio > 0) {
                diffNominal = itB.precio - itA.precio;
                diffPct = (diffNominal / itA.precio) * 100.0;
              }

              final Color colorDiff = diffNominal > 0
                  ? Colors.red.shade700
                  : (diffNominal < 0
                      ? Colors.green.shade700
                      : Colors.blueGrey);

              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Expanded(
                      flex: 4,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(base.descripcion,
                              style: const TextStyle(
                                  fontSize: 12, fontWeight: FontWeight.bold)),
                          Text(
                            '${base.codigo.isNotEmpty ? 'Cód: ${base.codigo} • ' : ''}${base.presentacion}',
                            style: TextStyle(
                                fontSize: 10, color: Colors.blueGrey.shade600),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: Text(
                        itA != null ? currency.format(itA.precio) : 'No figura',
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: itA != null ? null : Colors.grey,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: Text(
                        itB != null ? currency.format(itB.precio) : 'No figura',
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: itB != null ? SWTheme.primaryNavy : Colors.grey,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 65,
                      child: Text(
                        ambos
                            ? '${diffPct >= 0 ? '+' : ''}${diffPct.toStringAsFixed(1)}%'
                            : '-',
                        textAlign: TextAlign.right,
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: colorDiff),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

const Map<String, List<String>> _sinonimosAnalito = {
  'glucemia': ['glucosa', 'glicemia', 'glucemia'],
  'glicemia': ['glucosa', 'glicemia', 'glucemia'],
  'glucosa': ['glucosa', 'glicemia', 'glucemia'],
  'uremia': ['urea', 'uremia'],
  'urea': ['urea', 'uremia'],
  'uricemia': ['acido urico', 'uricemia'],
  'urico': ['acido urico', 'uricemia'],
  'trigliceridos': ['trigliceridos', 'triglicerido'],
  'ferremia': ['hierro', 'ferremia'],
  'got': ['got', 'ast', 'transaminasa'],
  'gpt': ['gpt', 'alt', 'transaminasa'],
  'ast': ['got', 'ast', 'transaminasa'],
  'alt': ['gpt', 'alt', 'transaminasa'],
  'tp': ['protrombina', 'quick'],
  'quick': ['protrombina', 'quick'],
  'ttpa': ['ttpa', 'kptt', 'tromboplastina'],
  'kptt': ['ttpa', 'kptt', 'tromboplastina'],
  'tsh': ['tsh', 'tirotrofina'],
  'pcr': ['proteina c reactiva', 'pcr'],
  'cpk': ['cpk', 'creatinquinasa', 'creatina quinasa'],
  'ggt': ['ggt', 'gamma glutamil'],
  'bilirrubinemia': ['bilirrubina'],
  'proteinas': ['proteinas totales'],
};

const Set<String> _palabrasVacias = {
  'serico', 'serica', 'sangre', 'del', 'por', 'directa', 'indirecta',
  'suero', 'cuantitativo', 'cuantitativa', 'orina', 'plasma',
};

List<String> _terminosDeBusqueda(String texto, EntradaNomencladorBioq? nom) {
  final fuentes = <String>[
    texto.replaceFirst(RegExp(r'^\s*[0-9]+\s*[·\-]?\s*'), ''),
    if (nom != null) nom.practica,
    if (nom != null) ...nom.alias,
  ];
  final terminos = <String>{};
  for (final f in fuentes) {
    for (final t in _normalizarTexto(f).split(' ')) {
      if (t.length < 3 && !_sinonimosAnalito.containsKey(t)) continue;
      if (_palabrasVacias.contains(t)) continue;
      final sin = _sinonimosAnalito[t];
      if (sin != null) {
        terminos.addAll(sin);
      } else if (t.length >= 4) {
        terminos.add(t);
      }
    }
  }
  return terminos.toList();
}

/// Busca en la lista de precios los reactivos que coinciden con la práctica.
List<_ItemPrecioImportado> _sugerirReactivos(List<_ItemPrecioImportado> lista,
    String texto, EntradaNomencladorBioq? nom) {
  final terminos = _terminosDeBusqueda(texto, nom);
  if (terminos.isEmpty) return [];
  final puntuados = <MapEntry<_ItemPrecioImportado, double>>[];
  for (final it in lista) {
    final d =
        ' ${_normalizarTexto(it.descripcion)} ${_normalizarTexto(it.presentacion)} ';
    var puntos = 0.0;
    for (final t in terminos) {
      if (d.contains(' $t ')) {
        puntos += 10;
      } else if (d.contains(t)) {
        puntos += 6;
      }
    }
    if (puntos >= 6) puntuados.add(MapEntry(it, puntos - d.length / 100.0));
  }
  puntuados.sort((a, b) => b.value.compareTo(a.value));
  return puntuados.take(5).map((e) => e.key).toList();
}

/// Precio tal cual figura en la lista (sin redondear a enteros).
String _txtPrecio(double v) {
  if (!v.isFinite) return '';
  if (v == v.roundToDouble()) return v.toStringAsFixed(0);
  var t = v.toStringAsFixed(4);
  t = t.replaceFirst(RegExp(r'0+$'), '');
  if (t.endsWith('.')) t = t.substring(0, t.length - 1);
  return t;
}

double? _detPorKit(_ItemPrecioImportado it) {
  final t = '${it.presentacion} ${it.descripcion}';
  final m = RegExp(r'(\d{2,5})\s*(?:det\.?|dets|determ\w*|tests?)',
          caseSensitive: false)
      .firstMatch(t);
  if (m == null) return null;
  final n = double.tryParse(m.group(1) ?? '');
  return (n != null && n >= 10) ? n : null;
}

class _EstadoRent {
  final double peor;
  final String metodo;
  _EstadoRent(this.peor, this.metodo);
}

class _CompProv {
  final String proveedor;
  final String periodo;
  final _ItemPrecioImportado item;
  _CompProv(this.proveedor, this.periodo, this.item);
}

EntradaNomencladorBioq? _nomencladorPorTexto(String texto) {
  final m = RegExp(r'^\s*([0-9]+)').firstMatch(texto);
  if (m != null) {
    final e = NomencladorBioquimico.buscarPorCodigo(m.group(1) ?? '');
    if (e != null) return e;
  }
  final exacto = NomencladorBioquimico.buscarPorNombre(texto);
  if (exacto != null) return exacto;
  final q = _normalizarTexto(
      texto.replaceFirst(RegExp(r'^\s*[0-9]+\s*[·\-]?\s*'), ''));
  if (q.length < 4) return null;
  for (final e in NomencladorBioquimico.todas) {
    final p = _normalizarTexto(e.practica);
    if (p == q || p.startsWith('$q ')) return e;
  }
  return null;
}

String _areaDesdeNombre(String nombre) {
  final t = _normalizarTexto(nombre);
  bool tiene(List<String> ks) => ks.any((k) => t.contains(k));
  if (tiene(['protrombina', 'quick', 'kptt', 'ttpa', 'fibrinogeno', 'coagulograma'])) {
    return 'Hemostasia';
  }
  if (tiene(['hemograma', 'hemoglobina', 'hematocrito', 'plaquetas', 'leucocitos', 'reticulocitos', 'eritrosedimentacion', 'formula leucocitaria'])) {
    return 'Hematología';
  }
  if (tiene(['tsh', 'cortisol', 'insulina', 'prolactina', 'estradiol', 'progesterona', 'testosterona', 'fsh', 'lh '])) {
    return 'Endocrinología';
  }
  if (tiene(['orina', 'sedimento'])) return 'Urianálisis';
  return 'Química Clínica';
}

/// Calculadora: se escribe el código (por ejemplo 412) y, con la lista de
/// precios, calcula el costo real, un precio sugerido de cobro y la
/// rentabilidad real con contado y con cada obra social.
class _CalculadoraPrecioScreen extends StatefulWidget {
  final List<_ListaHistorica> listas;
  final String? listaActivaId;
  final LabConfig config;
  final void Function(Determinacion) onGuardar;

  const _CalculadoraPrecioScreen({
    required this.listas,
    required this.listaActivaId,
    required this.config,
    required this.onGuardar,
  });

  @override
  State<_CalculadoraPrecioScreen> createState() =>
      _CalculadoraPrecioScreenState();
}

class _CalculadoraPrecioScreenState extends State<_CalculadoraPrecioScreen> {
  final _codigoCtrl = TextEditingController();
  final _precioKitCtrl = TextEditingController();
  final _detNomCtrl = TextEditingController(text: '100');
  final _calCtrl = TextEditingController(text: '6');
  final _cciCtrl = TextEditingController(text: '10');
  final _consCtrl = TextEditingController(text: '450');
  final _repCtrl = TextEditingController(text: '2');
  final _metaCtrl = TextEditingController(text: '25');
  final _cobroCtrl = TextEditingController();
  final _volCtrl = TextEditingController(text: '0');

  String? _listaId;
  EntradaNomencladorBioq? _nom;
  List<_ItemPrecioImportado> _sug = [];
  List<_CompProv> _comp = [];
  _ItemPrecioImportado? _sel;
  List<ObraSocialPago> _os = [];
  bool _cobroManual = false;
  final NumberFormat _fmt =
      NumberFormat.currency(locale: 'es_AR', symbol: '\$', decimalDigits: 2);

  List<TextEditingController> get _todos => [
        _precioKitCtrl,
        _detNomCtrl,
        _calCtrl,
        _cciCtrl,
        _consCtrl,
        _repCtrl,
        _metaCtrl,
        _cobroCtrl,
        _volCtrl,
      ];

  @override
  void initState() {
    super.initState();
    _listaId = widget.listaActivaId ??
        (widget.listas.isNotEmpty ? widget.listas.first.id : null);
    for (final c in [
      _precioKitCtrl,
      _detNomCtrl,
      _calCtrl,
      _cciCtrl,
      _consCtrl,
      _repCtrl,
      _metaCtrl,
    ]) {
      c.addListener(_sincronizarCobro);
    }
    _cargarDatos();
  }

  @override
  void dispose() {
    for (final c in _todos) {
      c.dispose();
    }
    _codigoCtrl.dispose();
    super.dispose();
  }

  Future<void> _cargarDatos() async {
    final os = (await ObraSocialPago.cargarTodas())
        .where((o) => o.valorUb > 0)
        .toList();
    var meta = 25.0;
    try {
      final dir = await getApplicationDocumentsDirectory();
      final f = File('${dir.path}/biocostos_tendencias_cfg.json');
      if (await f.exists()) {
        final d = jsonDecode(await f.readAsString());
        if (d is Map) {
          final v = double.tryParse((d['meta'] ?? '').toString());
          if (v != null && v > 0 && v < 100) meta = v;
        }
      }
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _os = os;
      _metaCtrl.text = meta.toStringAsFixed(0);
    });
  }

  double _v(TextEditingController c) =>
      double.tryParse(c.text.trim().replaceAll(',', '.')) ?? 0.0;

  _ListaHistorica? _listaActual() {
    for (final l in widget.listas) {
      if (l.id == _listaId) return l;
    }
    return null;
  }

  String _nombre() =>
      _nom != null ? '${_nom!.codigo} · ${_nom!.practica}' : _codigoCtrl.text.trim();

  Determinacion _temporal({double? precioKit, double? detNominales}) {
    final cobro = _v(_cobroCtrl);
    final dn = detNominales ?? _v(_detNomCtrl);
    return Determinacion(
      id: 'calculadora',
      nombre: _nombre(),
      area: _areaDesdeNombre(_nombre()),
      precioKit: precioKit ?? _v(_precioKitCtrl),
      detNominales: dn > 0 ? dn : 100.0,
      consumoCalibracion: _v(_calCtrl),
      consumoCci: _v(_cciCtrl),
      costoConsumibles: _v(_consCtrl),
      tasaRepeticionPct: _v(_repCtrl),
      arancelCobrado: cobro,
      volumenMensualEstimado: _v(_volCtrl).toInt(),
      ub: _nom?.ub ?? 0.0,
      precioContado: cobro,
    );
  }

  double _sugeridoPara(Determinacion d) {
    final meta = _v(_metaCtrl);
    if (d.precioKit <= 0 || meta <= 0 || meta >= 100) return 0.0;
    final costo = d.costoTotalUnit(widget.config);
    return ((costo / (1.0 - meta / 100.0)) / 10.0).ceil() * 10.0;
  }

  void _sincronizarCobro() {
    if (_cobroManual) return;
    final sug = _sugeridoPara(_temporal());
    final nuevo = sug > 0 ? sug.toStringAsFixed(0) : '';
    if (_cobroCtrl.text != nuevo) _cobroCtrl.text = nuevo;
  }

  void _buscar() {
    final texto = _codigoCtrl.text.trim();
    final nom = texto.isNotEmpty ? _nomencladorPorTexto(texto) : null;
    final lista = _listaActual();
    final sug = (lista != null && texto.length >= 2)
        ? _sugerirReactivos(lista.items, texto, nom)
        : <_ItemPrecioImportado>[];
    final comp = <_CompProv>[];
    if (texto.length >= 2) {
      for (final l in widget.listas) {
        final r = _sugerirReactivos(l.items, texto, nom);
        if (r.isNotEmpty) comp.add(_CompProv(l.nombreProveedor, l.periodoMes, r.first));
      }
    }
    setState(() {
      _nom = nom;
      _sug = sug;
      _comp = comp;
      _sel = null;
      _cobroManual = false;
    });
    if (sug.isNotEmpty) {
      _elegir(sug.first);
    } else {
      _precioKitCtrl.clear();
    }
  }

  void _elegir(_ItemPrecioImportado it) {
    setState(() => _sel = it);
    final dets = _detPorKit(it);
    if (dets != null) _detNomCtrl.text = dets.toStringAsFixed(0);
    _precioKitCtrl.text = _txtPrecio(it.precio);
  }

  void _guardar() {
    final d = _temporal();
    if (d.precioKit <= 0 || d.arancelCobrado <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Completá el precio del kit y el precio a cobrar.')),
      );
      return;
    }
    final lista = _listaActual();
    final id = DateTime.now().millisecondsSinceEpoch.toString();
    final nueva = Determinacion(
      id: id,
      nombre: d.nombre.isEmpty ? 'Práctica' : d.nombre,
      area: d.area,
      precioKit: d.precioKit,
      detNominales: d.detNominales,
      consumoCalibracion: d.consumoCalibracion,
      consumoCci: d.consumoCci,
      costoConsumibles: d.costoConsumibles,
      tasaRepeticionPct: d.tasaRepeticionPct,
      arancelCobrado: d.arancelCobrado,
      volumenMensualEstimado: d.volumenMensualEstimado,
      proveedor: lista?.nombreProveedor ?? '',
      ub: d.ub,
      precioContado: d.precioContado,
    );
    widget.onGuardar(nueva);
    if (d.ub > 0) _guardarUbDeterminacion(id, d.ub);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Guardada en el Catálogo.')),
    );
  }

  Color _color(double m, double meta) => m < 0
      ? SWTheme.dangerRed
      : (m < meta ? SWTheme.alertOrange : SWTheme.successGreen);

  Widget _tarjeta(String titulo, Widget child) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(titulo,
                style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: SWTheme.primaryNavy)),
            const SizedBox(height: 10),
            child,
          ],
        ),
      ),
    );
  }

  Widget _dato(String etiqueta, String valor, {Color? color, bool fuerte = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(etiqueta,
                style: TextStyle(fontSize: 12, color: Colors.blueGrey.shade700)),
          ),
          Text(valor,
              style: TextStyle(
                  fontSize: fuerte ? 15 : 13,
                  fontWeight: FontWeight.bold,
                  color: color ?? SWTheme.primaryNavy)),
        ],
      ),
    );
  }

  Widget _numero(String etiqueta, TextEditingController c) {
    return SizedBox(
      width: 150,
      child: TextField(
        controller: c,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(labelText: etiqueta, isDense: true),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lista = _listaActual();
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(title: const Text('Calculadora de precio')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          _tarjeta(
            '1. Práctica y reactivo',
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _codigoCtrl,
                  onChanged: (_) => _buscar(),
                  decoration: const InputDecoration(
                    labelText: 'Código o nombre de la práctica',
                    hintText: 'Ej: 412  o  glucemia',
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
                if (_nom != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      'Nomenclador: ${_nom!.codigo} · ${_nom!.practica} · ${_nom!.ub} UB',
                      style: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                  ),
                const SizedBox(height: 10),
                if (widget.listas.isEmpty)
                  Text(
                    'Todavía no hay listas de precios. Cargá una en el Catálogo (Subir Excel / CSV o PDF) para que la calculadora tome los reactivos.',
                    style: TextStyle(fontSize: 12, color: Colors.blueGrey.shade600),
                  )
                else
                  DropdownButtonFormField<String>(
                    value: _listaId,
                    isExpanded: true,
                    decoration: const InputDecoration(
                        labelText: 'Lista de precios', isDense: true),
                    items: [
                      for (final l in widget.listas)
                        DropdownMenuItem<String>(
                          value: l.id,
                          child: Text('${l.nombreProveedor} (${l.periodoMes})',
                              overflow: TextOverflow.ellipsis),
                        ),
                    ],
                    onChanged: (v) {
                      setState(() => _listaId = v);
                      _buscar();
                    },
                  ),
                if (_sug.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    'Reactivos de ${lista?.nombreProveedor ?? 'la lista'} que coinciden (se eligió el primero; tocá otro para cambiar):',
                    style: const TextStyle(fontSize: 11),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      for (final it in _sug)
                        ChoiceChip(
                          selected: identical(it, _sel),
                          label: Text(
                            '${it.descripcion} · ${_fmt.format(it.precio)}',
                            style: const TextStyle(fontSize: 10.5),
                          ),
                          onSelected: (_) {
                            _cobroManual = false;
                            _elegir(it);
                          },
                        ),
                    ],
                  ),
                ] else if (_codigoCtrl.text.trim().length >= 2 && widget.listas.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text(
                      'No encontré reactivos que coincidan en esta lista. Ingresá el precio del kit a mano.',
                      style: TextStyle(fontSize: 12, color: Colors.blueGrey.shade600),
                    ),
                  ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _numero('Precio del kit (\$)', _precioKitCtrl),
                    _numero('Determinaciones por kit', _detNomCtrl),
                  ],
                ),
                ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: const Text('Parámetros de costo',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _numero('Calibración (det.)', _calCtrl),
                        _numero('Controles CCI (det.)', _cciCtrl),
                        _numero('Descartables (\$)', _consCtrl),
                        _numero('Repeticiones (%)', _repCtrl),
                        _numero('Volumen mensual (opcional)', _volCtrl),
                      ],
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ],
            ),
          ),
          _tarjeta(
            '2. Precio de cobro',
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.end,
                  children: [
                    _numero('Margen objetivo (%)', _metaCtrl),
                    SizedBox(
                      width: 170,
                      child: TextField(
                        controller: _cobroCtrl,
                        onChanged: (_) => _cobroManual = true,
                        keyboardType:
                            const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(
                            labelText: 'Precio que voy a cobrar (\$)',
                            isDense: true),
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        _cobroManual = false;
                        _sincronizarCobro();
                      },
                      child: const Text('Usar el sugerido'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                AnimatedBuilder(
                  animation: Listenable.merge(_todos),
                  builder: (context, _) => _resultado(),
                ),
              ],
            ),
          ),
          if (_comp.length > 1) _tarjeta('Comparación entre listas de precios', _comparacion()),
        ],
      ),
    );
  }

  Widget _resultado() {
    final d = _temporal();
    if (d.precioKit <= 0) {
      return Text(
        'Escribí el código de la práctica arriba: la calculadora busca el reactivo en la lista. También podés ingresar el precio del kit a mano.',
        style: TextStyle(fontSize: 12, color: Colors.blueGrey.shade600),
      );
    }
    final cfg = widget.config;
    final costo = d.costoTotalUnit(cfg);
    final meta = _v(_metaCtrl);
    final sugerido = _sugeridoPara(d);
    final cobro = _v(_cobroCtrl);
    final mContado = cobro > 0 ? (cobro - costo) / cobro * 100.0 : null;
    final infl = cfg.inflacionInsumosMensual;

    final perdidas = <String>[];
    final bajas = <String>[];
    final filasOs = <Widget>[];
    if (mContado != null) {
      final txt = 'Contado ${mContado.toStringAsFixed(1)} %';
      if (mContado < 0) {
        perdidas.add(txt);
      } else if (mContado < meta) {
        bajas.add(txt);
      }
    }
    if (_nom != null) {
      for (final o in _os) {
        final deb =
            o.debitoPct < 0 ? 0.0 : (o.debitoPct > 100 ? 100.0 : o.debitoPct);
        final neto = _nom!.ub * o.valorUb * (1.0 - deb / 100.0);
        final factor = math.pow(
            1.0 + (infl.isFinite ? infl : 0.0) / 100.0, o.plazoDias / 30.0);
        final real = factor > 0 ? neto / factor : neto;
        final mReal = real > 0 ? (real - costo) / real * 100.0 : -100.0;
        final txt = '${o.obraSocial} ${mReal.toStringAsFixed(1)} %';
        if (mReal < 0) {
          perdidas.add(txt);
        } else if (mReal < meta) {
          bajas.add(txt);
        }
        filasOs.add(_dato(
          '${o.obraSocial} (cobra ${_fmt.format(neto)} a ${o.plazoDias} días)',
          '${mReal.toStringAsFixed(1)} % real',
          color: _color(mReal, meta),
        ));
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (perdidas.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: SWTheme.dangerRed.withOpacity(0.08),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: SWTheme.dangerRed),
            ),
            child: Text(
              '⛔ NO RENTABLE: esta práctica pierde dinero con ${perdidas.join(', ')}.',
              style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: SWTheme.dangerRed),
            ),
          )
        else if (bajas.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: SWTheme.alertOrange.withOpacity(0.08),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: SWTheme.alertOrange),
            ),
            child: Text(
              '⚠ Margen por debajo del objetivo (${meta.toStringAsFixed(0)} %) con ${bajas.join(', ')}.',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: SWTheme.primaryBlue.withOpacity(0.08),
            borderRadius: BorderRadius.circular(10),
          ),
          child: _dato(
            'Precio sugerido de cobro (contado)',
            sugerido > 0 ? _fmt.format(sugerido) : '-',
            fuerte: true,
          ),
        ),
        const SizedBox(height: 10),
        _dato('Costo real por determinación', _fmt.format(costo), fuerte: true),
        _dato('   Reactivo (con calibración, CCI y repeticiones)',
            _fmt.format(d.costoReactivoUnit)),
        _dato('   Descartables', _fmt.format(d.costoConsumibles)),
        _dato('   Calidad (CCE)', _fmt.format(d.costoCalidadUnit(cfg))),
        _dato('   Estructura fija', _fmt.format(d.costoFijoUnit(cfg))),
        _dato('   Contingencia', _fmt.format(d.contingenciaUnit(cfg))),
        const Divider(height: 18),
        const Text('Rentabilidad real con el precio que voy a cobrar',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        if (mContado != null)
          _dato(
            'Contado (cobra ${_fmt.format(cobro)})',
            '${mContado.toStringAsFixed(1)} %',
            color: _color(mContado, meta),
          ),
        if (_nom == null)
          Text(
            'Escribí un código del nomenclador (por ejemplo 412) para comparar con las obras sociales.',
            style: TextStyle(fontSize: 11, color: Colors.blueGrey.shade600),
          )
        else if (_os.isEmpty)
          Text(
            'Cargá obras sociales con su valor de UB (pestaña Obras soc.) para compararlas acá.',
            style: TextStyle(fontSize: 11, color: Colors.blueGrey.shade600),
          )
        else
          ...filasOs,
        const SizedBox(height: 12),
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
              backgroundColor: SWTheme.primaryBlue,
              padding: const EdgeInsets.symmetric(vertical: 12)),
          icon: const Icon(Icons.save_alt, color: Colors.white, size: 18),
          label: const Text('Guardar en el Catálogo',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          onPressed: _guardar,
        ),
      ],
    );
  }

  Widget _comparacion() {
    final filas = <MapEntry<_CompProv, double>>[];
    final dn = _v(_detNomCtrl);
    for (final c in _comp) {
      final dets = _detPorKit(c.item) ?? dn;
      final d = _temporal(precioKit: c.item.precio, detNominales: dets);
      filas.add(MapEntry(c, d.costoTotalUnit(widget.config)));
    }
    filas.sort((a, b) => a.value.compareTo(b.value));
    return Column(
      children: [
        for (var i = 0; i < filas.length; i++)
          _dato(
            '${filas[i].key.proveedor} (${filas[i].key.periodo})${i == 0 ? '  · más barato' : ''}\n${filas[i].key.item.descripcion} · ${_fmt.format(filas[i].key.item.precio)}',
            'costo ${_fmt.format(filas[i].value)}',
            color: i == 0 ? SWTheme.successGreen : null,
          ),
      ],
    );
  }
}

class _FilaComparacion {
  final _ItemPrecioImportado? a;
  final _ItemPrecioImportado? b;
  _FilaComparacion(this.a, this.b);
}

String _normalizarTexto(String s) {
  var t = s.toLowerCase();
  const conTilde = 'áàäâéèëêíìïîóòöôúùüûñ';
  const sinTilde = 'aaaaeeeeiiiioooouuuun';
  for (var i = 0; i < conTilde.length; i++) {
    t = t.replaceAll(conTilde[i], sinTilde[i]);
  }
  return t.replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();
}

/// Une las dos listas: cada producto de A con su par en B (por código o por nombre
/// normalizado) y, además, los productos que figuran solo en B.
List<_FilaComparacion> _construirFilasComparacion(
    _ListaHistorica la, _ListaHistorica lb) {
  final porCodigo = <String, _ItemPrecioImportado>{};
  final porNombre = <String, _ItemPrecioImportado>{};
  for (final b in lb.items) {
    if (b.codigo.isNotEmpty) porCodigo[b.codigo.trim().toLowerCase()] = b;
    porNombre[_normalizarTexto(b.descripcion)] = b;
  }
  final usados = <_ItemPrecioImportado>{};
  final filas = <_FilaComparacion>[];
  for (final a in la.items) {
    _ItemPrecioImportado? b;
    if (a.codigo.isNotEmpty) b = porCodigo[a.codigo.trim().toLowerCase()];
    b ??= porNombre[_normalizarTexto(a.descripcion)];
    if (b != null) usados.add(b);
    filas.add(_FilaComparacion(a, b));
  }
  for (final b in lb.items) {
    if (!usados.contains(b)) filas.add(_FilaComparacion(null, b));
  }
  return filas;
}

class _FormularioDeterminacion extends StatefulWidget {
  final Determinacion? itemInicial;
  final String? areaSugerida;
  final _ItemPrecioImportado? itemPrecargadoDeLista;
  final List<_ItemPrecioImportado> listaPrecios;
  final String nombreListaActiva;
  final Function(Determinacion) onGuardar;
  final List<ObraSocialPago> obrasSociales;
  final LabConfig config;
  final String proveedorLista;
  final List<_ListaHistorica> listas;
  final String? listaActivaId;

  const _FormularioDeterminacion({
    this.itemInicial,
    this.areaSugerida,
    this.itemPrecargadoDeLista,
    required this.listaPrecios,
    required this.nombreListaActiva,
    required this.onGuardar,
    required this.obrasSociales,
    required this.config,
    required this.proveedorLista,
    required this.listas,
    required this.listaActivaId,
  });

  @override
  State<_FormularioDeterminacion> createState() =>
      _FormularioDeterminacionState();
}

class _FormularioDeterminacionState extends State<_FormularioDeterminacion> {
  final _nombreCtrl = TextEditingController();
  final _precioKitCtrl = TextEditingController();
  final _detNominalesCtrl = TextEditingController();
  final _calibCtrl = TextEditingController();
  final _cciCtrl = TextEditingController();
  final _consumiblesCtrl = TextEditingController();
  final _repeticionCtrl = TextEditingController();
  final _arancelCtrl = TextEditingController();
  final _volumenCtrl = TextEditingController();
  final _nuevaAreaCtrl = TextEditingController();

  bool _modoMultirreactivo = false;
  final List<_ReactivoItemForm> _reactivos = [];

  bool _modoNbu = false;
  String? _osSelId;
  String? _listaSelId;
  bool _precioAuto = false;

  _ListaHistorica? get _listaSel {
    for (final l in widget.listas) {
      if (l.id == _listaSelId) return l;
    }
    return null;
  }

  List<_ItemPrecioImportado> get _itemsLista =>
      _listaSel?.items ?? widget.listaPrecios;

  String get _nombreLista => _listaSel != null
      ? '${_listaSel!.nombreProveedor} (${_listaSel!.periodoMes})'
      : widget.nombreListaActiva;

  String get _proveedorLista =>
      _listaSel?.nombreProveedor ?? widget.proveedorLista;

  final _contadoCtrl = TextEditingController();
  String _proveedorSel = '';
  bool _precioManual = false;
  List<_ItemPrecioImportado> _sugeridos = [];
  EntradaNomencladorBioq? _nomSugerida;
  String? _avisoAuto;
  final _ubCtrl = TextEditingController();
  final _valorUbCtrl = TextEditingController(text: '1500');
  final _debitoPctCtrl = TextEditingController(text: '3.0');

  String _area = 'Hemostasia';
  bool _modoNuevaArea = false;

  @override
  void initState() {
    super.initState();
    _listaSelId = widget.listaActivaId ??
        (widget.listas.isNotEmpty ? widget.listas.first.id : null);
    if (widget.itemInicial != null) {
      final i = widget.itemInicial!;
      _nombreCtrl.text = i.nombre;
      _area = i.area;
      _precioKitCtrl.text = i.precioKit.toString();
      _detNominalesCtrl.text = i.detNominales.toString();
      _calibCtrl.text = i.consumoCalibracion.toString();
      _cciCtrl.text = i.consumoCci.toString();
      _consumiblesCtrl.text = i.costoConsumibles.toString();
      _repeticionCtrl.text = i.tasaRepeticionPct.toString();
      _arancelCtrl.text = i.arancelCobrado.toString();
      _volumenCtrl.text = i.volumenMensualEstimado.toString();
      _proveedorSel = i.proveedor;
      _precioManual = true;
      if (i.ub > 0) _ubCtrl.text = i.ub.toString();
      if (i.precioContado > 0 &&
          (i.precioContado - i.arancelCobrado).abs() > 0.5) {
        _modoNbu = true;
        _contadoCtrl.text = i.precioContado.toString();
      }
    } else if (widget.itemPrecargadoDeLista != null) {
      _aplicarItemLista(widget.itemPrecargadoDeLista!);
      _proveedorSel = _proveedorLista;
      _precioManual = true;
      _detNominalesCtrl.text = '100';
      _calibCtrl.text = '6';
      _cciCtrl.text = '10';
      _consumiblesCtrl.text = '450';
      _repeticionCtrl.text = '2.0';
      _volumenCtrl.text = '150';
      _recalcularArancelDesdeNbu();
    } else {
      if (widget.areaSugerida != null && widget.areaSugerida != 'Todas') {
        _area = widget.areaSugerida!;
      }
      _detNominalesCtrl.text = '100';
      _calibCtrl.text = '6';
      _cciCtrl.text = '10';
      _consumiblesCtrl.text = '450';
      _repeticionCtrl.text = '2.0';
      _volumenCtrl.text = '150';
      _arancelCtrl.text = '7275';
    }

    if (_reactivos.isEmpty) {
      _reactivos.add(
        _ReactivoItemForm(
          nombreVal: 'Reactivo 1',
          precioVal: 0,
          rendimientoVal: 100,
        ),
      );
    }
  }

  @override
  void dispose() {
    _nombreCtrl.dispose();
    _precioKitCtrl.dispose();
    _detNominalesCtrl.dispose();
    _calibCtrl.dispose();
    _cciCtrl.dispose();
    _consumiblesCtrl.dispose();
    _repeticionCtrl.dispose();
    _arancelCtrl.dispose();
    _volumenCtrl.dispose();
    _nuevaAreaCtrl.dispose();
    _ubCtrl.dispose();
    _contadoCtrl.dispose();
    _valorUbCtrl.dispose();
    _debitoPctCtrl.dispose();
    for (final r in _reactivos) {
      r.dispose();
    }
    super.dispose();
  }

  EntradaNomencladorBioq? _buscarNomenclador(String texto) {
    final m = RegExp(r'^\s*([0-9]+)').firstMatch(texto);
    if (m != null) {
      final e = NomencladorBioquimico.buscarPorCodigo(m.group(1) ?? '');
      if (e != null) return e;
    }
    final exacto = NomencladorBioquimico.buscarPorNombre(texto);
    if (exacto != null) return exacto;
    final q = _normalizarTexto(
        texto.replaceFirst(RegExp(r'^\s*[0-9]+\s*[·\-]?\s*'), ''));
    if (q.length < 4) return null;
    for (final e in NomencladorBioquimico.todas) {
      final p = _normalizarTexto(e.practica);
      if (p == q || p.startsWith('$q ')) return e;
    }
    return null;
  }

  /// Al escribir el nombre: detecta la práctica en el nomenclador (UB) y busca
  /// en la lista de precios los reactivos que coinciden; si no hay precio
  /// cargado, completa el del mejor resultado.
  void _actualizarSugerencias() {
    final texto = _nombreCtrl.text.trim();
    if (texto.length < 3) {
      setState(() {
        _sugeridos = [];
        _nomSugerida = null;
      });
      return;
    }
    final nom = _buscarNomenclador(texto);
    final sug = _sugerirReactivos(_itemsLista, texto, nom);
    setState(() {
      _nomSugerida = nom;
      _sugeridos = sug;
      if (nom != null && _ubCtrl.text.trim().isEmpty) {
        _ubCtrl.text = nom.ub.toString();
        _recalcularArancelDesdeNbu();
      }
    });
    if (!_modoMultirreactivo &&
        !_precioManual &&
        _val(_precioKitCtrl) <= 0 &&
        sug.isNotEmpty) {
      _aplicarSugerido(sug.first, automatico: true);
    }
  }

  void _aplicarSugerido(_ItemPrecioImportado it, {bool automatico = false}) {
    setState(() {
      final dets = _detPorKit(it);
      if (_modoMultirreactivo) {
        _ReactivoItemForm? fila;
        for (final r in _reactivos) {
          if (r.precioEnvase.text.trim().isEmpty) {
            fila = r;
            break;
          }
        }
        if (fila == null) {
          fila = _ReactivoItemForm(
              nombreVal: it.descripcion, precioVal: 0, rendimientoVal: 100);
          _reactivos.add(fila);
        }
        fila.nombre.text = it.descripcion;
        fila.precioEnvase.text = _txtPrecio(it.precio);
        if (dets != null) fila.rendimientoTests.text = dets.toStringAsFixed(0);
      } else {
        _precioKitCtrl.text = _txtPrecio(it.precio);
        if (dets != null) _detNominalesCtrl.text = dets.toStringAsFixed(0);
      }
      _proveedorSel = _proveedorLista;
      _precioAuto = automatico;
      _avisoAuto =
          '${automatico ? 'Cargado automáticamente' : 'Cargado'} de la lista: ${it.descripcion} (\$${it.precio.toStringAsFixed(2)}). Verificá que sea el reactivo correcto y las determinaciones por kit.';
    });
  }

  Widget _panelSugerencias() {
    final nom = _nomSugerida;
    if (nom == null && _sugeridos.isEmpty && _avisoAuto == null) {
      return const SizedBox.shrink();
    }
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFF0FDF4),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFF86EFAC)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (nom != null)
            Text(
              'Nomenclador: ${nom.codigo} · ${nom.practica} · ${nom.ub} UB (se usan para comparar con las obras sociales)',
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
            ),
          if (_avisoAuto != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(_avisoAuto!, style: const TextStyle(fontSize: 11)),
            ),
          if (_sugeridos.isNotEmpty) ...[
            const SizedBox(height: 6),
            const Text(
              'Reactivos de la lista que coinciden (tocá uno para cambiar):',
              style: TextStyle(fontSize: 11),
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                for (final it in _sugeridos)
                  ActionChip(
                    label: Text(
                      '${it.descripcion} · \$${it.precio.toStringAsFixed(2)}',
                      style: const TextStyle(fontSize: 10.5),
                    ),
                    onPressed: () {
                      _precioManual = true;
                      _aplicarSugerido(it);
                    },
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  void _aplicarItemLista(_ItemPrecioImportado it) {
    setState(() {
      _nombreCtrl.text = it.descripcion;
      _precioKitCtrl.text = _txtPrecio(it.precio);
      _area = it.areaSugerida;
    });
  }

  Future<_ItemPrecioImportado?> _elegirDeLista() {
    return showDialog<_ItemPrecioImportado>(
      context: context,
      builder: (ctx) {
        String q = '';
        return StatefulBuilder(
          builder: (ctx2, setDlg) {
            final t = q.trim().toLowerCase();
            final filtrados = _itemsLista.where((it) {
              if (t.isEmpty) return true;
              return it.descripcion.toLowerCase().contains(t) ||
                  it.codigo.toLowerCase().contains(t) ||
                  it.presentacion.toLowerCase().contains(t);
            }).toList();
            return AlertDialog(
              title: Text(
                'Lista: ${_nombreLista}',
                style: const TextStyle(fontSize: 14),
              ),
              content: SizedBox(
                width: double.maxFinite,
                height: 420,
                child: Column(
                  children: [
                    TextField(
                      autofocus: true,
                      decoration: const InputDecoration(
                        hintText: 'Buscar reactivo o código...',
                        prefixIcon: Icon(Icons.search, size: 18),
                        isDense: true,
                      ),
                      onChanged: (v) => setDlg(() => q = v),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: filtrados.isEmpty
                          ? const Center(child: Text('Sin resultados'))
                          : ListView.separated(
                              itemCount: filtrados.length,
                              separatorBuilder: (_, __) =>
                                  const Divider(height: 1),
                              itemBuilder: (c, i) {
                                final it = filtrados[i];
                                final detalle = [
                                  if (it.codigo.isNotEmpty) 'Cód: ${it.codigo}',
                                  if (it.presentacion.isNotEmpty)
                                    it.presentacion,
                                ].join(' · ');
                                return ListTile(
                                  dense: true,
                                  title: Text(
                                    it.descripcion,
                                    style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold),
                                  ),
                                  subtitle: detalle.isEmpty
                                      ? null
                                      : Text(detalle,
                                          style: const TextStyle(fontSize: 11)),
                                  trailing: Text(
                                    '\$${it.precio.toStringAsFixed(2)}',
                                    style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold),
                                  ),
                                  onTap: () => Navigator.pop(ctx2, it),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx2),
                  child: const Text('Cancelar'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _vistaPreviaRentabilidad() {
    final cfg = widget.config;
    final detNom = _val(_detNominalesCtrl) > 0 ? _val(_detNominalesCtrl) : 100.0;
    var kit = _val(_precioKitCtrl);
    if (_modoMultirreactivo) kit = _costoMultirreactivoTotalPorTest * detNom;
    final d = Determinacion(
      id: 'vista-previa',
      nombre: '',
      area: '',
      precioKit: kit,
      detNominales: detNom,
      consumoCalibracion: _val(_calibCtrl),
      consumoCci: _val(_cciCtrl),
      costoConsumibles: _val(_consumiblesCtrl),
      tasaRepeticionPct: _val(_repeticionCtrl),
      arancelCobrado: _val(_arancelCtrl),
      volumenMensualEstimado: _val(_volumenCtrl).toInt(),
    );
    final costo = d.costoTotalUnit(cfg);
    final contadoPrecio = _modoNbu ? _val(_contadoCtrl) : _val(_arancelCtrl);
    final ubPrev = _val(_ubCtrl);
    final margen = d.margenUnit(cfg);
    final pct = d.margenPct(cfg);
    final color = pct >= 25
        ? SWTheme.successGreen
        : (pct >= 5 ? SWTheme.alertOrange : SWTheme.dangerRed);

    ObraSocialPago? osSel;
    for (final o in widget.obrasSociales) {
      if (o.id == _osSelId) osSel = o;
    }
    final os = osSel;
    String? lineaReal;
    if (os != null && d.arancelCobrado > 0) {
      final infl = cfg.inflacionInsumosMensual;
      final factor = math.pow(1.0 + (infl.isFinite ? infl : 0.0) / 100.0, os.plazoDias / 30.0);
      final ingresoReal = factor > 0 ? d.arancelCobrado / factor : d.arancelCobrado;
      final margenReal = ingresoReal > 0 ? (ingresoReal - costo) / ingresoReal * 100.0 : 0.0;
      lineaReal =
          'Margen real a ${os.plazoDias} días de cobro (inflación ${infl.toStringAsFixed(1)} % mensual): ${margenReal.toStringAsFixed(1)} %';
    }

    String m(double v) => '\$${v.toStringAsFixed(0)}';
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            os != null ? 'Rentabilidad con ${os.obraSocial}' : 'Rentabilidad estimada',
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            'Arancel ${m(d.arancelCobrado)}  ·  costo real ${m(costo)}  ·  margen ${m(margen)} (${pct.toStringAsFixed(1)} %)',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: color),
          ),
          if (lineaReal != null)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(lineaReal, style: const TextStyle(fontSize: 11)),
            ),
          if (contadoPrecio > 0 ||
              (ubPrev > 0 && widget.obrasSociales.isNotEmpty)) ...[
            const Divider(height: 14),
            const Text('Comparativo por método de cobro',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
            const SizedBox(height: 2),
            if (contadoPrecio > 0)
              Builder(builder: (context) {
                final mc = (contadoPrecio - costo) / contadoPrecio * 100.0;
                final cc = mc >= 25
                    ? SWTheme.successGreen
                    : (mc >= 5 ? SWTheme.alertOrange : SWTheme.dangerRed);
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 1),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(
                        child: Text('Contado / particular',
                            style: TextStyle(fontSize: 11)),
                      ),
                      Text(
                        '${m(contadoPrecio)}  ·  ${mc.toStringAsFixed(1)} %',
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: cc),
                      ),
                    ],
                  ),
                );
              }),
            if (ubPrev > 0)
              for (final o in widget.obrasSociales)
                Builder(builder: (context) {
                  final deb = o.debitoPct < 0
                      ? 0.0
                      : (o.debitoPct > 100 ? 100.0 : o.debitoPct);
                  final neto = ubPrev * o.valorUb * (1.0 - deb / 100.0);
                  final mo = neto > 0 ? (neto - costo) / neto * 100.0 : 0.0;
                  final cc = mo >= 25
                      ? SWTheme.successGreen
                      : (mo >= 5 ? SWTheme.alertOrange : SWTheme.dangerRed);
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 1),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(o.obraSocial,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 11)),
                        ),
                        Text(
                          '${m(neto)}  ·  ${mo.toStringAsFixed(1)} %',
                          style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: cc),
                        ),
                      ],
                    ),
                  );
                }),
          ],
        ],
      ),
    );
  }

  double _val(TextEditingController c) =>
      double.tryParse(c.text.replaceAll(',', '.')) ?? 0.0;

  double get _costoMultirreactivoTotalPorTest =>
      _reactivos.fold(0.0, (acc, r) => acc + r.costoPorTest);

  void _recalcularArancelDesdeNbu() {
    if (!_modoNbu) return;
    final ub = _val(_ubCtrl);
    final valorUb = _val(_valorUbCtrl);
    final debito = _val(_debitoPctCtrl).clamp(0.0, 100.0);
    final bruto = ub * valorUb;
    final neto = bruto * (1.0 - (debito / 100.0));
    _arancelCtrl.text = neto.toStringAsFixed(2);
  }

  @override
  Widget build(BuildContext context) {
    final listaAreasBase = [
      'Hemostasia',
      'Química Clínica',
      'Hematología',
      'Inmunoensayos',
      'Inmunología',
      'Microbiología',
      'Endocrinología',
      'Urianálisis',
      'Otros',
      '+ Otra área personalizada',
    ];

    return Padding(
      padding: const EdgeInsets.all(16),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      _area == 'Hemostasia' ? Icons.water_drop : Icons.science,
                      color: _area == 'Hemostasia'
                          ? Colors.red.shade700
                          : SWTheme.primaryBlue,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      widget.itemInicial == null
                          ? 'Nueva Determinación'
                          : 'Editar Determinación',
                      style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: SWTheme.primaryNavy),
                    ),
                  ],
                ),
                IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context)),
              ],
            ),
            if (widget.listas.isNotEmpty) ...[
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: _listaSelId,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Lista de precios a usar para el costeo',
                  isDense: true,
                  prefixIcon: Icon(Icons.flash_on, size: 18),
                ),
                items: [
                  for (final l in widget.listas)
                    DropdownMenuItem<String>(
                      value: l.id,
                      child: Text(
                        '${l.nombreProveedor} · ${l.periodoMes} · ${l.items.length} productos',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (v) {
                  setState(() {
                    _listaSelId = v;
                    _avisoAuto = null;
                    if (_precioAuto) {
                      _precioKitCtrl.clear();
                      _precioAuto = false;
                    }
                  });
                  _actualizarSugerencias();
                },
              ),
            ],
            const SizedBox(height: 12),
            TextField(
              controller: _nombreCtrl,
              onChanged: (_) => _actualizarSugerencias(),
              decoration: const InputDecoration(
                labelText: 'Nombre de la Práctica',
                hintText: 'Ej: Hemograma Completo, Glucemia, TP / Quick...',
              ),
            ),
            _panelSugerencias(),
            const SizedBox(height: 10),
            if (!_modoNuevaArea)
              DropdownButtonFormField<String>(
                value: listaAreasBase.contains(_area)
                    ? _area
                    : listaAreasBase.first,
                decoration:
                    const InputDecoration(labelText: 'Área del Laboratorio'),
                items: listaAreasBase
                    .map((a) => DropdownMenuItem(
                          value: a,
                          child: Text(
                            a,
                            style: TextStyle(
                              color: a == 'Hemostasia'
                                  ? Colors.red.shade700
                                  : (a.startsWith('+')
                                      ? SWTheme.primaryBlue
                                      : Colors.black87),
                              fontWeight: a == 'Hemostasia' || a.startsWith('+')
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                            ),
                          ),
                        ))
                    .toList(),
                onChanged: (val) {
                  if (val == '+ Otra área personalizada') {
                    setState(() => _modoNuevaArea = true);
                  } else if (val != null) {
                    setState(() => _area = val);
                  }
                },
              )
            else
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _nuevaAreaCtrl,
                      autofocus: true,
                      decoration: const InputDecoration(
                        labelText: 'Nombre del Área Personalizada',
                        hintText: 'Ej: Serología, Toxicología...',
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.undo),
                    tooltip: 'Volver a lista de áreas',
                    onPressed: () {
                      setState(() {
                        _modoNuevaArea = false;
                        _area = 'Hemostasia';
                      });
                    },
                  ),
                ],
              ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.blueGrey.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Estructura de Reactivos:',
                        style: TextStyle(
                            fontSize: 13, fontWeight: FontWeight.bold),
                      ),
                      SegmentedButton<bool>(
                        segments: const [
                          ButtonSegment<bool>(
                            value: false,
                            label: Text('Kit Único'),
                            icon: Icon(Icons.inventory_2_outlined, size: 16),
                          ),
                          ButtonSegment<bool>(
                            value: true,
                            label: Text('Multirreactivo (2 o más)'),
                            icon: Icon(Icons.format_list_bulleted, size: 16),
                          ),
                        ],
                        selected: {_modoMultirreactivo},
                        onSelectionChanged: (s) {
                          setState(() => _modoMultirreactivo = s.first);
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (!_modoMultirreactivo) ...[
                    Align(
                      alignment: Alignment.centerLeft,
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.list_alt, size: 18),
                        label: Text(
                          _itemsLista.isEmpty
                              ? 'Sin lista de precios activa'
                              : 'Elegir de la lista de precios (${_itemsLista.length})',
                          style: const TextStyle(fontSize: 12),
                        ),
                        onPressed: _itemsLista.isEmpty
                            ? null
                            : () async {
                                final it = await _elegirDeLista();
                                if (it != null && mounted) {
                                  setState(() {
                                    _precioKitCtrl.text =
                                        _txtPrecio(it.precio);
                                    _proveedorSel = _proveedorLista;
                                    _precioManual = true;
                                  });
                                }
                              },
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _precioKitCtrl,
                            onChanged: (_) {
                              _precioManual = true;
                              _precioAuto = false;
                            },
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration: const InputDecoration(
                              labelText: 'Precio del Kit (\$) *',
                              isDense: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _detNominalesCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Det. Nominales (Kit) *',
                              isDense: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ] else ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Reactivos / Insumos por Test',
                          style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: SWTheme.primaryNavy),
                        ),
                        TextButton.icon(
                          onPressed: () {
                            setState(() {
                              _reactivos.add(
                                _ReactivoItemForm(
                                  nombreVal:
                                      'Reactivo ${_reactivos.length + 1}',
                                  precioVal: 0,
                                  rendimientoVal: 100,
                                ),
                              );
                            });
                          },
                          icon: const Icon(Icons.add, size: 18),
                          label: const Text('Agregar Reactivo',
                              style: TextStyle(fontSize: 12)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ..._reactivos.asMap().entries.map((entry) {
                      final idx = entry.key;
                      final item = entry.value;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 2,
                              child: TextField(
                                controller: item.nombre,
                                decoration: InputDecoration(
                                  labelText: 'Reactivo ${idx + 1}',
                                  isDense: true,
                                  suffixIcon: _itemsLista.isEmpty
                                      ? null
                                      : IconButton(
                                          tooltip: 'Elegir de la lista de precios',
                                          visualDensity: VisualDensity.compact,
                                          icon: const Icon(Icons.list_alt, size: 18),
                                          onPressed: () async {
                                            final it = await _elegirDeLista();
                                            if (it != null && mounted) {
                                              setState(() {
                                                item.nombre.text = it.descripcion;
                                                item.precioEnvase.text =
                                                    _txtPrecio(it.precio);
                                                _proveedorSel = _proveedorLista;
                                                _precioManual = true;
                                              });
                                            }
                                          },
                                        ),
                                ),
                                onChanged: (_) => setState(() {}),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: TextField(
                                controller: item.precioEnvase,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                        decimal: true),
                                decoration: const InputDecoration(
                                  labelText: 'Precio Envase (\$)',
                                  isDense: true,
                                ),
                                onChanged: (_) => setState(() {}),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: TextField(
                                controller: item.rendimientoTests,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'Rendimiento (Tests)',
                                  isDense: true,
                                ),
                                onChanged: (_) => setState(() {}),
                              ),
                            ),
                            const SizedBox(width: 6),
                            SizedBox(
                              width: 85,
                              child: Text(
                                '\$${item.costoPorTest.toStringAsFixed(2)}/t',
                                textAlign: TextAlign.right,
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold, fontSize: 12),
                              ),
                            ),
                            IconButton(
                              onPressed: _reactivos.length <= 1
                                  ? null
                                  : () {
                                      setState(() {
                                        final removed =
                                            _reactivos.removeAt(idx);
                                        removed.dispose();
                                      });
                                    },
                              icon: const Icon(Icons.delete_outline,
                                  color: Colors.redAccent, size: 20),
                            ),
                          ],
                        ),
                      );
                    }),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Costo Reactivos Base: \$${_costoMultirreactivoTotalPorTest.toStringAsFixed(2)} / test',
                          style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: SWTheme.primaryNavy),
                        ),
                        SizedBox(
                          width: 140,
                          child: TextField(
                            controller: _detNominalesCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Tests nominales base',
                              isDense: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _calibCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                        labelText: 'Gasto Calibración (det.)'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _cciCtrl,
                    keyboardType: TextInputType.number,
                    decoration:
                        const InputDecoration(labelText: 'Gasto CCI (det.)'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _consumiblesCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration:
                        const InputDecoration(labelText: 'Descartables (\$)'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _repeticionCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                        labelText: '% Repeticiones / Merma'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.blueGrey.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Modo de Arancel:',
                        style: TextStyle(
                            fontSize: 12, fontWeight: FontWeight.bold),
                      ),
                      SegmentedButton<bool>(
                        segments: const [
                          ButtonSegment<bool>(
                            value: false,
                            label: Text('Particular (\$)'),
                            icon: Icon(Icons.person_outline, size: 16),
                          ),
                          ButtonSegment<bool>(
                            value: true,
                            label: Text('NBU / Obra Social'),
                            icon: Icon(Icons.account_balance_outlined, size: 16),
                          ),
                        ],
                        selected: {_modoNbu},
                        onSelectionChanged: (s) {
                          setState(() {
                            _modoNbu = s.first;
                            if (_modoNbu) {
                              _recalcularArancelDesdeNbu();
                            }
                          });
                        },
                      ),
                    ],
                  ),
                  if (!_modoNbu) ...[
                    const SizedBox(height: 8),
                    TextField(
                      controller: _ubCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText:
                            'UB de la práctica (para comparar con las obras sociales)',
                        isDense: true,
                      ),
                    ),
                  ],
                  if (_modoNbu) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _ubCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration: const InputDecoration(
                              labelText: 'Unidades Bioquímicas (UB)',
                              isDense: true,
                            ),
                            onChanged: (_) => _recalcularArancelDesdeNbu(),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _valorUbCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration: const InputDecoration(
                              labelText: 'Valor UB (\$)',
                              isDense: true,
                            ),
                            onChanged: (_) => _recalcularArancelDesdeNbu(),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _debitoPctCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration: const InputDecoration(
                              labelText: '% Débito',
                              isDense: true,
                            ),
                            onChanged: (_) => _recalcularArancelDesdeNbu(),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (widget.obrasSociales.isEmpty)
                      Text(
                        'No hay obras sociales con valor UB cargado. Agregalas en la pestaña Obras Sociales para tomar su valor automáticamente.',
                        style: TextStyle(
                            fontSize: 11, color: Colors.blueGrey.shade600),
                      )
                    else
                      DropdownButtonFormField<String>(
                        value: _osSelId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText:
                              'Obra social (toma valor UB y % de débito)',
                          isDense: true,
                        ),
                        items: widget.obrasSociales
                            .map((o) => DropdownMenuItem<String>(
                                  value: o.id,
                                  child: Text(
                                    '${o.obraSocial} · UB \$${o.valorUb.toStringAsFixed(0)} · déb. ${o.debitoPct.toStringAsFixed(1)} % · ${o.plazoDias} d',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ))
                            .toList(),
                        onChanged: (v) {
                          ObraSocialPago? hallada;
                          for (final o in widget.obrasSociales) {
                            if (o.id == v) hallada = o;
                          }
                          final os = hallada;
                          if (os == null) return;
                          setState(() {
                            _osSelId = os.id;
                            _valorUbCtrl.text = os.valorUb.toString();
                            _debitoPctCtrl.text = os.debitoPct.toString();
                            _recalcularArancelDesdeNbu();
                          });
                        },
                      ),
                    const SizedBox(height: 8),
                    Autocomplete<EntradaNomencladorBioq>(
                      displayStringForOption: (e) => '${e.codigo} · ${e.practica}',
                      optionsBuilder: (TextEditingValue v) {
                        final q = v.text.trim().toLowerCase();
                        if (q.isEmpty) {
                          return const Iterable<EntradaNomencladorBioq>.empty();
                        }
                        return NomencladorBioquimico.todas
                            .where((e) =>
                                e.codigo.startsWith(q) ||
                                e.practica.toLowerCase().contains(q) ||
                                e.alias.any((a) => a.toLowerCase().startsWith(q)))
                            .take(8);
                      },
                      fieldViewBuilder: (ctx, ctrl, node, onSubmit) {
                        return TextField(
                          controller: ctrl,
                          focusNode: node,
                          decoration: const InputDecoration(
                            labelText:
                                'Buscar práctica en el nomenclador (código, nombre o sigla)',
                            isDense: true,
                            prefixIcon: Icon(Icons.search, size: 18),
                          ),
                        );
                      },
                      onSelected: (e) {
                        setState(() {
                          _ubCtrl.text = e.ub.toString();
                          _nombreCtrl.text = '${e.codigo} · ${e.practica}';
                          _recalcularArancelDesdeNbu();
                        });
                        _actualizarSugerencias();
                      },
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _contadoCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText:
                            'Precio contado / particular (\$) - para comparar',
                        isDense: true,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _arancelCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: _modoNbu
                          ? 'Arancel Neto NBU a cobrar (\$)'
                          : 'Precio contado / particular (\$)',
                      helperText: _modoNbu
                          ? 'Calculado automáticamente desde UB'
                          : null,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _volumenCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                        labelText: 'Volumen mensual (cant.)'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            AnimatedBuilder(
              animation: Listenable.merge([
                _precioKitCtrl,
                _detNominalesCtrl,
                _calibCtrl,
                _cciCtrl,
                _consumiblesCtrl,
                _repeticionCtrl,
                _arancelCtrl,
                _ubCtrl,
                _contadoCtrl,
                ..._reactivos.expand((r) => [r.precioEnvase, r.rendimientoTests]),
              ]),
              builder: (context, _) => _vistaPreviaRentabilidad(),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.check, color: Colors.white),
                style: ElevatedButton.styleFrom(
                  backgroundColor: SWTheme.primaryBlue,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: () {
                  if (_nombreCtrl.text.trim().isEmpty) return;
                  final areaFinal =
                      _modoNuevaArea && _nuevaAreaCtrl.text.trim().isNotEmpty
                          ? _nuevaAreaCtrl.text.trim()
                          : _area.trim();

                  final detNominales = _val(_detNominalesCtrl) > 0
                      ? _val(_detNominalesCtrl)
                      : 100.0;

                  double precioKitCalculado = _val(_precioKitCtrl);
                  if (_modoMultirreactivo) {
                    final costoPorTestMulti = _costoMultirreactivoTotalPorTest;
                    precioKitCalculado = costoPorTestMulti * detNominales;
                  }

                  final nueva = Determinacion(
                    id: widget.itemInicial?.id ??
                        DateTime.now().millisecondsSinceEpoch.toString(),
                    nombre: _nombreCtrl.text.trim(),
                    area: areaFinal,
                    precioKit: precioKitCalculado,
                    detNominales: detNominales,
                    consumoCalibracion: _val(_calibCtrl),
                    consumoCci: _val(_cciCtrl),
                    costoConsumibles: _val(_consumiblesCtrl),
                    tasaRepeticionPct: _val(_repeticionCtrl),
                    arancelCobrado: _val(_arancelCtrl),
                    volumenMensualEstimado: _val(_volumenCtrl).toInt(),
                    proveedor: _proveedorSel,
                    ub: _val(_ubCtrl) > 0 ? _val(_ubCtrl) : 0.0,
                    precioContado:
                        _modoNbu ? _val(_contadoCtrl) : _val(_arancelCtrl),
                  );
                  if (_val(_ubCtrl) > 0) {
                    _guardarUbDeterminacion(nueva.id, _val(_ubCtrl));
                  }
                  widget.onGuardar(nueva);
                },
                label: const Text('Guardar Determinación',
                    style: TextStyle(
                        color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
