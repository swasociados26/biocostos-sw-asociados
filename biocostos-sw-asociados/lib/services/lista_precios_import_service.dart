// BioCostos - Copyright (c) 2026 SW ASOCIADOS. Todos los derechos reservados.
// Software propietario: queda prohibida su copia, modificación, distribución o
// ingeniería inversa sin autorización escrita de SW ASOCIADOS.

import 'dart:io';
import 'package:excel/excel.dart';
import 'package:file_picker/file_picker.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import '../models/models.dart';

class ListaPreciosImportService {
  static Future<List<ItemListaPrecio>> importarDesdeArchivo() async {
    final res = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['xlsx', 'pdf'],
    );
    if (res == null || res.files.single.path == null) return [];

    final file = File(res.files.single.path!);
    final ext = (res.files.single.extension ?? '').toLowerCase();
    final bytes = await file.readAsBytes();

    if (ext == 'xlsx') return _leerExcel(bytes);
    if (ext == 'pdf') return _leerPdf(bytes);
    return [];
  }

  static List<ItemListaPrecio> _leerExcel(List<int> bytes) {
    final excel = Excel.decodeBytes(bytes);
    final items = <ItemListaPrecio>[];
    final ahora = DateTime.now();

    for (final entry in excel.tables.entries) {
      final hoja = entry.key;
      final rows = entry.value.rows;
      for (int i = 0; i < rows.length; i++) {
        final celdas =
            rows[i].map((c) => (c?.value?.toString() ?? '').trim()).toList();
        if (celdas.every((c) => c.isEmpty)) continue;

        final precio = _extraerPrecio(celdas);
        if (precio <= 0) continue;

        final codigo = celdas.first;
        final descPartes = celdas.length > 1
            ? celdas
                .sublist(1)
                .where((c) => c.isNotEmpty && _parseMonto(c) != precio)
                .toList()
            : <String>[];
        final desc = descPartes.isNotEmpty ? descPartes.join(' - ') : codigo;
        final ctx = '$hoja $codigo $desc';

        items.add(ItemListaPrecio(
          id: '${ahora.microsecondsSinceEpoch}_x_$i',
          codigo: codigo,
          descripcion: desc,
          area: _detectarArea(ctx),
          categoria: _detectarCategoria(ctx),
          presentacion: _extraerPresentacion(desc),
          precio: precio,
          detNominales: _extraerDeterminaciones(desc),
          fechaActualizacion: ahora,
        ));
      }
    }
    return items;
  }

  static List<ItemListaPrecio> _leerPdf(List<int> bytes) {
    final doc = PdfDocument(inputBytes: bytes);
    final texto = PdfTextExtractor(doc).extractText();
    doc.dispose();

    final lineas = texto.split('\n');
    final items = <ItemListaPrecio>[];
    final ahora = DateTime.now();
    String areaActual = 'Otros';
    final rxPrecio = RegExp(
      r'(\d{1,3}(?:[.,]\d{3})*(?:[.,]\d{1,2})|\d+(?:[.,]\d{1,2})?)\s*$',
    );

    for (int i = 0; i < lineas.length; i++) {
      final linea = lineas[i].trim();
      if (linea.length < 3) continue;

      final m = rxPrecio.firstMatch(linea);
      if (m == null) {
        final area = _detectarArea(linea);
        if (area != 'Otros') areaActual = area;
        continue;
      }

      final precio = _parseMonto(m.group(1) ?? '');
      if (precio <= 0) continue;

      final resto = linea.substring(0, m.start).trim();
      if (resto.isEmpty) continue;

      final partes = resto.split(RegExp(r'\s+'));
      final tieneCod = partes.length > 1 &&
          RegExp(r'^[A-Za-z0-9\-_.]{2,}$').hasMatch(partes.first);
      final codigo = tieneCod ? partes.first : '';
      final desc = tieneCod ? partes.sublist(1).join(' ') : resto;
      final ctx = '$areaActual $codigo $desc';

      items.add(ItemListaPrecio(
        id: '${ahora.microsecondsSinceEpoch}_p_$i',
        codigo: codigo,
        descripcion: desc,
        area: _detectarArea(ctx),
        categoria: _detectarCategoria(ctx),
        presentacion: _extraerPresentacion(desc),
        precio: precio,
        detNominales: _extraerDeterminaciones(desc),
        fechaActualizacion: ahora,
      ));
    }
    return items;
  }

  static double _extraerPrecio(List<String> celdas) {
    for (int i = celdas.length - 1; i >= 0; i--) {
      final v = _parseMonto(celdas[i]);
      if (v > 0) return v;
    }
    return 0.0;
  }

  static double _parseMonto(String raw) {
    var s = raw.replaceAll('\$', '').replaceAll(' ', '').trim();
    if (s.isEmpty) return 0.0;
    // Miles con punto, formato argentino (ej. 1.500 o 1.250.000,50).
    if (RegExp(r'^\d{1,3}(\.\d{3})+(,\d+)?$').hasMatch(s)) {
      s = s.replaceAll('.', '').replaceAll(',', '.');
    }
    if (s.contains(',') && s.contains('.')) {
      s = s.replaceAll('.', '').replaceAll(',', '.');
    } else if (s.contains(',')) {
      final p = s.split(',');
      s = p.last.length <= 2
          ? '${p.sublist(0, p.length - 1).join('')}.${p.last}'
          : s.replaceAll(',', '');
    }
    final d = double.tryParse(s) ?? 0.0;
    return d.isFinite ? d : 0.0;
  }

  static String _extraerPresentacion(String t) {
    final m = RegExp(
      r'(\d+\s*[xX*]\s*\d+\s*(?:ml|mL|ul|uL|g|mg|det|test|tiras|viales)?|\d+\s*(?:ml|mL|det|test|tiras|tips|cubetas))',
    ).firstMatch(t);
    return m?.group(1)?.trim() ?? '';
  }

  static double _extraerDeterminaciones(String t) {
    final m = RegExp(
      r'(\d+(?:[.,]\d+)?)\s*(?:det|determinaciones|test|tests|pruebas)',
      caseSensitive: false,
    ).firstMatch(t);
    return m == null ? 0.0 : _parseMonto(m.group(1) ?? '');
  }

  static String _detectarArea(String texto) {
    final t = texto.toLowerCase();
    if (t.contains('hemost') || t.contains('tp ') || t.contains('kptt') ||
        t.contains('fibrin') || t.contains('coagul')) {
      return 'Hemostasia';
    }
    if (t.contains('hemat') || t.contains('hemo') || t.contains('lisante') ||
        t.contains('diluyente') || t.contains('recuento')) {
      return 'Hematología';
    }
    if (t.contains('inmuno') || t.contains('elisa') || t.contains('quimiol') ||
        t.contains('tsh') || t.contains('t4') || t.contains('hormon')) {
      return 'Inmunoensayos';
    }
    if (t.contains('quimica') || t.contains('química') || t.contains('gluc') ||
        t.contains('urea') || t.contains('crea') || t.contains('colest') ||
        t.contains('trig') || t.contains('got') || t.contains('gpt') ||
        t.contains('fosfatasa') || t.contains('bilirrub')) {
      return 'Química Clínica';
    }
    return 'Otros';
  }

  static String _detectarCategoria(String texto) {
    final t = texto.toLowerCase();
    if (t.contains('calibr')) return 'Calibrador';
    if (t.contains('control') || t.contains('cci') || t.contains('cce')) {
      return 'Control';
    }
    if (t.contains('tip') || t.contains('cubeta') || t.contains('tubo') ||
        t.contains('descart') || t.contains('acces') || t.contains('solucion') ||
        t.contains('solución') || t.contains('limpiador')) {
      return 'Descartable/Accesorio';
    }
    return 'Reactivo';
  }
}
