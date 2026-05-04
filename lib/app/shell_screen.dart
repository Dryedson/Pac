/// Tela shell que contém a bottom navigation bar.
/// Envolve as telas principais (Partidas, Jogadores, Relatórios)
/// mantendo a barra de navegação persistente ao trocar de aba.
library;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:pelada_dos_amigos_cristaos/app/theme.dart';

class ShellScreen extends StatelessWidget {
  /// Widget da tela ativa (injetado pelo GoRouter)
  final Widget child;

  const ShellScreen({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // AnimatedSwitcher para transição suave entre abas
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        switchInCurve: Curves.easeOut,
        switchOutCurve: Curves.easeIn,
        child: child,
      ),
      bottomNavigationBar: _buildBottomNav(context),
    );
  }

  /// Barra de navegação inferior com 3 abas e visual premium.
  /// Aba ativa destacada com glow dourado sutil.
  Widget _buildBottomNav(BuildContext context) {
    // Determina qual aba está ativa baseado na rota atual
    final location = GoRouterState.of(context).uri.toString();
    int currentIndex = 0;
    if (location.startsWith('/players')) {
      currentIndex = 1;
    } else if (location.startsWith('/reports')) {
      currentIndex = 2;
    }

    return Container(
      decoration: BoxDecoration(
        // Linha dourada sutil no topo da barra
        border: Border(
          top: BorderSide(
            color: AppTheme.gold.withValues(alpha: 0.15),
            width: 0.5,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.4),
            blurRadius: 12,
            offset: const Offset(0, -3),
          ),
          // Glow dourado sutil
          BoxShadow(
            color: AppTheme.gold.withValues(alpha: 0.05),
            blurRadius: 20,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: BottomNavigationBar(
        currentIndex: currentIndex,
        onTap: (index) {
          switch (index) {
            case 0:
              context.go('/matches');
              break;
            case 1:
              context.go('/players');
              break;
            case 2:
              context.go('/reports');
              break;
          }
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.sports_soccer_outlined),
            activeIcon: Icon(Icons.sports_soccer),
            label: 'Partidas',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.people_outline),
            activeIcon: Icon(Icons.people),
            label: 'Jogadores',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.bar_chart_outlined),
            activeIcon: Icon(Icons.bar_chart),
            label: 'Relatórios',
          ),
        ],
      ),
    );
  }
}
