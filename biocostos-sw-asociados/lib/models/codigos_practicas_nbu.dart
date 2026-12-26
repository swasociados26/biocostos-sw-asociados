// BioCostos - Copyright (c) 2026 SW ASOCIADOS. Todos los derechos reservados.
// Software propietario: queda prohibida su copia, modificación, distribución o
// ingeniería inversa sin autorización escrita de SW ASOCIADOS.

class ItemCodigoPractica {
  final String codigo;
  final String nombre;
  final String seccion;

  const ItemCodigoPractica({
    required this.codigo,
    required this.nombre,
    required this.seccion,
  });
}

class CodigosPracticasNBU {
  static const List<ItemCodigoPractica> todas = [
    ItemCodigoPractica(codigo: '660001', nombre: 'ACTO BIOQUÍMICO', seccion: 'GENERAL'),
    ItemCodigoPractica(codigo: '660002', nombre: 'ACETONURIA.', seccion: 'ORINA'),
    ItemCodigoPractica(codigo: '660004', nombre: 'ACIDIMETRIA GASTRICA , CURVA DE', seccion: 'QUÍMICA CLÍNICA'),
    ItemCodigoPractica(codigo: '660005', nombre: 'ÁCIDO BASE, Estado Ácido Base (EAB).', seccion: 'GASES'),
    ItemCodigoPractica(codigo: '660006', nombre: 'ACTH - HORMONA ADRENOCORTICOTROFINA.', seccion: 'ENDOCRINOLOGÍA'),
    ItemCodigoPractica(codigo: '660007', nombre: 'ADDIS, RECUENTO DE', seccion: 'ORINA'),
    ItemCodigoPractica(codigo: '660009', nombre: 'ADRENALINA, plasmática (CATECOLAMINA plasmática)', seccion: 'ENDOCRINOLOGÍA'),
    ItemCodigoPractica(codigo: '660010', nombre: 'ADRENALINA, urinaria  (CATECOLAMINA urinaria)', seccion: 'ENDOCRINOLOGÍA'),
    ItemCodigoPractica(codigo: '660014', nombre: 'AGLUTININAS del SISTEMAS ABO.', seccion: 'INMUNOHEMATOLOGÍA'),
    ItemCodigoPractica(codigo: '660015', nombre: 'ALBUMINA - sérica', seccion: 'PROTEÍNAS'),
    // ... 1.573 códigos de práctica cargados desde el archivo ...
    ItemCodigoPractica(codigo: '669996', nombre: 'ZONULINA (materia fecal)', seccion: 'OTROS'),
  ];

  static ItemCodigoPractica? buscarPorCodigo(String codigo) {
    final q = codigo.trim();
    if (q.isEmpty) return null;
    for (final item in todas) {
      if (item.codigo == q) return item;
    }
    return null;
  }

  static List<ItemCodigoPractica> buscarPorTexto(String texto) {
    final q = texto.trim().toLowerCase();
    if (q.isEmpty) return const [];
    return todas.where((item) {
      return item.nombre.toLowerCase().contains(q) ||
          item.codigo.toLowerCase().contains(q) ||
          item.seccion.toLowerCase().contains(q);
    }).toList();
  }
}
