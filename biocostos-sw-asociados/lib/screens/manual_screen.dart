// BioCostos - Copyright (c) 2026 SW ASOCIADOS. Todos los derechos reservados.
// Software propietario: queda prohibida su copia, modificación, distribución o
// ingeniería inversa sin autorización escrita de SW ASOCIADOS.

import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class ManualScreen extends StatelessWidget {
  const ManualScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Guía Rápida & Manual'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Banner introductorio
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [SWTheme.primaryNavy, SWTheme.primaryBlue],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.menu_book, color: Color(0xFF93C5FD)),
                    SizedBox(width: 8),
                    Text(
                      'MANUAL OPERATIVO DE MESADA',
                      style: TextStyle(
                        color: Color(0xFF93C5FD),
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                        letterSpacing: 1.1,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 8),
                Text(
                  'Cómo costear tu laboratorio en 4 pasos simples',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Herramienta diseñada por S&W Asociados para profesionalizar la gestión comercial y técnica.',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          _pasoCard(
            context,
            numero: '1',
            titulo: 'Configurar la Estructura General',
            icono: Icons.apartment,
            color: SWTheme.primaryBlue,
            resumen: 'Ve a la pestaña "Contingencias" y define la base mensual de tu laboratorio.',
            detalles: [
              'Costos Fijos Mensuales: Alquiler del local, sueldos de personal de apoyo, servicios (luz, agua, internet, gas) y software LIS.',
              'Suscripción CCE: Importe mensual prorrateado de programas de Control Externo de Calidad (PEEC, RIQAS, etc.).',
              'Volumen Total Mensual: Cantidad estimada de determinaciones que procesa todo el laboratorio por mes (se usa para prorratear los costos fijos equitativamente).',
              'Fondo de Contingencia: Se recomienda entre un 5% y 10% para imprevistos de equipamiento o roturas.',
            ],
          ),
          const SizedBox(height: 12),

          _pasoCard(
            context,
            numero: '2',
            titulo: 'Cargar o Ajustar una Determinación',
            icono: Icons.biotech,
            color: SWTheme.accentCyan,
            resumen: 'En la pestaña "Catálogo", pulsa "+" para añadir una práctica analítica.',
            detalles: [
              'Precio y Rendimiento del Kit: Carga el valor del kit y las pruebas que indica el inserto del fabricante.',
              'Gasto por Calibración y CCI: Indica cuántas determinaciones se gastan en calibradores y sueros control normal/patológico. La app calculará automáticamente las "Determinaciones Útiles Reales".',
              'Descartables directos: Suma el valor de tips, tubos primarios, agujas y cubetas por corrida.',
              '% Repeticiones/Merma: Margen técnico de error o confirmación de resultados (habitual: 1.5% a 3%).',
              'Arancel a Cobrar: Lo que abona la obra social, prepaga o paciente particular.',
            ],
          ),
          const SizedBox(height: 12),

          _pasoCard(
            context,
            numero: '3',
            titulo: 'Interpretar el Semáforo de Margen',
            icono: Icons.traffic,
            color: SWTheme.alertOrange,
            resumen: 'La app clasifica al instante la rentabilidad de cada prueba cargada.',
            detalles: [
              'Verde (>25% de margen): Práctica económicamente sólida que aporta a la rentabilidad del laboratorio.',
              'Ámbar (5% a 25% de margen): Práctica ajustada. Cubre costos pero deja poco margen ante incrementos de reactivos.',
              'Rojo (<5% o negativo): Práctica en pérdida. El arancel cobrado no cubre los reactivos, consumibles, calidad ni estructura. Requiere renegociar convenio o auditar la técnica.',
              'Punto de Equilibrio: Muestra la cantidad mensual mínima de esa determinación para que no genere pérdida.',
            ],
          ),
          const SizedBox(height: 12),

          _pasoCard(
            context,
            numero: '4',
            titulo: 'Simular Previsiones y Registrar Imprevistos',
            icono: Icons.trending_up,
            color: SWTheme.successGreen,
            resumen: 'Anticípate a los desfasajes financieros y registra siniestros de mesada.',
            detalles: [
              'Plazo de Cobro (Previsiones): Ajusta el control deslizante a 30, 60 o 90 días para ver el impacto en la liquidez efectiva frente al pago inmediato de reactivos.',
              'Débitos por Auditoría: Simula retenciones habituales (2% al 5%) de obras sociales.',
              'Inflación mensual en insumos: Evalúa cómo erosionan los aumentos de precios el margen operativo.',
              'Libro de Incidentes (Contingencias): Si se rompe una lámpara halógena o se pierde un reactivo por corte de luz, regístralo para monitorear si el fondo de contingencia cubre el siniestro.',
            ],
          ),
          const SizedBox(height: 20),

          // Tarjeta de soporte / tips
          Card(
            color: const Color(0xFFEFF6FF),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const Icon(Icons.tips_and_updates, color: SWTheme.primaryBlue, size: 30),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Consejo Bioquímico S&W',
                          style: TextStyle(fontWeight: FontWeight.bold, color: SWTheme.primaryNavy, fontSize: 14),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Revisa los costos de tus kits cada vez que recibas una nueva lista del distribuidor. Ajustar el precio del kit actualiza de inmediato todas las proyecciones y semáforos.',
                          style: TextStyle(color: Colors.blueGrey.shade800, fontSize: 12.5),
                        ),
                      ],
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

  Widget _pasoCard(
    BuildContext context, {
    required String numero,
    required String titulo,
    required IconData icono,
    required Color color,
    required String resumen,
    required List<String> detalles,
  }) {
    return Card(
      child: ExpansionTile(
        leading: CircleAvatar(
          backgroundColor: color,
          foregroundColor: Colors.white,
          radius: 18,
          child: Text(numero, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        ),
        title: Text(titulo, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: SWTheme.primaryNavy)),
        subtitle: Text(resumen, style: TextStyle(fontSize: 12, color: Colors.blueGrey.shade600)),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Divider(),
                ...detalles.map((d) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.check_circle_outline, size: 16, color: color),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              d,
                              style: TextStyle(fontSize: 13, color: Colors.blueGrey.shade800, height: 1.3),
                            ),
                          ),
                        ],
                      ),
                    )),
                const SizedBox(height: 6),
              ],
            ),
          )
        ],
      ),
    );
  }
}
