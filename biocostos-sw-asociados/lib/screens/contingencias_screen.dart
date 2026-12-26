// BioCostos - Copyright (c) 2026 SW ASOCIADOS. Todos los derechos reservados.
// Software propietario: queda prohibida su copia, modificación, distribución o
// ingeniería inversa sin autorización escrita de SW ASOCIADOS.

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';

class ContingenciasScreen extends StatefulWidget {
  final LabConfig config;
  final List<IncidenteContingencia> incidentes;
  final Function(IncidenteContingencia) onNuevoIncidente;
  final Function(String) onEliminarIncidente;
  final VoidCallback onConfigActualizada;

  const ContingenciasScreen({
    super.key,
    required this.config,
    required this.incidentes,
    required this.onNuevoIncidente,
    required this.onEliminarIncidente,
    required this.onConfigActualizada,
  });

  @override
  State<ContingenciasScreen> createState() => _ContingenciasScreenState();
}

class _ContingenciasScreenState extends State<ContingenciasScreen> {
  final _costosFijosCtrl = TextEditingController();
  final _cceCtrl = TextEditingController();
  final _volumenCtrl = TextEditingController();
  final _contingenciaCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _costosFijosCtrl.text = widget.config.costosFijosMes.toString();
    _cceCtrl.text = widget.config.costoCceMes.toString();
    _volumenCtrl.text = widget.config.volumenTotalMes.toString();
    _contingenciaCtrl.text = widget.config.pctContingencia.toString();
  }

  double _val(TextEditingController c) => double.tryParse(c.text.replaceAll(',', '.')) ?? 0.0;

  @override
  Widget build(BuildContext context) {
    final formatCurrency = NumberFormat.currency(locale: 'es_AR', symbol: '\$', decimalDigits: 0);
    final totalGastado = widget.incidentes.fold(0.0, (acc, item) => acc + item.monto);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Contingencias y Estructura'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Configuración general del Laboratorio
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Estructura Fija y Control Externo (CCE)',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: SWTheme.primaryNavy),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _costosFijosCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Costos fijos mensuales (\$ Alquiler, Sueldos, Servicios)'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _cceCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Suscripción CCE mensual (\$ PEEC / RIQAS / otros)'),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _volumenCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Volumen Total (det./mes)'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _contingenciaCtrl,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(labelText: '% Reserva Contingencia'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: SWTheme.primaryBlue,
                      minimumSize: const Size(double.infinity, 44),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    onPressed: () {
                      widget.config.costosFijosMes = _val(_costosFijosCtrl);
                      widget.config.costoCceMes = _val(_cceCtrl);
                      widget.config.volumenTotalMes = _val(_volumenCtrl);
                      widget.config.pctContingencia = _val(_contingenciaCtrl);
                      widget.onConfigActualizada();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Estructura del laboratorio actualizada correctamente')),
                      );
                    },
                    child: const Text('Guardar Estructura', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Registro de incidentes / roturas / mermas extraordinarias
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Libro de Imprevistos & Incidentes',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: SWTheme.primaryNavy),
              ),
              IconButton(
                icon: const Icon(Icons.add_circle, color: SWTheme.primaryBlue),
                onPressed: () => _dialogoNuevoIncidente(context),
              )
            ],
          ),
          Text(
            'Total erogado en imprevistos este mes: ${formatCurrency.format(totalGastado)}',
            style: const TextStyle(fontWeight: FontWeight.w600, color: SWTheme.dangerRed, fontSize: 13),
          ),
          const SizedBox(height: 10),

          if (widget.incidentes.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Center(
                  child: Text(
                    'No se registraron siniestros ni contingencias este período.',
                    style: TextStyle(color: Colors.blueGrey.shade600),
                  ),
                ),
              ),
            )
          else
            ...widget.incidentes.map((inc) => Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: Color(0xFFFEE2E2),
                      child: Icon(Icons.warning_amber_rounded, color: SWTheme.dangerRed),
                    ),
                    title: Text(inc.descripcion, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    subtitle: Text('${inc.tipo} - ${DateFormat('dd/MM/yyyy').format(inc.fecha)}', style: const TextStyle(fontSize: 12)),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(formatCurrency.format(inc.monto), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                        IconButton(
                          icon: const Icon(Icons.delete_outline, size: 18, color: Colors.blueGrey),
                          onPressed: () => widget.onEliminarIncidente(inc.id),
                        )
                      ],
                    ),
                  ),
                )),
        ],
      ),
    );
  }

  void _dialogoNuevoIncidente(BuildContext context) {
    final descCtrl = TextEditingController();
    final montoCtrl = TextEditingController();
    String tipo = 'Rotura de instrumental';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Registrar Imprevisto', style: TextStyle(color: SWTheme.primaryNavy, fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: descCtrl, decoration: const InputDecoration(labelText: 'Descripción del suceso')),
            const SizedBox(height: 10),
            TextField(controller: montoCtrl, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Costo erogado (\$)')),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              value: tipo,
              decoration: const InputDecoration(labelText: 'Tipo de contingencia'),
              items: ['Rotura de instrumental', 'Pérdida de reactivo / corte frío', 'Débito imprevisto obra social', 'Otro']
                  .map((t) => DropdownMenuItem(value: t, child: Text(t, style: const TextStyle(fontSize: 13))))
                  .toList(),
              onChanged: (v) {
                if (v != null) tipo = v;
              },
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: SWTheme.primaryBlue),
            onPressed: () {
              if (descCtrl.text.isEmpty) return;
              final inc = IncidenteContingencia(
                id: DateTime.now().millisecondsSinceEpoch.toString(),
                descripcion: descCtrl.text.trim(),
                monto: double.tryParse(montoCtrl.text) ?? 0.0,
                fecha: DateTime.now(),
                tipo: tipo,
              );
              widget.onNuevoIncidente(inc);
              Navigator.pop(ctx);
            },
            child: const Text('Registrar', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}
