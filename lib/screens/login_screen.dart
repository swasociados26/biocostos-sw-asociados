import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

import '../services/registro_service.dart';
import '../theme/app_theme.dart';
import 'aviso_privacidad.dart';

class UsuarioSesion {
  final String nombreApellido;
  final String email;
  final String telefono;

  const UsuarioSesion({
    required this.nombreApellido,
    required this.email,
    required this.telefono,
  });
}

class LoginScreen extends StatefulWidget {
  final void Function(UsuarioSesion usuario) onLoginSuccess;
  final String versionLabel;

  const LoginScreen({
    super.key,
    required this.onLoginSuccess,
    this.versionLabel = 'v1.0.0 (versión de prueba)',
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  static const String _archivoRegistro = 'biocostos_registro.json';
  static const String _archivoPerfilViejo = 'biocostos_perfil.json';

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _nombreCtrl = TextEditingController();
  final TextEditingController _emailCtrl = TextEditingController();
  final TextEditingController _telefonoCtrl = TextEditingController();

  bool _cargando = true;
  bool _enviando = false;
  bool _acepta = false;
  Map<String, dynamic>? _registro;
  String? _mensaje;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  @override
  void dispose() {
    _nombreCtrl.dispose();
    _emailCtrl.dispose();
    _telefonoCtrl.dispose();
    super.dispose();
  }

  Future<File> _archivo(String nombre) async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}${Platform.pathSeparator}$nombre');
  }

  Future<void> _cargar() async {
    try {
      // Perfil de versiones anteriores (guardaba una contraseña en texto plano):
      // se rescata el nombre y el mail para precargar el formulario y se elimina.
      final viejo = await _archivo(_archivoPerfilViejo);
      if (await viejo.exists()) {
        try {
          final d = jsonDecode(await viejo.readAsString());
          if (d is Map) {
            _nombreCtrl.text = (d['nombreApellido'] ?? '').toString();
            _emailCtrl.text = (d['email'] ?? '').toString();
          }
        } catch (_) {}
        await viejo.delete();
      }

      final f = await _archivo(_archivoRegistro);
      if (await f.exists()) {
        final d = jsonDecode(await f.readAsString());
        if (d is Map) {
          final m = Map<String, dynamic>.from(d);
          final completo = (m['nombre'] ?? '').toString().trim().isNotEmpty &&
              (m['email'] ?? '').toString().trim().isNotEmpty &&
              (m['telefono'] ?? '').toString().trim().isNotEmpty &&
              m['consentimiento'] == true;
          if (completo) _registro = m;
        }
      }
    } catch (_) {}
    if (!mounted) return;
    setState(() => _cargando = false);
  }

  Future<void> _guardarRegistro(Map<String, dynamic> m) async {
    try {
      final f = await _archivo(_archivoRegistro);
      await f.writeAsString(jsonEncode(m), flush: true);
    } catch (_) {}
  }

  String? _valNombre(String? v) {
    final s = (v ?? '').trim();
    if (s.length < 3) return 'Ingresá tu nombre y apellido.';
    return null;
  }

  String? _valEmail(String? v) {
    final s = (v ?? '').trim();
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$').hasMatch(s)) {
      return 'Ingresá un correo válido.';
    }
    return null;
  }

  String? _valTelefono(String? v) {
    final s = (v ?? '').trim();
    if (s.isEmpty || !RegExp(r'^[0-9+\-\s()]+$').hasMatch(s)) {
      return 'Usá solo números, espacios, + y -.';
    }
    final digitos = s.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitos.length < 8 || digitos.length > 15) {
      return 'Ingresá un teléfono válido, con código de área.';
    }
    return null;
  }

  Future<void> _registrar() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (!_acepta) {
      setState(() =>
          _mensaje = 'Para registrarte tenés que aceptar el aviso de privacidad.');
      return;
    }
    setState(() {
      _enviando = true;
      _mensaje = null;
    });

    final nombre = _nombreCtrl.text.trim();
    final email = _emailCtrl.text.trim();
    final telefono = _telefonoCtrl.text.trim();

    final Map<String, dynamic> registro = {
      'nombre': nombre,
      'email': email,
      'telefono': telefono,
      'consentimiento': true,
      'fechaConsentimiento': DateTime.now().toIso8601String(),
      'versionAviso': RegistroService.versionAviso,
      'enviado': false,
    };
    await _guardarRegistro(registro);

    final enviado = await RegistroService.enviar(
      nombre: nombre,
      email: email,
      telefono: telefono,
      versionApp: widget.versionLabel,
    );
    if (enviado) {
      registro['enviado'] = true;
      await _guardarRegistro(registro);
    }

    if (!mounted) return;
    setState(() {
      _enviando = false;
      _registro = registro;
    });
    _ingresar();
  }

  Future<void> _reintentarEnvio(Map<String, dynamic> r) async {
    final ok = await RegistroService.enviar(
      nombre: (r['nombre'] ?? '').toString(),
      email: (r['email'] ?? '').toString(),
      telefono: (r['telefono'] ?? '').toString(),
      versionApp: widget.versionLabel,
    );
    if (ok) {
      r['enviado'] = true;
      await _guardarRegistro(r);
    }
  }

  void _ingresar() {
    final r = _registro;
    if (r == null) return;
    if (r['enviado'] != true && RegistroService.configurado) {
      _reintentarEnvio(r);
    }
    widget.onLoginSuccess(UsuarioSesion(
      nombreApellido: (r['nombre'] ?? '').toString(),
      email: (r['email'] ?? '').toString(),
      telefono: (r['telefono'] ?? '').toString(),
    ));
  }

  void _usarOtrosDatos() {
    final r = _registro;
    setState(() {
      if (r != null) {
        _nombreCtrl.text = (r['nombre'] ?? '').toString();
        _emailCtrl.text = (r['email'] ?? '').toString();
        _telefonoCtrl.text = (r['telefono'] ?? '').toString();
      }
      _registro = null;
      _acepta = false;
      _mensaje = null;
    });
  }

  Future<void> _borrarDatos() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Borrar mis datos de este equipo'),
        content: const Text(
          'Se elimina el registro guardado en este equipo. Para que también se eliminen de la planilla de SW ASOCIADOS, escribí a swasociados26@gmail.com.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Borrar',
                style: TextStyle(color: SWTheme.dangerRed)),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      final f = await _archivo(_archivoRegistro);
      if (await f.exists()) await f.delete();
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _registro = null;
      _acepta = false;
      _nombreCtrl.clear();
      _emailCtrl.clear();
      _telefonoCtrl.clear();
      _mensaje = 'Registro borrado de este equipo.';
    });
  }

  // --------------------------------- UI ------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: _cargando
                  ? const Padding(
                      padding: EdgeInsets.all(40),
                      child: CircularProgressIndicator(),
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _cabecera(),
                        const SizedBox(height: 16),
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(18),
                            child: _registro == null
                                ? _formularioRegistro()
                                : _tarjetaBienvenida(),
                          ),
                        ),
                        const SizedBox(height: 12),
                        _pie(),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _cabecera() {
    return Column(
      children: [
        Container(
          width: 72,
          height: 72,
          decoration: const BoxDecoration(
            color: SWTheme.primaryNavy,
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.science, color: Colors.white, size: 40),
        ),
        const SizedBox(height: 10),
        const Text(
          'BioCostos',
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.bold,
            color: SWTheme.primaryNavy,
          ),
        ),
        const Text(
          'SW ASOCIADOS',
          style: TextStyle(
            fontSize: 13,
            letterSpacing: 2,
            fontWeight: FontWeight.w600,
            color: SWTheme.primaryBlue,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          decoration: BoxDecoration(
            color: SWTheme.alertOrange.withOpacity(0.15),
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Text(
            'Versión de prueba',
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }

  Widget _formularioRegistro() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Registrate para comenzar',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: SWTheme.primaryNavy,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Los tres datos son obligatorios. Los usamos solo para contactarte por esta herramienta.',
            style: TextStyle(fontSize: 12, color: Colors.blueGrey.shade600),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _nombreCtrl,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Nombre y apellido *',
              prefixIcon: Icon(Icons.person_outline),
            ),
            validator: _valNombre,
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: _emailCtrl,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(
              labelText: 'Correo electrónico *',
              prefixIcon: Icon(Icons.mail_outline),
            ),
            validator: _valEmail,
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: _telefonoCtrl,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'Teléfono (con código de área) *',
              prefixIcon: Icon(Icons.phone_outlined),
            ),
            validator: _valTelefono,
          ),
          const SizedBox(height: 8),
          CheckboxListTile(
            value: _acepta,
            onChanged: (v) => setState(() => _acepta = v ?? false),
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: EdgeInsets.zero,
            title: const Text(
              'Acepto que SW ASOCIADOS trate mis datos según el aviso de privacidad.',
              style: TextStyle(fontSize: 12),
            ),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => mostrarAvisoPrivacidad(context),
              child: const Text('Leer el aviso de privacidad'),
            ),
          ),
          if (_mensaje != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                _mensaje!,
                style: const TextStyle(fontSize: 12, color: SWTheme.dangerRed),
              ),
            ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: SWTheme.primaryBlue,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            onPressed: (_acepta && !_enviando) ? _registrar : null,
            child: _enviando
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white),
                  )
                : const Text(
                    'Registrarme e ingresar',
                    style: TextStyle(
                        color: Colors.white, fontWeight: FontWeight.bold),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _tarjetaBienvenida() {
    final r = _registro;
    final nombre = r == null ? '' : (r['nombre'] ?? '').toString();
    final email = r == null ? '' : (r['email'] ?? '').toString();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Hola, $nombre',
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: SWTheme.primaryNavy,
          ),
        ),
        const SizedBox(height: 2),
        Text(email,
            style: TextStyle(fontSize: 12, color: Colors.blueGrey.shade600)),
        if (_mensaje != null) ...[
          const SizedBox(height: 8),
          Text(_mensaje!, style: const TextStyle(fontSize: 12)),
        ],
        const SizedBox(height: 14),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: SWTheme.primaryBlue,
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
          onPressed: _ingresar,
          child: const Text(
            'Ingresar',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(height: 6),
        TextButton(
          onPressed: _usarOtrosDatos,
          child: const Text('No soy yo / usar otros datos'),
        ),
        TextButton(
          onPressed: _borrarDatos,
          child: const Text('Borrar mis datos de este equipo'),
        ),
      ],
    );
  }

  Widget _pie() {
    return Column(
      children: [
        TextButton(
          onPressed: () => mostrarAvisoPrivacidad(context),
          child: const Text('Aviso de privacidad'),
        ),
        Text(
          '© SW ASOCIADOS  ·  ${widget.versionLabel}',
          style: TextStyle(fontSize: 11, color: Colors.blueGrey.shade500),
        ),
        Text(
          'Consultas: swasociados26@gmail.com',
          style: TextStyle(fontSize: 11, color: Colors.blueGrey.shade500),
        ),
      ],
    );
  }
}
