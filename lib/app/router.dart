/// Configuração de rotas do aplicativo usando GoRouter.
/// Define todas as rotas e a navegação entre telas.
/// Usa shell route para manter a bottom navigation bar persistente.
library;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:pelada_dos_amigos_cristaos/features/players/screens/players_screen.dart';
import 'package:pelada_dos_amigos_cristaos/features/players/screens/add_player_screen.dart';
import 'package:pelada_dos_amigos_cristaos/features/players/screens/edit_player_screen.dart';
import 'package:pelada_dos_amigos_cristaos/features/players/models/player_model.dart';
import 'package:pelada_dos_amigos_cristaos/features/match/screens/matches_screen.dart';
import 'package:pelada_dos_amigos_cristaos/features/match/screens/new_match_screen.dart';
import 'package:pelada_dos_amigos_cristaos/features/match/screens/match_detail_screen.dart';
import 'package:pelada_dos_amigos_cristaos/features/teams/screens/team_setup_screen.dart';
import 'package:pelada_dos_amigos_cristaos/features/awards/screens/awards_screen.dart';
import 'package:pelada_dos_amigos_cristaos/features/awards/screens/award_celebration_screen.dart';
import 'package:pelada_dos_amigos_cristaos/features/reports/screens/reports_screen.dart';
import 'package:pelada_dos_amigos_cristaos/app/shell_screen.dart';

/// Chave de navegação global para controle programático
final _rootNavigatorKey = GlobalKey<NavigatorState>();
final _shellNavigatorKey = GlobalKey<NavigatorState>();

/// Transição slide-up suave — usada em telas de criação/edição
CustomTransitionPage<void> _slideUpPage({
  required Widget child,
  required GoRouterState state,
}) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 350),
    reverseTransitionDuration: const Duration(milliseconds: 250),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final slide = Tween(begin: const Offset(0, 0.15), end: Offset.zero)
          .animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic));
      final fade = CurvedAnimation(parent: animation, curve: Curves.easeOut);
      return FadeTransition(
        opacity: fade,
        child: SlideTransition(position: slide, child: child),
      );
    },
  );
}

/// Transição fade suave — usada em telas de detalhe
CustomTransitionPage<void> _fadePage({
  required Widget child,
  required GoRouterState state,
}) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 300),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      return FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
        child: child,
      );
    },
  );
}

/// Configuração principal do router com todas as rotas do app.
final GoRouter appRouter = GoRouter(
  navigatorKey: _rootNavigatorKey,
  initialLocation: '/matches',
  routes: [
    // Shell Route — mantém a bottom navigation bar em todas as abas
    ShellRoute(
      navigatorKey: _shellNavigatorKey,
      builder: (context, state, child) => ShellScreen(child: child),
      routes: [
        // Aba: Partidas (tela inicial)
        GoRoute(
          path: '/matches',
          name: 'matches',
          builder: (context, state) => const MatchesScreen(),
        ),

        // Aba: Jogadores
        GoRoute(
          path: '/players',
          name: 'players',
          builder: (context, state) => const PlayersScreen(),
        ),

        // Aba: Relatórios
        GoRoute(
          path: '/reports',
          name: 'reports',
          builder: (context, state) => const ReportsScreen(),
        ),
      ],
    ),

    // Rotas fora do shell (sem bottom nav) — telas de detalhe/ação
    GoRoute(
      path: '/matches/new',
      name: 'new-match',
      parentNavigatorKey: _rootNavigatorKey,
      pageBuilder: (context, state) =>
          _slideUpPage(state: state, child: const NewMatchScreen()),
    ),
    GoRoute(
      path: '/matches/:matchId',
      name: 'match-detail',
      parentNavigatorKey: _rootNavigatorKey,
      pageBuilder: (context, state) {
        final matchId = state.pathParameters['matchId']!;
        return _fadePage(state: state, child: MatchDetailScreen(matchId: matchId));
      },
    ),
    GoRoute(
      path: '/matches/:matchId/teams',
      name: 'team-setup',
      parentNavigatorKey: _rootNavigatorKey,
      pageBuilder: (context, state) {
        final matchId = state.pathParameters['matchId']!;
        return _slideUpPage(state: state, child: TeamSetupScreen(matchId: matchId));
      },
    ),
    GoRoute(
      path: '/matches/:matchId/awards',
      name: 'awards',
      parentNavigatorKey: _rootNavigatorKey,
      pageBuilder: (context, state) {
        final matchId = state.pathParameters['matchId']!;
        return _fadePage(state: state, child: AwardsScreen(matchId: matchId));
      },
    ),
    GoRoute(
      path: '/players/add',
      name: 'add-player',
      parentNavigatorKey: _rootNavigatorKey,
      pageBuilder: (context, state) =>
          _slideUpPage(state: state, child: const AddPlayerScreen()),
    ),
    // Rota para tela de celebração pós-pelada — recebe List<AwardData> via extra
    GoRoute(
      path: '/matches/:matchId/celebration',
      name: 'celebration',
      parentNavigatorKey: _rootNavigatorKey,
      pageBuilder: (context, state) {
        final awards = state.extra! as List<AwardData>;
        return _fadePage(
          state: state,
          child: AwardCelebrationScreen(awards: awards),
        );
      },
    ),
    // Rota para editar jogador existente — recebe PlayerModel via extra
    GoRoute(
      path: '/players/edit',
      name: 'edit-player',
      parentNavigatorKey: _rootNavigatorKey,
      pageBuilder: (context, state) {
        final player = state.extra! as PlayerModel;
        return _slideUpPage(state: state, child: EditPlayerScreen(player: player));
      },
    ),
  ],
);
