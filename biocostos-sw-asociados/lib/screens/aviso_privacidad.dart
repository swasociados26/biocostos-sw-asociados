// BioCostos - Copyright (c) 2026 SW ASOCIADOS. Todos los derechos reservados.
// Software propietario: queda prohibida su copia, modificación, distribución o
// ingeniería inversa sin autorización escrita de SW ASOCIADOS.

import 'package:flutter/material.dart';

const String kAvisoPrivacidad = '''AVISO DE PRIVACIDAD - BioCostos

Responsable: SW ASOCIADOS.
Contacto: swasociados26@gmail.com

QUÉ DATOS PEDIMOS
Nombre y apellido, correo electrónico y teléfono. Son obligatorios para registrarte y usar la aplicación. No pedimos ni guardamos datos de pacientes. La contraseña de acceso a la aplicación se guarda solo en tu equipo, protegida, y no se envía.

PARA QUÉ LOS USAMOS
Únicamente para contactarte por BioCostos: coordinar el uso de la aplicación, recibir tus comentarios, avisarte de novedades y mejoras y brindarte soporte. No vendemos ni cedemos tus datos a terceros.

DÓNDE SE GUARDAN
En un servicio de almacenamiento en la nube de un proveedor tecnológico, cuyos servidores pueden estar ubicados fuera de la Argentina, con acceso restringido al responsable. Lo que cargues en la aplicación (determinaciones, precios, obras sociales, configuración) queda solo en tu equipo y no se envía.

TUS DERECHOS
Podés acceder a tus datos, rectificarlos o pedir su supresión, en forma gratuita, escribiendo a swasociados26@gmail.com. También podés borrar el registro guardado en este equipo desde la pantalla de ingreso.

CONSERVACIÓN
Hasta que pidas la baja o hasta que dejen de ser necesarios para los fines indicados.

La Agencia de Acceso a la Información Pública, en su carácter de Órgano de Control de la Ley N° 25.326, tiene la atribución de atender las denuncias y reclamos que interpongan quienes resulten afectados en sus derechos por incumplimiento de las normas vigentes en materia de protección de datos personales.''';


Future<void> mostrarAvisoPrivacidad(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Aviso de privacidad', style: TextStyle(fontSize: 16)),
      content: const SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Text(kAvisoPrivacidad, style: TextStyle(fontSize: 12.5, height: 1.4)),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Cerrar'),
        ),
      ],
    ),
  );
}
