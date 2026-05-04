/// Tema visual do aplicativo PAC — Pelada dos Amigos em Cristo.
/// Paleta baseada na logo oficial: Preto + Dourado + Branco.
/// Identidade sóbria e elegante com detalhes dourados de destaque.
library;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  AppTheme._();

  // === PALETA OFICIAL PAC (extraída da logo) ===
  // Preto dominante (fundo da logo)
  static const Color primaryBlack = Color(0xFF000000);
  // Dourado PAC (borda e detalhes da logo)
  static const Color gold = Color(0xFFC5A55A);
  // Dourado claro (variação para hover/destaque)
  static const Color goldLight = Color(0xFFD4BA7A);
  // Dourado escuro (variação para sombras)
  static const Color goldDark = Color(0xFF9E7E3A);
  // Branco (textos e faixa da logo)
  static const Color white = Color(0xFFFFFFFF);
  // Marrom madeira (cruz da logo — usado em detalhes quentes)
  static const Color woodBrown = Color(0xFF8B6914);

  // Superfícies escuras (variações de preto para profundidade)
  static const Color backgroundDark = Color(0xFF0A0A0A);
  static const Color surfaceDark = Color(0xFF141414);
  static const Color cardDark = Color(0xFF1C1C1C);

  // Cores dos times (mantidas vibrantes para contraste no fundo escuro)
  static const Color teamBlue = Color(0xFF1565C0);
  static const Color teamRed = Color(0xFFC62828);
  static const Color teamGreen = Color(0xFF2E7D32);
  static const Color teamYellow = Color(0xFFF9A825);

  /// Retorna a cor do time baseado no índice (0-3)
  static Color getTeamColor(int index) {
    switch (index) {
      case 0:
        return teamBlue;
      case 1:
        return teamRed;
      case 2:
        return teamGreen;
      case 3:
        return teamYellow;
      default:
        return teamBlue;
    }
  }

  /// Tema escuro principal PAC — preto com acentos dourados.
  /// Espelha a identidade da logo: elegante, sóbrio e impactante.
  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: ColorScheme.dark(
        primary: gold,
        onPrimary: primaryBlack,
        secondary: goldLight,
        onSecondary: primaryBlack,
        surface: surfaceDark,
        onSurface: white,
        error: Colors.redAccent,
      ),
      scaffoldBackgroundColor: backgroundDark,

      // Tipografia com Google Fonts — Poppins para modernidade
      textTheme: GoogleFonts.poppinsTextTheme(
        ThemeData.dark().textTheme,
      ),

      // AppBar preta com título dourado — remetendo à logo
      appBarTheme: AppBarTheme(
        backgroundColor: primaryBlack,
        foregroundColor: gold,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: GoogleFonts.poppins(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: gold,
        ),
        iconTheme: const IconThemeData(color: gold),
      ),

      // Cards escuros com borda sutil dourada
      cardTheme: CardThemeData(
        color: cardDark,
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: gold.withValues(alpha: 0.15)),
        ),
      ),

      // Botões elevados dourados (destaque principal)
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: gold,
          foregroundColor: primaryBlack,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: GoogleFonts.poppins(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),

      // FAB dourado — ação principal sempre visível
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: gold,
        foregroundColor: primaryBlack,
        elevation: 6,
      ),

      // Bottom Navigation — preto com ícones dourados quando ativo
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: primaryBlack,
        selectedItemColor: gold,
        unselectedItemColor: Colors.grey[600],
        type: BottomNavigationBarType.fixed,
        elevation: 8,
      ),

      // Inputs com foco dourado
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: cardDark,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: gold, width: 2),
        ),
        labelStyle: TextStyle(color: gold.withValues(alpha: 0.7)),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
      ),

      // Diálogos escuros com bordas arredondadas
      dialogTheme: DialogThemeData(
        backgroundColor: surfaceDark,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),

      // Chips com estilo dourado
      chipTheme: ChipThemeData(
        backgroundColor: cardDark,
        selectedColor: gold,
        labelStyle: const TextStyle(color: white),
        secondaryLabelStyle: const TextStyle(color: primaryBlack),
        side: BorderSide(color: gold.withValues(alpha: 0.3)),
      ),

      // Dividers sutis
      dividerTheme: DividerThemeData(
        color: gold.withValues(alpha: 0.15),
        thickness: 1,
      ),
    );
  }
}
