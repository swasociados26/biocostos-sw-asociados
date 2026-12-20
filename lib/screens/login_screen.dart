import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import '../services/clave_local.dart';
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
  final TextEditingController _claveCtrl = TextEditingController();
  final TextEditingController _clave2Ctrl = TextEditingController();
  final TextEditingController _ingresoCtrl = TextEditingController();

  bool _cargando = true;
  bool _trabajando = false;
  bool _acepta = false;
  bool _verClave = false;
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
    _claveCtrl.dispose();
    _clave2Ctrl.dispose();
    _ingresoCtrl.dispose();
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

  // ------------------------------ validaciones -----------------------------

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

  String? _valClave(String? v) {
    if ((v ?? '').length < 6) return 'Usá al menos 6 caracteres.';
    return null;
  }

  String? _valClave2(String? v) {
    if ((v ?? '') != _claveCtrl.text) return 'Las contraseñas no coinciden.';
    return null;
  }

  // -------------------------------- acciones -------------------------------

  Future<void> _registrar() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (!_acepta) {
      setState(() =>
          _mensaje = 'Para registrarte tenés que aceptar el aviso de privacidad.');
      return;
    }
    setState(() {
      _trabajando = true;
      _mensaje = null;
    });
    await Future<void>.delayed(const Duration(milliseconds: 50));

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
      ...ClaveLocal.crear(_claveCtrl.text),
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
      _trabajando = false;
      _registro = registro;
      _claveCtrl.clear();
      _clave2Ctrl.clear();
    });
    _ingresar();
  }

  Future<void> _crearClaveParaRegistroExistente() async {
    final r = _registro;
    if (r == null) return;
    if (_valClave(_claveCtrl.text) != null ||
        _valClave2(_clave2Ctrl.text) != null) {
      setState(() => _mensaje =
          'La contraseña debe tener al menos 6 caracteres y coincidir en los dos campos.');
      return;
    }
    setState(() {
      _trabajando = true;
      _mensaje = null;
    });
    await Future<void>.delayed(const Duration(milliseconds: 50));
    r.addAll(ClaveLocal.crear(_claveCtrl.text));
    await _guardarRegistro(r);
    if (!mounted) return;
    setState(() {
      _trabajando = false;
      _claveCtrl.clear();
      _clave2Ctrl.clear();
    });
    _ingresar();
  }

  Future<void> _verificarIngreso() async {
    final r = _registro;
    if (r == null) return;
    setState(() {
      _trabajando = true;
      _mensaje = null;
    });
    await Future<void>.delayed(const Duration(milliseconds: 50));
    final ok = ClaveLocal.verificar(_ingresoCtrl.text, r);
    if (!mounted) return;
    if (ok) {
      setState(() {
        _trabajando = false;
        _ingresoCtrl.clear();
      });
      _ingresar();
    } else {
      setState(() {
        _trabajando = false;
        _mensaje = 'Contraseña incorrecta.';
      });
    }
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

  /// Olvidó la contraseña: la única salida segura sin servidor es borrar los
  /// datos guardados en este equipo y registrarse de nuevo.
  Future<void> _restablecer() async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Olvidé mi contraseña'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Como la contraseña se guarda solo en este equipo, no se puede recuperar. Para volver a entrar hay que borrar TODOS los datos guardados en este equipo (determinaciones, listas de precios, obras sociales y configuración) y registrarse de nuevo.',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 10),
            const Text('Si querés continuar, escribí BORRAR:',
                style: TextStyle(fontSize: 12)),
            TextField(controller: ctrl),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () =>
                Navigator.pop(ctx, ctrl.text.trim().toUpperCase() == 'BORRAR'),
            child: const Text('Borrar todo',
                style: TextStyle(color: SWTheme.dangerRed)),
          ),
        ],
      ),
    );
    if (ok != true) return;

    try {
      final dir = await getApplicationDocumentsDirectory();
      await for (final e in dir.list()) {
        if (e is File) {
          final nombre =
              e.uri.pathSegments.isNotEmpty ? e.uri.pathSegments.last : '';
          if (nombre.startsWith('biocostos_') && nombre.endsWith('.json')) {
            try {
              await e.delete();
            } catch (_) {}
          }
        }
      }
    } catch (_) {}
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('Datos borrados'),
        content: const Text(
            'La aplicación se va a cerrar. Volvé a abrirla para registrarte de nuevo.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Aceptar'),
          ),
        ],
      ),
    );
    if (Platform.isAndroid) {
      SystemNavigator.pop();
    } else {
      exit(0);
    }
  }

  // --------------------------------- UI ------------------------------------

  @override
  Widget build(BuildContext context) {
    final r = _registro;
    Widget tarjeta;
    if (r == null) {
      tarjeta = _formularioRegistro();
    } else if (!ClaveLocal.tieneClave(r)) {
      tarjeta = _tarjetaCrearClave();
    } else {
      tarjeta = _tarjetaIngreso();
    }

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
                            child: tarjeta,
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

  Widget _campoClave({
    required TextEditingController ctrl,
    required String etiqueta,
    String? Function(String?)? validator,
    void Function(String)? alEnviar,
  }) {
    return TextFormField(
      controller: ctrl,
      obscureText: !_verClave,
      validator: validator,
      onFieldSubmitted: alEnviar,
      decoration: InputDecoration(
        labelText: etiqueta,
        prefixIcon: const Icon(Icons.lock_outline),
        suffixIcon: IconButton(
          tooltip: _verClave ? 'Ocultar' : 'Mostrar',
          icon: Icon(_verClave ? Icons.visibility_off : Icons.visibility),
          onPressed: () => setState(() => _verClave = !_verClave),
        ),
      ),
    );
  }

  Widget _botonPrincipal(String texto, VoidCallback? onPressed) {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: SWTheme.primaryBlue,
        padding: const EdgeInsets.symmetric(vertical: 14),
      ),
      onPressed: _trabajando ? null : onPressed,
      child: _trabajando
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                  strokeWidth: 2, color: Colors.white),
            )
          : Text(
              texto,
              style: const TextStyle(
                  color: Colors.white, fontWeight: FontWeight.bold),
            ),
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
            'Todos los datos son obligatorios. Nombre, mail y teléfono los usamos solo para contactarte por esta herramienta. La contraseña queda solo en tu equipo.',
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
          const SizedBox(height: 10),
          _campoClave(
              ctrl: _claveCtrl,
              etiqueta: 'Contraseña (mínimo 6 caracteres) *',
              validator: _valClave),
          const SizedBox(height: 10),
          _campoClave(
              ctrl: _clave2Ctrl,
              etiqueta: 'Repetir contraseña *',
              validator: _valClave2),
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
          _botonPrincipal(
              'Registrarme e ingresar', _acepta ? _registrar : null),
        ],
      ),
    );
  }

  Widget _tarjetaCrearClave() {
    final nombre = (_registro?['nombre'] ?? '').toString();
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
        const SizedBox(height: 4),
        Text(
          'Creá una contraseña para proteger el acceso a la aplicación. Se guarda solo en este equipo.',
          style: TextStyle(fontSize: 12, color: Colors.blueGrey.shade600),
        ),
        const SizedBox(height: 12),
        _campoClave(
            ctrl: _claveCtrl, etiqueta: 'Contraseña (mínimo 6 caracteres)'),
        const SizedBox(height: 10),
        _campoClave(ctrl: _clave2Ctrl, etiqueta: 'Repetir contraseña'),
        if (_mensaje != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              _mensaje!,
              style: const TextStyle(fontSize: 12, color: SWTheme.dangerRed),
            ),
          ),
        const SizedBox(height: 14),
        _botonPrincipal('Guardar contraseña e ingresar',
            _crearClaveParaRegistroExistente),
      ],
    );
  }

  Widget _tarjetaIngreso() {
    final nombre = (_registro?['nombre'] ?? '').toString();
    final email = (_registro?['email'] ?? '').toString();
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
        const SizedBox(height: 14),
        _campoClave(
          ctrl: _ingresoCtrl,
          etiqueta: 'Contraseña',
          alEnviar: (_) => _verificarIngreso(),
        ),
        if (_mensaje != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              _mensaje!,
              style: const TextStyle(fontSize: 12, color: SWTheme.dangerRed),
            ),
          ),
        const SizedBox(height: 14),
        _botonPrincipal('Ingresar', _verificarIngreso),
        const SizedBox(height: 6),
        TextButton(
          onPressed: _restablecer,
          child: const Text('Olvidé mi contraseña'),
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
