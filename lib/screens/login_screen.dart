import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import '../services/envio_automatico_sheets_service.dart';

class UsuarioSesion {
  final String nombreApellido;
  final String email;
  final String matricula;

  const UsuarioSesion({
    required this.nombreApellido,
    required this.email,
    required this.matricula,
  });

  String get etiquetaParaSheets =>
      '$nombreApellido (Mat. $matricula) <$email>';
}

class LoginScreen extends StatefulWidget {
  final void Function(UsuarioSesion usuario) onLoginSuccess;
  final String versionLabel;

  const LoginScreen({
    super.key,
    required this.onLoginSuccess,
    this.versionLabel = 'v1.0.0',
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _nombreController = TextEditingController();
  final _matriculaController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _modoRegistro = false;
  bool _cargandoPerfil = true;
  bool _tieneRegistroGuardado = false;
  bool _enviando = false;
  String? _passwordGuardada;
  String? _errorMessage;
  String? _infoMessage;

  @override
  void initState() {
    super.initState();
    _cargarPerfilGuardado();
  }

  @override
  void dispose() {
    _nombreController.dispose();
    _matriculaController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<File> _archivoPerfil() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}${Platform.pathSeparator}biocostos_perfil.json');
  }

  Future<void> _cargarPerfilGuardado() async {
    try {
      final file = await _archivoPerfil();
      if (await file.exists()) {
        final raw = await file.readAsString();
        final data = jsonDecode(raw) as Map<String, dynamic>;
        final nombre = (data['nombreApellido'] ?? '').toString().trim();
        final matricula = (data['matricula'] ?? '').toString().trim();
        final email = (data['email'] ?? '').toString().trim();
        final pass = (data['password'] ?? '').toString();

        if (nombre.isNotEmpty &&
            matricula.isNotEmpty &&
            email.isNotEmpty &&
            pass.isNotEmpty) {
          if (!mounted) return;
          setState(() {
            _nombreController.text = nombre;
            _matriculaController.text = matricula;
            _emailController.text = email;
            _passwordGuardada = pass;
            _tieneRegistroGuardado = true;
            _modoRegistro = false;
            _cargandoPerfil = false;
            _infoMessage =
                'Usuario registrado en este equipo. Ingresá tu contraseña para iniciar sesión.';
          });
          return;
        }
      }
    } catch (_) {}

    if (!mounted) return;
    setState(() {
      _tieneRegistroGuardado = false;
      _modoRegistro = true;
      _cargandoPerfil = false;
      _infoMessage =
          'Primera vez en la app: completá tus datos y matrícula, y tocá "Registrar por primera vez".';
    });
  }

  Future<void> _guardarPerfilEnDisco({
    required String nombre,
    required String matricula,
    required String email,
    required String password,
  }) async {
    final file = await _archivoPerfil();
    await file.writeAsString(
      jsonEncode({
        'nombreApellido': nombre,
        'matricula': matricula,
        'email': email,
        'password': password,
        'registradoEn': DateTime.now().toIso8601String(),
        'versionApp': widget.versionLabel,
        'plataforma': Platform.operatingSystem,
      }),
      flush: true,
    );
  }

  Future<void> _borrarRegistroGuardado() async {
    try {
      final file = await _archivoPerfil();
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {}

    if (!mounted) return;
    setState(() {
      _nombreController.clear();
      _matriculaController.clear();
      _emailController.clear();
      _passwordController.clear();
      _passwordGuardada = null;
      _tieneRegistroGuardado = false;
      _modoRegistro = true;
      _errorMessage = null;
      _infoMessage =
          'Registro local eliminado. Completá los datos para registrar un usuario.';
    });
  }

  String? _validarNombreApellido(String valor) {
    final limpio = valor.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (limpio.isEmpty) {
      return 'Completá tu nombre y apellido.';
    }

    final partes = limpio.split(' ');
    if (partes.length < 2) {
      return 'Ingresá nombre y apellido (al menos dos palabras).';
    }

    // Mínimo 3 letras en cada palabra del nombre y apellido.
    final soloLetrasRegex = RegExp(r"^[A-Za-zÁÉÍÓÚÜÑáéíóúüñ'\-]+$");
    final repeticionExcesivaRegex =
        RegExp(r'(.)\1{2,}', caseSensitive: false);
    final patronRepetidoRegex =
        RegExp(r'^([a-z]{2})\1{1,}$', caseSensitive: false);

    for (final parte in partes) {
      if (parte.length < 3) {
        return 'Cada parte de tu nombre y apellido debe tener al menos 3 letras.';
      }
      if (!soloLetrasRegex.hasMatch(parte)) {
        return 'El nombre y apellido solo deben contener letras.';
      }
      if (repeticionExcesivaRegex.hasMatch(parte) ||
          patronRepetidoRegex.hasMatch(parte)) {
        return 'Ingresá un nombre y apellido reales (no letras repetidas o sin sentido).';
      }
    }

    return null;
  }

  String? _validarMatricula(String valor) {
    final limpia = valor.trim().toUpperCase();
    if (limpia.isEmpty) {
      return 'Completá tu matrícula profesional.';
    }
    if (limpia.length < 3) {
      return 'La matrícula debe tener al menos 3 caracteres.';
    }
    final matriculaRegex = RegExp(r'^[A-Z0-9\-/\.]{3,25}$');
    if (!matriculaRegex.hasMatch(limpia)) {
      return 'Ingresá una matrícula válida (letras, números, guión o barra).';
    }
    return null;
  }

  String? _validarEmail(String valor) {
    final limpio = valor.trim();
    if (limpio.isEmpty) {
      return 'Completá tu correo electrónico.';
    }

    final emailRegex = RegExp(
      r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$',
    );
    if (!emailRegex.hasMatch(limpio)) {
      return 'Ingresá un correo electrónico válido (ejemplo: nombre@dominio.com).';
    }

    final partes = limpio.split('@');
    final usuario = partes[0];
    final dominio = partes[1].split('.').first;

    if (usuario.length < 3 || dominio.length < 2) {
      return 'Ingresá un correo electrónico con usuario y dominio válidos.';
    }

    if (RegExp(r'(.)\1{3,}').hasMatch(usuario) ||
        RegExp(r'^([a-z]{2})\1{1,}$', caseSensitive: false).hasMatch(usuario)) {
      return 'Ingresá un correo electrónico real.';
    }

    return null;
  }

  String? _validarPassword(String valor) {
    if (valor.isEmpty) {
      return 'Completá una contraseña.';
    }
    if (valor.length < 6) {
      return 'La contraseña debe tener al menos 6 caracteres.';
    }
    return null;
  }

  Future<void> _registrarUsuarioRemoto({
    required String nombre,
    required String matricula,
    required String email,
    required String evento,
  }) async {
    try {
      await EnvioAutomaticoSheetsService.enviarRegistro(
        correoUsuario: '$nombre | Mat: $matricula | $email',
        nombrePractica:
            '$evento (${widget.versionLabel} - ${Platform.operatingSystem})',
        arancelCobrado: 0.0,
        costoTotal: 0.0,
        margenPorcentual: 0.0,
      );
    } catch (_) {
      // No bloquea el acceso si no hay conexión en ese momento.
    }
  }

  Future<void> _registrarPorPrimeraVez() async {
    final nombre =
        _nombreController.text.trim().replaceAll(RegExp(r'\s+'), ' ');
    final matricula = _matriculaController.text.trim().toUpperCase();
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    final errNombre = _validarNombreApellido(nombre);
    if (errNombre != null) {
      setState(() => _errorMessage = errNombre);
      return;
    }

    final errMatricula = _validarMatricula(matricula);
    if (errMatricula != null) {
      setState(() => _errorMessage = errMatricula);
      return;
    }

    final errEmail = _validarEmail(email);
    if (errEmail != null) {
      setState(() => _errorMessage = errEmail);
      return;
    }

    final errPass = _validarPassword(password);
    if (errPass != null) {
      setState(() => _errorMessage = errPass);
      return;
    }

    setState(() {
      _enviando = true;
      _errorMessage = null;
    });

    await _guardarPerfilEnDisco(
      nombre: nombre,
      matricula: matricula,
      email: email,
      password: password,
    );

    await _registrarUsuarioRemoto(
      nombre: nombre,
      matricula: matricula,
      email: email,
      evento: 'ALTA_REGISTRO',
    );

    if (!mounted) return;
    setState(() {
      _nombreController.text = nombre;
      _matriculaController.text = matricula;
      _emailController.text = email;
      _passwordGuardada = password;
      _tieneRegistroGuardado = true;
      _modoRegistro = false;
      _enviando = false;
      _infoMessage = '¡Registro guardado! Tus datos quedaron cargados.';
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Registro guardado y asentado. Ya podés usar la aplicación.',
        ),
      ),
    );

    widget.onLoginSuccess(
      UsuarioSesion(
        nombreApellido: nombre,
        email: email,
        matricula: matricula,
      ),
    );
  }

  Future<void> _iniciarSesion() async {
    if (!_tieneRegistroGuardado || _passwordGuardada == null) {
      setState(() {
        _modoRegistro = true;
        _errorMessage =
            'Primero tenés que registrarte con "Registrar por primera vez".';
      });
      return;
    }

    final nombre =
        _nombreController.text.trim().replaceAll(RegExp(r'\s+'), ' ');
    final matricula = _matriculaController.text.trim().toUpperCase();
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    final errNombre = _validarNombreApellido(nombre);
    if (errNombre != null) {
      setState(() => _errorMessage = errNombre);
      return;
    }

    final errMatricula = _validarMatricula(matricula);
    if (errMatricula != null) {
      setState(() => _errorMessage = errMatricula);
      return;
    }

    final errEmail = _validarEmail(email);
    if (errEmail != null) {
      setState(() => _errorMessage = errEmail);
      return;
    }

    if (password.isEmpty) {
      setState(() =>
          _errorMessage = 'Ingresá tu contraseña para iniciar sesión.');
      return;
    }

    if (password != _passwordGuardada) {
      setState(() =>
          _errorMessage = 'La contraseña no coincide con el usuario registrado.');
      return;
    }

    setState(() {
      _enviando = true;
      _errorMessage = null;
    });

    await _registrarUsuarioRemoto(
      nombre: nombre,
      matricula: matricula,
      email: email,
      evento: 'INICIO_SESION',
    );

    if (!mounted) return;
    setState(() => _enviando = false);

    widget.onLoginSuccess(
      UsuarioSesion(
        nombreApellido: nombre,
        email: email,
        matricula: matricula,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final camposBloqueados = !_modoRegistro && _tieneRegistroGuardado;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Costeo Bioquímico • S&W'),
        centerTitle: true,
      ),
      body: Column(
        children: [
          Expanded(
            child: Center(
              child: _cargandoPerfil
                  ? const CircularProgressIndicator()
                  : SingleChildScrollView(
                      padding: const EdgeInsets.all(24),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 430),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              _modoRegistro
                                  ? 'Registrar por Primera Vez'
                                  : 'Iniciar Sesión',
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 8),
                            if (_infoMessage != null)
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: Colors.blueGrey.withOpacity(0.10),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  _infoMessage!,
                                  style: const TextStyle(fontSize: 13),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            const SizedBox(height: 18),
                            TextField(
                              controller: _nombreController,
                              readOnly: camposBloqueados,
                              textCapitalization: TextCapitalization.words,
                              decoration: InputDecoration(
                                labelText: 'Nombre y Apellido *',
                                hintText: 'Ej: Sergio Sosa',
                                helperText:
                                    'Mínimo 3 letras en nombre y apellido',
                                filled: camposBloqueados,
                                border: const OutlineInputBorder(),
                              ),
                            ),
                            const SizedBox(height: 14),
                            TextField(
                              controller: _matriculaController,
                              readOnly: camposBloqueados,
                              textCapitalization: TextCapitalization.characters,
                              decoration: InputDecoration(
                                labelText: 'Matrícula Profesional *',
                                hintText: 'Ej: MP-1234',
                                filled: camposBloqueados,
                                border: const OutlineInputBorder(),
                              ),
                            ),
                            const SizedBox(height: 14),
                            TextField(
                              controller: _emailController,
                              readOnly: camposBloqueados,
                              keyboardType: TextInputType.emailAddress,
                              decoration: InputDecoration(
                                labelText: 'Correo electrónico *',
                                hintText: 'Ej: usuario@laboratorio.com',
                                filled: camposBloqueados,
                                border: const OutlineInputBorder(),
                              ),
                            ),
                            const SizedBox(height: 14),
                            TextField(
                              controller: _passwordController,
                              obscureText: true,
                              decoration: const InputDecoration(
                                labelText: 'Contraseña (mín. 6 caracteres) *',
                                border: OutlineInputBorder(),
                              ),
                            ),
                            if (_errorMessage != null) ...[
                              const SizedBox(height: 12),
                              Text(
                                _errorMessage!,
                                style: const TextStyle(
                                  color: Colors.red,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                            const SizedBox(height: 22),
                            if (_modoRegistro) ...[
                              ElevatedButton.icon(
                                onPressed:
                                    _enviando ? null : _registrarPorPrimeraVez,
                                icon: _enviando
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                            strokeWidth: 2),
                                      )
                                    : const Icon(Icons.person_add),
                                label: Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 14),
                                  child: Text(
                                    _enviando
                                        ? 'Registrando...'
                                        : 'Registrar por primera vez',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                              if (_tieneRegistroGuardado) ...[
                                const SizedBox(height: 10),
                                OutlinedButton(
                                  onPressed: _enviando
                                      ? null
                                      : () {
                                          setState(() {
                                            _modoRegistro = false;
                                            _errorMessage = null;
                                          });
                                        },
                                  child: const Padding(
                                    padding: EdgeInsets.symmetric(vertical: 12),
                                    child: Text('Volver a Iniciar sesión'),
                                  ),
                                ),
                              ],
                            ] else ...[
                              ElevatedButton.icon(
                                onPressed: _enviando ? null : _iniciarSesion,
                                icon: _enviando
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                            strokeWidth: 2),
                                      )
                                    : const Icon(Icons.login),
                                label: Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 14),
                                  child: Text(
                                    _enviando
                                        ? 'Ingresando...'
                                        : 'Iniciar sesión',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              OutlinedButton.icon(
                                onPressed: _enviando
                                    ? null
                                    : () {
                                        setState(() {
                                          _modoRegistro = true;
                                          _errorMessage = null;
                                        });
                                      },
                                icon: const Icon(Icons.edit),
                                label: const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 12),
                                  child: Text(
                                      'Registrar por primera vez / Actualizar datos'),
                                ),
                              ),
                            ],
                            if (_tieneRegistroGuardado) ...[
                              const SizedBox(height: 6),
                              TextButton(
                                onPressed:
                                    _enviando ? null : _borrarRegistroGuardado,
                                child: const Text(
                                  'Borrar usuario registrado en este equipo',
                                  style: TextStyle(fontSize: 12),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              widget.versionLabel,
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
          ),
        ],
      ),
    );
  }
}
