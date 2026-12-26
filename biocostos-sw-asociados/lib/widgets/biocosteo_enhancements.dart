// BioCostos - Copyright (c) 2026 SW ASOCIADOS. Todos los derechos reservados.
// Software propietario: queda prohibida su copia, modificación, distribución o
// ingeniería inversa sin autorización escrita de SW ASOCIADOS.

import 'package:flutter/material.dart';
import '../models/models.dart';

class LoginDialog extends StatefulWidget {
  final String? correoActual;
  final ValueChanged<String> onLoginSuccess;

  const LoginDialog({
    super.key,
    this.correoActual,
    required this.onLoginSuccess,
  });

  @override
  State<LoginDialog> createState() => _LoginDialogState();
}

class _LoginDialogState extends State<LoginDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _emailController;
  final _passwordController = TextEditingController();
  bool _ocultarClave = true;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController(text: widget.correoActual ?? '');
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _ingresar() {
    if (_formKey.currentState?.validate() ?? false) {
      widget.onLoginSuccess(_emailController.text.trim());
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Acceso - Costeo Bioquímico Pro'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Correo electrónico',
                  hintText: 'usuario@laboratorio.com',
                  prefixIcon: Icon(Icons.email_outlined),
                ),
                validator: (value) {
                  final texto = (value ?? '').trim();
                  if (texto.isEmpty || !texto.contains('@')) {
                    return 'Ingresá un correo válido';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _passwordController,
                obscureText: _ocultarClave,
                decoration: InputDecoration(
                  labelText: 'Contraseña',
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _ocultarClave ? Icons.visibility : Icons.visibility_off,
                    ),
                    onPressed: () {
                      setState(() {
                        _ocultarClave = !_ocultarClave;
                      });
                    },
                  ),
                ),
                validator: (value) {
                  if ((value ?? '').trim().length < 4) {
                    return 'Ingresá una contraseña (mínimo 4 caracteres)';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: _ingresar,
          child: const Text('Ingresar'),
        ),
      ],
    );
  }
}

class PrivacidadDerechosButton extends StatelessWidget {
  const PrivacidadDerechosButton({super.key});

  void _abrirModal(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Privacidad y Derechos del Usuario'),
        content: const SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'S&W Asociados - BioCosteo Pro',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 8),
              Text(
                '• Uso de datos: Los aranceles, costos de reactivos, insumos y configuraciones cargados se utilizan para calcular costos unitarios, márgenes, punto de equilibrio y exportar planillas.',
              ),
              SizedBox(height: 8),
              Text(
                '• Sus derechos: Usted tiene derecho a acceder, actualizar, rectificar o eliminar sus datos y configuraciones dentro de la aplicación en cualquier momento.',
              ),
              SizedBox(height: 8),
              Text(
                '• Contacto y consultas: Para consultas sobre privacidad o ejercicio de derechos, comuníquese con S&W Asociados.',
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: () => _abrirModal(context),
      icon: const Icon(Icons.privacy_tip_outlined),
      label: const Text('Privacidad y Derechos'),
    );
  }
}

class TendenciaCostosCard extends StatelessWidget {
  final List<Determinacion> determinaciones;

  const TendenciaCostosCard({
    super.key,
    required this.determinaciones,
  });

  @override
  Widget build(BuildContext context) {
    if (determinaciones.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Text(
            'Cargá determinaciones para visualizar la tendencia de aranceles vs. costos.',
          ),
        ),
      );
    }

    final aranceles = determinaciones
        .map((d) => d.arancelCobrado)
        .toList(growable: false);
    final reactivos = determinaciones
        .map((d) => d.precioKit / (d.detNominales > 0 ? d.detNominales : 1))
        .toList(growable: false);

    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Tendencia de Determinaciones',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            const Row(
              children: [
                Icon(Icons.show_chart, size: 16, color: Colors.blue),
                SizedBox(width: 4),
                Text('Arancel', style: TextStyle(fontSize: 12)),
                SizedBox(width: 14),
                Icon(Icons.show_chart, size: 16, color: Colors.deepOrange),
                SizedBox(width: 4),
                Text('Costo base kit', style: TextStyle(fontSize: 12)),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 170,
              width: double.infinity,
              child: CustomPaint(
                painter: _LineaTendenciaPainter(
                  seriePrincipal: aranceles,
                  serieSecundaria: reactivos,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LineaTendenciaPainter extends CustomPainter {
  final List<double> seriePrincipal;
  final List<double> serieSecundaria;

  _LineaTendenciaPainter({
    required this.seriePrincipal,
    required this.serieSecundaria,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final todos = [...seriePrincipal, ...serieSecundaria];
    final maxVal = todos.isEmpty
        ? 1.0
        : todos.reduce((a, b) => a > b ? a : b).clamp(1.0, double.infinity);

    final ejePaint = Paint()
      ..color = Colors.grey.shade400
      ..strokeWidth = 1;

    canvas.drawLine(
      Offset(0, size.height - 16),
      Offset(size.width, size.height - 16),
      ejePaint,
    );

    _dibujarSerie(
      canvas,
      size,
      seriePrincipal,
      maxVal,
      Paint()
        ..color = Colors.blue
        ..strokeWidth = 2.5
        ..style = PaintingStyle.stroke,
    );

    _dibujarSerie(
      canvas,
      size,
      serieSecundaria,
      maxVal,
      Paint()
        ..color = Colors.deepOrange
        ..strokeWidth = 2.5
        ..style = PaintingStyle.stroke,
    );
  }

  void _dibujarSerie(
    Canvas canvas,
    Size size,
    List<double> valores,
    double maxVal,
    Paint paint,
  ) {
    if (valores.isEmpty) return;
    final usableHeight = size.height - 24;
    final stepX = valores.length > 1 ? size.width / (valores.length - 1) : 0.0;

    final path = Path();
    for (var i = 0; i < valores.length; i++) {
      final x = valores.length > 1 ? i * stepX : size.width / 2;
      final y = usableHeight - ((valores[i] / maxVal) * usableHeight) + 4;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _LineaTendenciaPainter oldDelegate) {
    return oldDelegate.seriePrincipal != seriePrincipal ||
        oldDelegate.serieSecundaria != serieSecundaria;
  }
}
