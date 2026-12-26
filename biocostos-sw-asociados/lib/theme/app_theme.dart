// BioCostos - Copyright (c) 2026 SW ASOCIADOS. Todos los derechos reservados.
// Software propietario: queda prohibida su copia, modificación, distribución o
// ingeniería inversa sin autorización escrita de SW ASOCIADOS.

import 'package:flutter/material.dart';

class SWTheme {
  static const Color primaryNavy = Color(0xFF0A192F);      // Azul Marino Profundo institucional
  static const Color primaryBlue = Color(0xFF1E3A8A);      // Azul Corporativo
  static const Color accentCyan  = Color(0xFF0284C7);      // Azul Cyan dinámico
  static const Color lightBg     = Color(0xFFF1F5F9);      // Fondo gris/azul muy tenue
  static const Color surfaceCard = Color(0xFFFFFFFF);      // Blanco puro para tarjetas
  static const Color successGreen= Color(0xFF059669);      // Verde margen positivo
  static const Color alertOrange = Color(0xFFD97706);      // Ámbar margen ajustado
  static const Color dangerRed   = Color(0xFFDC2626);      // Rojo margen negativo

  static ThemeData get theme {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primaryBlue,
        primary: primaryBlue,
        secondary: accentCyan,
        background: lightBg,
        surface: surfaceCard,
      ),
      scaffoldBackgroundColor: lightBg,
      appBarTheme: const AppBarTheme(
        backgroundColor: primaryNavy,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: Colors.white,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.5,
        ),
      ),
      cardTheme: CardTheme(
        color: surfaceCard,
        elevation: 1.5,
        shadowColor: primaryNavy.withOpacity(0.08),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: Colors.blueGrey.shade100, width: 0.8),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: Colors.blueGrey.shade200),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: Colors.blueGrey.shade200),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: primaryBlue, width: 2),
        ),
        labelStyle: TextStyle(color: Colors.blueGrey.shade700, fontSize: 14),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
    );
  }
}
