class ItemNomenclador {
  final String codigo;
  final String nombre;
  final String area;
  final double ubReferencia;

  const ItemNomenclador({
    required this.codigo,
    required this.nombre,
    required this.area,
    required this.ubReferencia,
  });
}

class ReactivoComponente {
  final String nombre;
  final double precioEnvase;
  final double rendimientoTests;

  const ReactivoComponente({
    required this.nombre,
    required this.precioEnvase,
    required this.rendimientoTests,
  });

  double get costoPorTest {
    if (rendimientoTests <= 0) return 0;
    return precioEnvase / rendimientoTests;
  }
}

class ConvenioObraSocial {
  final String id;
  final String nombre;
  final double valorUB;
  final int diasCobro;
  final double porcentajeDebito;
  final bool esUnificadoColegio;

  const ConvenioObraSocial({
    required this.id,
    required this.nombre,
    required this.valorUB,
    required this.diasCobro,
    required this.porcentajeDebito,
    this.esUnificadoColegio = false,
  });

  double calcularArancelNetoEstimado(double unidadesNBU) {
    final bruto = unidadesNBU * valorUB;
    final debito = bruto * (porcentajeDebito / 100);
    return bruto - debito;
  }
}

class CatalogoNBU {
  static const List<ItemNomenclador> practicasBase = [
    ItemNomenclador(
      codigo: '412',
      nombre: 'Hemograma Completo',
      area: 'Hematología',
      ubReferencia: 6.0,
    ),
    ItemNomenclador(
      codigo: '475',
      nombre: 'Glucemia',
      area: 'Química Clínica',
      ubReferencia: 2.0,
    ),
    ItemNomenclador(
      codigo: '898',
      nombre: 'Uremia',
      area: 'Química Clínica',
      ubReferencia: 2.0,
    ),
    ItemNomenclador(
      codigo: '286',
      nombre: 'Creatinina en suero',
      area: 'Química Clínica',
      ubReferencia: 2.0,
    ),
    ItemNomenclador(
      codigo: '234',
      nombre: 'Colesterol Total',
      area: 'Química Clínica',
      ubReferencia: 2.5,
    ),
    ItemNomenclador(
      codigo: '884',
      nombre: 'Triglicéridos',
      area: 'Química Clínica',
      ubReferencia: 3.0,
    ),
    ItemNomenclador(
      codigo: '711',
      nombre: 'Orina Completa',
      area: 'Uroanálisis',
      ubReferencia: 3.5,
    ),
    ItemNomenclador(
      codigo: '912',
      nombre: 'Tiempo de Protrombina (TP / Quick)',
      area: 'Hemostasia',
      ubReferencia: 3.5,
    ),
    ItemNomenclador(
      codigo: '518',
      nombre: 'Hepatograma Completo',
      area: 'Química Clínica',
      ubReferencia: 8.0,
    ),
    ItemNomenclador(
      codigo: '901',
      nombre: 'TSH Ultrasensible',
      area: 'Endocrinología',
      ubReferencia: 7.5,
    ),
  ];

  static ItemNomenclador? buscarPorCodigo(String codigo) {
    final limpio = codigo.trim();
    if (limpio.isEmpty) return null;
    for (final item in practicasBase) {
      if (item.codigo == limpio) return item;
    }
    return null;
  }

  static List<ItemNomenclador> buscarPorTexto(String consulta) {
    final q = consulta.trim().toLowerCase();
    if (q.isEmpty) return const [];
    return practicasBase.where((item) {
      return item.nombre.toLowerCase().contains(q) ||
          item.codigo.toLowerCase().contains(q) ||
          item.area.toLowerCase().contains(q);
    }).toList();
  }
}
