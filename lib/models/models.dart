class LabConfig {
  double costosFijosMes;
  double costoCceMes;
  double volumenTotalMes;
  double pctContingencia;
  double diasCobroPromedio;
  double pctDebitosEstimados;
  double inflacionInsumosMensual;

  LabConfig({
    required this.costosFijosMes,
    required this.costoCceMes,
    required this.volumenTotalMes,
    required this.pctContingencia,
    required this.diasCobroPromedio,
    required this.pctDebitosEstimados,
    required this.inflacionInsumosMensual,
  });

  double get costoFijoUnit {
    if (!costosFijosMes.isFinite ||
        !volumenTotalMes.isFinite ||
        volumenTotalMes <= 0) {
      return 0.0;
    }
    final res = costosFijosMes / volumenTotalMes;
    return res.isFinite ? res : 0.0;
  }

  double get costoCceUnit {
    if (!costoCceMes.isFinite ||
        !volumenTotalMes.isFinite ||
        volumenTotalMes <= 0) {
      return 0.0;
    }
    final res = costoCceMes / volumenTotalMes;
    return res.isFinite ? res : 0.0;
  }
}

class Determinacion {
  final String id;
  final String nombre;
  final String area;
  final double precioKit;
  final double detNominales;
  final double consumoCalibracion;
  final double consumoCci;
  final double costoConsumibles;
  final double tasaRepeticionPct;
  final double arancelCobrado;
  final int volumenMensualEstimado;

  Determinacion({
    required this.id,
    required this.nombre,
    required this.area,
    required this.precioKit,
    required this.detNominales,
    required this.consumoCalibracion,
    required this.consumoCci,
    required this.costoConsumibles,
    required this.tasaRepeticionPct,
    required this.arancelCobrado,
    required this.volumenMensualEstimado,
  });

  double _finito(double v, [double fallback = 0.0]) => v.isFinite ? v : fallback;

  double get detUtiles {
    final nom = _finito(detNominales);
    final cal = _finito(consumoCalibracion);
    final cci = _finito(consumoCci);
    final utiles = nom - cal - cci;
    return utiles > 1 ? utiles : 1.0;
  }

  double get costoReactivoBaseUnit {
    final kit = _finito(precioKit);
    final utiles = detUtiles;
    if (utiles <= 0) return 0.0;
    return _finito(kit / utiles);
  }

  double get costoReactivoUnit {
    final rep = _finito(tasaRepeticionPct);
    return _finito(costoReactivoBaseUnit * (1.0 + (rep / 100.0)));
  }

  double costoCalidadUnit(LabConfig config) => _finito(config.costoCceUnit);

  double costoFijoUnit(LabConfig config) => _finito(config.costoFijoUnit);

  double subtotalDirectoUnit(LabConfig config) => _finito(
        costoReactivoUnit +
            _finito(costoConsumibles) +
            costoCalidadUnit(config) +
            costoFijoUnit(config),
      );

  double contingenciaUnit(LabConfig config) {
    final pctCont = _finito(config.pctContingencia);
    return _finito(subtotalDirectoUnit(config) * (pctCont / 100.0));
  }

  double costoTotalUnit(LabConfig config) =>
      _finito(subtotalDirectoUnit(config) + contingenciaUnit(config));

  double margenUnit(LabConfig config) =>
      _finito(_finito(arancelCobrado) - costoTotalUnit(config));

  double margenPct(LabConfig config) {
    final arancel = _finito(arancelCobrado);
    if (arancel <= 0) return 0.0;
    return _finito((margenUnit(config) / arancel) * 100.0);
  }

  double puntoEquilibrio(LabConfig config) {
    final arancel = _finito(arancelCobrado);
    final contribucionMarginal = arancel -
        (costoReactivoUnit +
            _finito(costoConsumibles) +
            contingenciaUnit(config));
    final fijosTotalesMes =
        _finito(config.costosFijosMes) + _finito(config.costoCceMes);
    if (!contribucionMarginal.isFinite || contribucionMarginal <= 0) {
      return 0.0;
    }
    final pe = fijosTotalesMes / contribucionMarginal;
    return pe.isFinite && pe >= 0 ? pe : 0.0;
  }

  double _porcentajeSobreTotal(double valor, LabConfig config) {
    final total = costoTotalUnit(config);
    if (total <= 0) return 0.0;
    return _finito((_finito(valor) / total) * 100.0);
  }

  double pctReactivo(LabConfig config) =>
      _porcentajeSobreTotal(costoReactivoUnit, config);

  double pctConsumibles(LabConfig config) =>
      _porcentajeSobreTotal(costoConsumibles, config);

  double pctCalidadCCE(LabConfig config) =>
      _porcentajeSobreTotal(costoCalidadUnit(config), config);

  double pctFijos(LabConfig config) =>
      _porcentajeSobreTotal(costoFijoUnit(config), config);

  double pctContingencia(LabConfig config) =>
      _porcentajeSobreTotal(contingenciaUnit(config), config);
}

class IncidenteContingencia {
  final String id;
  final String descripcion;
  final double monto;
  final DateTime fecha;
  final String tipo;

  IncidenteContingencia({
    required this.id,
    required this.descripcion,
    required this.monto,
    required this.fecha,
    required this.tipo,
  });
}

class ItemListaPrecio {
  final String id;
  final String codigo;
  final String descripcion;
  final String area;
  final String categoria;
  final String presentacion;
  final double precio;
  final double detNominales;
  final DateTime fechaActualizacion;

  ItemListaPrecio({
    required this.id,
    required this.codigo,
    required this.descripcion,
    required this.area,
    required this.categoria,
    this.presentacion = '',
    required this.precio,
    this.detNominales = 0.0,
    required this.fechaActualizacion,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'codigo': codigo,
        'descripcion': descripcion,
        'area': area,
        'categoria': categoria,
        'presentacion': presentacion,
        'precio': precio,
        'detNominales': detNominales,
        'fechaActualizacion': fechaActualizacion.toIso8601String(),
      };

  factory ItemListaPrecio.fromJson(Map<String, dynamic> json) => ItemListaPrecio(
        id: (json['id'] ?? '').toString(),
        codigo: (json['codigo'] ?? '').toString(),
        descripcion: (json['descripcion'] ?? '').toString(),
        area: (json['area'] ?? 'Otros').toString(),
        categoria: (json['categoria'] ?? 'Reactivo').toString(),
        presentacion: (json['presentacion'] ?? '').toString(),
        precio: _parseDoubleSeguro(json['precio']),
        detNominales: _parseDoubleSeguro(json['detNominales']),
        fechaActualizacion: json['fechaActualizacion'] != null
            ? DateTime.tryParse(json['fechaActualizacion'].toString()) ??
                DateTime.now()
            : DateTime.now(),
      );

  static double _parseDoubleSeguro(dynamic raw) {
    if (raw is num) {
      return raw.toDouble().isFinite ? raw.toDouble() : 0.0;
    }
    if (raw is String) {
      final limpio =
          raw.replaceAll('\$', '').replaceAll(' ', '').replaceAll(',', '.');
      final val = double.tryParse(limpio) ?? 0.0;
      return val.isFinite ? val : 0.0;
    }
    return 0.0;
  }
}
