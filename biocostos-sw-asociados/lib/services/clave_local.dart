// BioCostos - Copyright (c) 2026 SW ASOCIADOS. Todos los derechos reservados.
// Software propietario: queda prohibida su copia, modificación, distribución o
// ingeniería inversa sin autorización escrita de SW ASOCIADOS.

import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

/// Contraseña de acceso a la aplicación. Se guarda solo en el equipo, como un
/// valor derivado (PBKDF2-HMAC-SHA256 con sal aleatoria); nunca en texto plano.
/// Es un bloqueo de acceso a la aplicación: no cifra los archivos del equipo.
class ClaveLocal {
  static const int iteraciones = 15000;

  static List<int> _derivar(String clave, List<int> sal, int iter) {
    final hmac = Hmac(sha256, utf8.encode(clave));
    var u = hmac.convert([...sal, 0, 0, 0, 1]).bytes;
    final t = List<int>.from(u);
    for (var i = 1; i < iter; i++) {
      u = hmac.convert(u).bytes;
      for (var j = 0; j < t.length; j++) {
        t[j] ^= u[j];
      }
    }
    return t;
  }

  static Map<String, dynamic> crear(String clave) {
    final rnd = Random.secure();
    final sal = List<int>.generate(16, (_) => rnd.nextInt(256));
    return {
      'claveSal': base64Encode(sal),
      'claveHash': base64Encode(_derivar(clave, sal, iteraciones)),
      'claveIter': iteraciones,
    };
  }

  static bool verificar(String clave, Map<String, dynamic> registro) {
    try {
      final sal = base64Decode((registro['claveSal'] ?? '').toString());
      final esperado = base64Decode((registro['claveHash'] ?? '').toString());
      final iter = int.tryParse((registro['claveIter'] ?? '').toString()) ??
          iteraciones;
      final calculado = _derivar(clave, sal, iter);
      if (calculado.length != esperado.length) return false;
      var diff = 0;
      for (var i = 0; i < calculado.length; i++) {
        diff |= calculado[i] ^ esperado[i];
      }
      return diff == 0;
    } catch (_) {
      return false;
    }
  }

  static bool tieneClave(Map<String, dynamic> registro) =>
      (registro['claveHash'] ?? '').toString().isNotEmpty &&
      (registro['claveSal'] ?? '').toString().isNotEmpty;
}
