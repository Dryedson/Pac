/// Tela de detalhe de uma partida — mostra jogadores escalados com
/// contadores de gols e permite encerrar a pelada.
///
/// Fluxo principal:
/// 1. Exibe todos os jogadores escalados (agrupados por time)
/// 2. Jogadores de linha têm botões +/- para contagem de gols
/// 3. Goleiros aparecem SEM contador de gols
/// 4. Botão "Encerrar Pelada" abre BottomSheet com:
///    a) Resumo do artilheiro (automático: ≥3 gols)
///    b) Seleção do melhor goleiro
///    c) Seleção do bola murcha
///    d) Confirmação e salvamento
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import 'package:pelada_dos_amigos_cristaos/app/theme.dart';
import 'package:pelada_dos_amigos_cristaos/features/match/providers/match_provider.dart';
import 'package:pelada_dos_amigos_cristaos/features/match/repository/match_repository.dart';
import 'package:pelada_dos_amigos_cristaos/features/match/models/match_model.dart';
import 'package:pelada_dos_amigos_cristaos/features/players/models/player_model.dart';
import 'package:pelada_dos_amigos_cristaos/features/teams/screens/team_setup_screen.dart';
import 'package:pelada_dos_amigos_cristaos/features/awards/models/award_model.dart';
import 'package:pelada_dos_amigos_cristaos/features/awards/repository/award_repository.dart';
import 'package:pelada_dos_amigos_cristaos/shared/constants/app_constants.dart';
import 'package:pelada_dos_amigos_cristaos/shared/widgets/cartoon_avatar.dart';
import 'package:pelada_dos_amigos_cristaos/features/awards/screens/award_celebration_screen.dart';

/// Provider local — contagem de gols por jogador na partida ativa.
/// Mapa: playerId → quantidade de gols.
final goalCountProvider =
    StateNotifierProvider<GoalCountNotifier, Map<String, int>>(
  (ref) => GoalCountNotifier(),
);

/// Notifier para controlar a contagem de gols por jogador.
class GoalCountNotifier extends StateNotifier<Map<String, int>> {
  GoalCountNotifier() : super({});

  /// Incrementa 1 gol para o jogador
  void increment(String playerId) {
    final updated = Map<String, int>.from(state);
    updated[playerId] = (updated[playerId] ?? 0) + 1;
    state = updated;
  }

  /// Decrementa 1 gol do jogador (mínimo 0)
  void decrement(String playerId) {
    final current = state[playerId] ?? 0;
    if (current <= 0) return;
    final updated = Map<String, int>.from(state);
    updated[playerId] = current - 1;
    if (updated[playerId] == 0) updated.remove(playerId);
    state = updated;
  }

  /// Limpa todas as contagens
  void clear() => state = {};
}

class MatchDetailScreen extends ConsumerWidget {
  /// ID da partida a ser exibida
  final String matchId;

  const MatchDetailScreen({super.key, required this.matchId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Lê a distribuição de times (preenchida na tela de montagem)
    final teamDistribution = ref.watch(teamDistributionProvider);
    final goalCounts = ref.watch(goalCountProvider);

    // Coleta todos os jogadores escalados
    final allPlayers = <PlayerModel>[];
    for (final players in teamDistribution.values) {
      allPlayers.addAll(players);
    }

    // Separa jogadores de linha e goleiros
    final linePlayers = allPlayers
        .where((p) => p.position.toLowerCase() != 'goleiro')
        .toList();
    final goalkeepers = allPlayers
        .where((p) => p.position.toLowerCase() == 'goleiro')
        .toList();

    // Total de gols na partida
    final totalGoals = goalCounts.values.fold(0, (sum, v) => sum + v);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Partida em Andamento'),
        actions: [
          // Botão para montar/remontar times
          IconButton(
            icon: const Icon(Icons.groups),
            tooltip: 'Montar Times',
            onPressed: () => context.push('/matches/$matchId/teams'),
          ),
        ],
      ),
      body: allPlayers.isEmpty
          ? _buildEmptyState(context)
          : _buildPlayersList(
              context, ref, teamDistribution, goalCounts, totalGoals),
      bottomNavigationBar: allPlayers.isEmpty
          ? null
          : _buildBottomBar(
              context, ref, linePlayers, goalkeepers, goalCounts, totalGoals),
    );
  }

  /// Estado vazio — nenhum time montado ainda
  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.groups, size: 64,
              color: Colors.grey.withValues(alpha: 0.3)),
          const SizedBox(height: 16),
          Text('Nenhum time montado',
              style: Theme.of(context)
                  .textTheme.bodyLarge?.copyWith(color: Colors.grey)),
          const SizedBox(height: 8),
          const Text(
            'Monte os times primeiro para\nregistrar os gols da pelada.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () => context.push('/matches/$matchId/teams'),
            icon: const Icon(Icons.groups),
            label: const Text('Montar Times'),
          ),
        ],
      ),
    );
  }

  /// Lista principal de jogadores agrupados por time com contadores de gols.
  Widget _buildPlayersList(
    BuildContext context,
    WidgetRef ref,
    Map<int, List<PlayerModel>> teamDistribution,
    Map<String, int> goalCounts,
    int totalGoals,
  ) {
    return Column(
      children: [
        // Cabeçalho com total de gols
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
          decoration: const BoxDecoration(color: AppTheme.primaryBlack),
          child: Column(
            children: [
              Text('Total de Gols: $totalGoals',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: Colors.white, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text('Use os botões + e - para contar os gols',
                  style: Theme.of(context)
                      .textTheme.bodySmall?.copyWith(color: Colors.white70)),
            ],
          ),
        ),
        // Lista scrollável de jogadores por time
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: teamDistribution.length,
            itemBuilder: (context, teamIndex) {
              final players = teamDistribution[teamIndex] ?? [];
              if (players.isEmpty) return const SizedBox.shrink();
              final teamColor = AppTheme.getTeamColor(teamIndex);
              final teamName = AppConstants.teamColors[teamIndex];

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Cabeçalho do time
                  Container(
                    margin: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 4),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: teamColor.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                          color: teamColor.withValues(alpha: 0.5)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 12, height: 12,
                          decoration: BoxDecoration(
                              color: teamColor, shape: BoxShape.circle),
                        ),
                        const SizedBox(width: 8),
                        Text('Time $teamName',
                            style: TextStyle(color: teamColor,
                                fontWeight: FontWeight.bold, fontSize: 14)),
                      ],
                    ),
                  ),
                  // Jogadores do time — um abaixo do outro
                  ...players.map((player) {
                    final isGk = player.position.toLowerCase() == 'goleiro';
                    final goals = goalCounts[player.id] ?? 0;
                    return _PlayerGoalRow(
                      player: player,
                      goals: goals,
                      isGoalkeeper: isGk,
                      teamColor: teamColor,
                      onIncrement: isGk ? null
                          : () => ref.read(goalCountProvider.notifier)
                              .increment(player.id),
                      onDecrement: isGk ? null
                          : () => ref.read(goalCountProvider.notifier)
                              .decrement(player.id),
                    );
                  }),
                  const SizedBox(height: 8),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  /// Barra inferior com botões "Times" e "Encerrar Pelada"
  Widget _buildBottomBar(
    BuildContext context,
    WidgetRef ref,
    List<PlayerModel> linePlayers,
    List<PlayerModel> goalkeepers,
    Map<String, int> goalCounts,
    int totalGoals,
  ) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      decoration: BoxDecoration(
        color: AppTheme.surfaceDark,
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.3),
              blurRadius: 10, offset: const Offset(0, -2)),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => context.push('/matches/$matchId/teams'),
              icon: const Icon(Icons.groups),
              label: const Text('Times'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                side: const BorderSide(color: AppTheme.gold)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: ElevatedButton.icon(
              onPressed: () => _showFinishBottomSheet(
                  context, ref, linePlayers, goalkeepers, goalCounts),
              icon: const Icon(Icons.flag),
              label: const Text('Encerrar Pelada'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14)),
            ),
          ),
        ],
      ),
    );
  }

  /// Abre o BottomSheet de encerramento da pelada
  void _showFinishBottomSheet(
    BuildContext context,
    WidgetRef ref,
    List<PlayerModel> linePlayers,
    List<PlayerModel> goalkeepers,
    Map<String, int> goalCounts,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surfaceDark,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => _FinishMatchSheet(
        matchId: matchId,
        linePlayers: linePlayers,
        goalkeepers: goalkeepers,
        goalCounts: goalCounts,
      ),
    );
  }
}

// ============================================================
// WIDGETS AUXILIARES
// ============================================================

/// Linha de jogador com avatar, nome e botões de gol (+/-).
/// Goleiros aparecem sem os botões de contagem.
class _PlayerGoalRow extends StatelessWidget {
  final PlayerModel player;
  final int goals;
  final bool isGoalkeeper;
  final Color teamColor;
  final VoidCallback? onIncrement;
  final VoidCallback? onDecrement;

  const _PlayerGoalRow({
    required this.player,
    required this.goals,
    required this.isGoalkeeper,
    required this.teamColor,
    this.onIncrement,
    this.onDecrement,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.cardDark,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: goals > 0
              ? AppTheme.gold.withValues(alpha: 0.4) : Colors.transparent),
      ),
      child: Row(
        children: [
          // Avatar pequeno do jogador
          CartoonPlayerAvatar(
            player: player, size: 44,
            showName: false, teamColor: teamColor),
          const SizedBox(width: 12),
          // Nome + posição
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(player.nickname,
                    style: const TextStyle(color: Colors.white,
                        fontWeight: FontWeight.bold, fontSize: 15)),
                Text(isGoalkeeper ? 'Goleiro' : player.position,
                    style: TextStyle(
                        color: isGoalkeeper ? Colors.blueAccent : Colors.grey,
                        fontSize: 12)),
              ],
            ),
          ),
          // Contador de gols (só para jogadores de linha)
          if (!isGoalkeeper) ...[
            IconButton(
              onPressed: goals > 0 ? onDecrement : null,
              icon: Icon(Icons.remove_circle_outline,
                  color: goals > 0 ? Colors.redAccent : Colors.grey[700]),
              iconSize: 28, padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 36, minHeight: 36)),
            Container(
              width: 40, alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
              decoration: BoxDecoration(
                color: goals > 0
                    ? AppTheme.gold.withValues(alpha: 0.15)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(8)),
              child: Text('$goals',
                  style: TextStyle(
                      color: goals > 0 ? AppTheme.gold : Colors.grey,
                      fontWeight: FontWeight.bold, fontSize: 18)),
            ),
            IconButton(
              onPressed: onIncrement,
              icon: const Icon(Icons.add_circle, color: AppTheme.gold),
              iconSize: 28, padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 36, minHeight: 36)),
          ] else ...[
            // Goleiro — badge visual
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.blueAccent.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8)),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.sports_handball, color: Colors.blueAccent, size: 16),
                  SizedBox(width: 4),
                  Text('GK', style: TextStyle(color: Colors.blueAccent,
                      fontWeight: FontWeight.bold, fontSize: 12)),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// BottomSheet com steps para finalizar a pelada.
class _FinishMatchSheet extends ConsumerStatefulWidget {
  final String matchId;
  final List<PlayerModel> linePlayers;
  final List<PlayerModel> goalkeepers;
  final Map<String, int> goalCounts;

  const _FinishMatchSheet({
    required this.matchId,
    required this.linePlayers,
    required this.goalkeepers,
    required this.goalCounts,
  });

  @override
  ConsumerState<_FinishMatchSheet> createState() => _FinishMatchSheetState();
}

class _FinishMatchSheetState extends ConsumerState<_FinishMatchSheet> {
  /// Passo atual: 0=resumo gols, 1=goleiro, 2=bola murcha, 3=confirmar
  int _step = 0;
  PlayerModel? _selectedGoalkeeper;
  PlayerModel? _selectedBolaMurcha;
  bool _saving = false;

  /// Retorna TODOS os jogadores com 3+ gols (artilheiros da noite).
  /// Ordenados por número de gols (decrescente).
  List<PlayerModel> get _topScorers {
    if (widget.goalCounts.isEmpty) return [];
    final result = <PlayerModel>[];
    for (final entry in widget.goalCounts.entries) {
      if (entry.value >= 3) {
        final player = widget.linePlayers.cast<PlayerModel?>().firstWhere(
            (p) => p?.id == entry.key, orElse: () => null);
        if (player != null) result.add(player);
      }
    }
    // Ordena por gols decrescente
    result.sort((a, b) =>
        (widget.goalCounts[b.id] ?? 0).compareTo(widget.goalCounts[a.id] ?? 0));
    return result;
  }

  List<PlayerModel> get _allPlayers =>
      [...widget.linePlayers, ...widget.goalkeepers];

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.75,
      maxChildSize: 0.92,
      minChildSize: 0.5,
      expand: false,
      builder: (context, scrollController) {
        return Column(
          children: [
            // Handle de arraste
            Container(
              margin: const EdgeInsets.only(top: 12, bottom: 8),
              width: 40, height: 4,
              decoration: BoxDecoration(
                  color: Colors.grey[600],
                  borderRadius: BorderRadius.circular(2)),
            ),
            _buildStepIndicator(),
            const Divider(height: 1),
            Expanded(
              child: SingleChildScrollView(
                controller: scrollController,
                padding: const EdgeInsets.all(20),
                child: _buildStepContent(),
              ),
            ),
            _buildNavigationButtons(),
          ],
        );
      },
    );
  }

  /// Indicador visual dos 4 steps
  Widget _buildStepIndicator() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      child: Row(
        children: List.generate(4, (i) {
          final isActive = i == _step;
          final isDone = i < _step;
          return Expanded(
            child: Row(
              children: [
                Container(
                  width: 28, height: 28,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isDone ? AppTheme.gold
                        : isActive ? AppTheme.gold.withValues(alpha: 0.3)
                        : Colors.grey[800],
                    border: Border.all(
                        color: isActive ? AppTheme.gold : Colors.transparent,
                        width: 2),
                  ),
                  child: Center(
                    child: isDone
                        ? const Icon(Icons.check, size: 16, color: Colors.black)
                        : Text('${i + 1}', style: TextStyle(
                            color: isActive ? AppTheme.gold : Colors.grey,
                            fontSize: 12, fontWeight: FontWeight.bold)),
                  ),
                ),
                if (i < 3)
                  Expanded(
                    child: Container(height: 2,
                        color: i < _step ? AppTheme.gold : Colors.grey[800]),
                  ),
              ],
            ),
          );
        }),
      ),
    );
  }

  Widget _buildStepContent() {
    switch (_step) {
      case 0: return _buildGoalsSummaryStep();
      case 1: return _buildGoalkeeperStep();
      case 2: return _buildBolaMurchaStep();
      case 3: return _buildConfirmStep();
      default: return const SizedBox.shrink();
    }
  }

  /// Step 0: Resumo dos gols + artilheiros automáticos (todos com 3+ gols)
  Widget _buildGoalsSummaryStep() {
    final scorers = widget.goalCounts.entries
        .where((e) => e.value > 0).toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final topScorers = _topScorers;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Resumo dos Gols', style: TextStyle(fontSize: 22,
            fontWeight: FontWeight.bold, color: Colors.white)),
        const SizedBox(height: 16),
        // Artilheiros (todos com 3+ gols)
        if (topScorers.isNotEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [
                AppTheme.gold.withValues(alpha: 0.2),
                AppTheme.gold.withValues(alpha: 0.05)]),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.gold.withValues(alpha: 0.5))),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Icon(Icons.emoji_events, color: AppTheme.gold, size: 28),
                  const SizedBox(width: 8),
                  Text(
                    topScorers.length == 1
                        ? 'Artilheiro da Noite!'
                        : 'Artilheiros da Noite!',
                    style: const TextStyle(color: AppTheme.gold,
                        fontWeight: FontWeight.bold, fontSize: 16)),
                ]),
                const SizedBox(height: 12),
                // Lista cada artilheiro
                ...topScorers.map((scorer) {
                  final goals = widget.goalCounts[scorer.id] ?? 0;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(children: [
                      CartoonPlayerAvatar(
                          player: scorer, size: 40, showName: false),
                      const SizedBox(width: 10),
                      Expanded(child: Text(scorer.nickname,
                          style: const TextStyle(color: Colors.white,
                              fontWeight: FontWeight.bold, fontSize: 14))),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                            color: AppTheme.gold.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(8)),
                        child: Text('$goals gols',
                            style: const TextStyle(color: AppTheme.gold,
                                fontWeight: FontWeight.bold, fontSize: 13)),
                      ),
                    ]),
                  );
                }),
              ],
            ),
          )
        else
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.grey[900],
                borderRadius: BorderRadius.circular(16)),
            child: const Row(children: [
              Icon(Icons.info_outline, color: Colors.grey),
              SizedBox(width: 12),
              Expanded(child: Text(
                  'Nenhum artilheiro nesta pelada\n(mínimo de 3 gols necessários)',
                  style: TextStyle(color: Colors.grey, fontSize: 13))),
            ]),
          ),
        const SizedBox(height: 16),
        // Lista completa de goleadores
        if (scorers.isEmpty)
          const Center(child: Padding(
            padding: EdgeInsets.all(20),
            child: Text('Nenhum gol registrado nesta pelada.',
                style: TextStyle(color: Colors.grey))))
        else
          ...scorers.map((entry) {
            final player = widget.linePlayers.cast<PlayerModel?>().firstWhere(
                (p) => p?.id == entry.key, orElse: () => null);
            if (player == null) return const SizedBox.shrink();
            final isTopScorer = entry.value >= 3;
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                  color: AppTheme.cardDark,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: isTopScorer
                      ? AppTheme.gold.withValues(alpha: 0.4)
                      : Colors.transparent)),
              child: Row(children: [
                CartoonPlayerAvatar(player: player, size: 36, showName: false),
                const SizedBox(width: 10),
                Expanded(child: Text(player.nickname, style: TextStyle(
                    color: isTopScorer ? AppTheme.gold : Colors.white,
                    fontWeight: FontWeight.w600))),
                if (isTopScorer)
                  const Padding(
                    padding: EdgeInsets.only(right: 6),
                    child: Icon(Icons.emoji_events,
                        color: AppTheme.gold, size: 18)),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                      color: AppTheme.gold.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8)),
                  child: Text('${entry.value} gol${entry.value > 1 ? 's' : ''}',
                      style: const TextStyle(color: AppTheme.gold,
                          fontWeight: FontWeight.bold)),
                ),
              ]),
            );
          }),
      ],
    );
  }

  /// Step 1: Seleção do melhor goleiro
  Widget _buildGoalkeeperStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(children: [
          Icon(Icons.sports_handball, color: Colors.blueAccent, size: 28),
          SizedBox(width: 8),
          Text('Melhor Goleiro', style: TextStyle(fontSize: 22,
              fontWeight: FontWeight.bold, color: Colors.white)),
        ]),
        const SizedBox(height: 8),
        const Text('Quem foi o melhor goleiro desta pelada?',
            style: TextStyle(color: Colors.grey)),
        const SizedBox(height: 20),
        if (widget.goalkeepers.isEmpty)
          Container(
            width: double.infinity, padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: Colors.grey[900],
                borderRadius: BorderRadius.circular(16)),
            child: const Text(
                'Nenhum goleiro cadastrado nesta pelada.\nPule este passo.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey)))
        else
          ...widget.goalkeepers.map((gk) => _SelectablePlayerTile(
            player: gk,
            isSelected: _selectedGoalkeeper?.id == gk.id,
            accentColor: Colors.blueAccent,
            onTap: () => setState(() => _selectedGoalkeeper = gk))),
      ],
    );
  }

  /// Step 2: Seleção do bola murcha
  Widget _buildBolaMurchaStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(children: [
          Icon(Icons.sentiment_very_dissatisfied,
              color: Colors.redAccent, size: 28),
          SizedBox(width: 8),
          Text('Bola Murcha', style: TextStyle(fontSize: 22,
              fontWeight: FontWeight.bold, color: Colors.white)),
        ]),
        const SizedBox(height: 8),
        const Text('Quem foi o bola murcha desta pelada?',
            style: TextStyle(color: Colors.grey)),
        const SizedBox(height: 20),
        ..._allPlayers.map((player) => _SelectablePlayerTile(
          player: player,
          isSelected: _selectedBolaMurcha?.id == player.id,
          accentColor: Colors.redAccent,
          onTap: () => setState(() => _selectedBolaMurcha = player))),
      ],
    );
  }

  /// Step 3: Confirmação final — lista todos os artilheiros
  Widget _buildConfirmStep() {
    final topScorers = _topScorers;
    // Monta texto dos artilheiros
    final artilheirosText = topScorers.isEmpty
        ? 'Nenhum (menos de 3 gols)'
        : topScorers.map((s) =>
            '${s.nickname} (${widget.goalCounts[s.id] ?? 0} gols)').join('\n');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Center(child: Icon(Icons.emoji_events,
            color: AppTheme.gold, size: 48)),
        const SizedBox(height: 12),
        const Center(child: Text('Confirmar Premiações', style: TextStyle(
            fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white))),
        const SizedBox(height: 24),
        _ConfirmRow(
            emoji: '⚽',
            title: topScorers.length > 1
                ? 'Artilheiros (${topScorers.length})'
                : 'Artilheiro',
            value: artilheirosText,
            color: AppTheme.gold),
        const SizedBox(height: 12),
        _ConfirmRow(emoji: '🧤', title: 'Melhor Goleiro',
            value: _selectedGoalkeeper?.nickname ?? 'Não selecionado',
            color: Colors.blueAccent),
        const SizedBox(height: 12),
        _ConfirmRow(emoji: '😢', title: 'Bola Murcha',
            value: _selectedBolaMurcha?.nickname ?? 'Não selecionado',
            color: Colors.redAccent),
      ],
    );
  }

  /// Botões de navegação (Voltar / Próximo / Confirmar)
  Widget _buildNavigationButtons() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      decoration: BoxDecoration(
        color: AppTheme.surfaceDark,
        border: Border(top: BorderSide(color: Colors.grey[800]!))),
      child: Row(
        children: [
          if (_step > 0) ...[
            Expanded(child: OutlinedButton(
              onPressed: () => setState(() => _step--),
              style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  side: BorderSide(color: Colors.grey[600]!)),
              child: const Text('Voltar'))),
            const SizedBox(width: 12),
          ],
          Expanded(
            flex: 2,
            child: _step < 3
                ? ElevatedButton(
                    onPressed: () => setState(() => _step++),
                    style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.gold,
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(vertical: 14)),
                    child: const Text('Próximo',
                        style: TextStyle(fontWeight: FontWeight.bold)))
                : ElevatedButton.icon(
                    onPressed: _saving ? null : _confirmAndSave,
                    icon: _saving
                        ? const SizedBox(width: 18, height: 18,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.black))
                        : const Icon(Icons.check),
                    label: Text(_saving ? 'Salvando...' : 'Encerrar Pelada',
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.redAccent,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14))),
          ),
        ],
      ),
    );
  }

  /// Salva times, gols e premiações no Supabase, finaliza a partida.
  Future<void> _confirmAndSave() async {
    setState(() => _saving = true);
    try {
      const uuid = Uuid();

      // Acessa repositórios e providers
      final teamDistribution = ref.read(teamDistributionProvider);
      final matchRepo = ref.read(matchRepositoryProvider);
      final awardRepo = ref.read(awardRepositoryProvider);
      final goalsNotifier =
          ref.read(matchGoalsProvider(widget.matchId).notifier);

      // 0. Limpa dados de tentativas anteriores (evita duplicatas)
      await awardRepo.deleteAwardsByMatch(widget.matchId);
      await matchRepo.deleteGoalsByMatch(widget.matchId);
      await matchRepo.deleteTeamsByMatch(widget.matchId);

      // 1. Salva os times no Supabase e obtém mapa playerId → teamId
      final playerTeamMap = await matchRepo.saveTeams(
        widget.matchId, teamDistribution);

      // 2. Salva cada gol individualmente na tabela goals
      for (final entry in widget.goalCounts.entries) {
        final teamId = playerTeamMap[entry.key];
        if (teamId == null) continue; // jogador sem time (segurança)
        for (int i = 0; i < entry.value; i++) {
          await goalsNotifier.addGoal(
            playerId: entry.key,
            teamId: teamId,
            gameNumber: 1,
          );
        }
      }

      // 3. Salva premiações na tabela awards
      // Artilheiros automáticos — todos com ≥3 gols recebem o prêmio
      final topScorers = _topScorers;
      for (final scorer in topScorers) {
        final goals = widget.goalCounts[scorer.id] ?? 0;
        await awardRepo.createAward(AwardModel(
          id: uuid.v4(), matchId: widget.matchId,
          playerId: scorer.id, type: AwardType.topScorer,
          notes: '$goals gols na noite',
          createdAt: DateTime.now()));
      }

      // Melhor goleiro
      if (_selectedGoalkeeper != null) {
        await awardRepo.createAward(AwardModel(
          id: uuid.v4(), matchId: widget.matchId,
          playerId: _selectedGoalkeeper!.id,
          type: AwardType.bestGoalkeeper,
          createdAt: DateTime.now()));
      }

      // Bola murcha
      if (_selectedBolaMurcha != null) {
        await awardRepo.createAward(AwardModel(
          id: uuid.v4(), matchId: widget.matchId,
          playerId: _selectedBolaMurcha!.id,
          type: AwardType.bolaMurcha,
          createdAt: DateTime.now()));
      }

      // 3. Atualiza status da partida para "finished"
      await ref.read(matchesProvider.notifier)
          .updateStatus(widget.matchId, MatchStatus.finished);

      // 4. Limpa o contador de gols local
      ref.read(goalCountProvider.notifier).clear();

      if (mounted) {
        // Monta lista de premiados para a tela de celebração
        final awardDataList = <AwardData>[];

        // Artilheiros — todos com ≥3 gols
        for (final scorer in topScorers) {
          final goals = widget.goalCounts[scorer.id] ?? 0;
          awardDataList.add(AwardData(
            type: AwardType.topScorer,
            player: scorer,
            extraInfo: '$goals gols na noite',
          ));
        }

        // Melhor goleiro
        if (_selectedGoalkeeper != null) {
          awardDataList.add(AwardData(
            type: AwardType.bestGoalkeeper,
            player: _selectedGoalkeeper!,
          ));
        }

        // Bola murcha
        if (_selectedBolaMurcha != null) {
          awardDataList.add(AwardData(
            type: AwardType.bolaMurcha,
            player: _selectedBolaMurcha!,
          ));
        }

        // Captura referência ao GoRouter ANTES de fechar o BottomSheet
        // Após Navigator.pop, o context do BottomSheet fica inválido
        final router = GoRouter.of(context);

        // Fecha o BottomSheet
        Navigator.pop(context);

        // Navega para a tela de celebração com os banners
        // Usa a referência salva do router (context já está desativado)
        if (awardDataList.isNotEmpty) {
          router.pushReplacement(
            '/matches/${widget.matchId}/celebration',
            extra: awardDataList,
          );
        } else {
          // Se não houve nenhum premiado, volta para a lista
          router.go('/matches');
        }
      }
    } catch (e) {
      setState(() => _saving = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Erro ao salvar: $e'),
          backgroundColor: Colors.red));
      }
    }
  }
}

/// Tile selecionável de jogador — usado nos steps de goleiro e bola murcha.
class _SelectablePlayerTile extends StatelessWidget {
  final PlayerModel player;
  final bool isSelected;
  final Color accentColor;
  final VoidCallback onTap;

  const _SelectablePlayerTile({
    required this.player,
    required this.isSelected,
    required this.accentColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? accentColor.withValues(alpha: 0.15) : AppTheme.cardDark,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color: isSelected ? accentColor : Colors.transparent, width: 2)),
        child: Row(children: [
          CartoonPlayerAvatar(player: player, size: 44, showName: false),
          const SizedBox(width: 12),
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(player.nickname, style: TextStyle(
                  color: isSelected ? accentColor : Colors.white,
                  fontWeight: FontWeight.bold, fontSize: 15)),
              Text(player.position,
                  style: const TextStyle(color: Colors.grey, fontSize: 12)),
            ])),
          if (isSelected)
            Icon(Icons.check_circle, color: accentColor, size: 28),
        ]),
      ),
    );
  }
}

/// Linha de resumo no step de confirmação.
class _ConfirmRow extends StatelessWidget {
  final String emoji;
  final String title;
  final String value;
  final Color color;

  const _ConfirmRow({
    required this.emoji,
    required this.title,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3))),
      child: Row(children: [
        Text(emoji, style: const TextStyle(fontSize: 28)),
        const SizedBox(width: 12),
        Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: TextStyle(color: color,
                fontWeight: FontWeight.bold, fontSize: 14)),
            Text(value, style: const TextStyle(
                color: Colors.white, fontSize: 15)),
          ])),
      ]),
    );
  }
}
