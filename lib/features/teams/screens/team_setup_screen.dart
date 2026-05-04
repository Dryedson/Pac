/// Tela de montagem de times com Drag & Drop.
/// Permite arrastar os avatares dos jogadores para os 4 times.
/// Os jogadores disponíveis ficam em uma área na parte superior
/// e os times são exibidos em grade abaixo.
///
/// Performance: usa keys explícitas nos widgets para evitar
/// rebuilds desnecessários durante operações de drag & drop.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pelada_dos_amigos_cristaos/app/theme.dart';
import 'package:pelada_dos_amigos_cristaos/features/players/models/player_model.dart';
import 'package:pelada_dos_amigos_cristaos/features/players/providers/player_provider.dart';
import 'package:pelada_dos_amigos_cristaos/shared/constants/app_constants.dart';
import 'package:pelada_dos_amigos_cristaos/shared/widgets/cartoon_avatar.dart';

/// Provider local que mantém a distribuição de jogadores nos times.
/// Mapa: índice do time (0-3) → lista de jogadores.
final teamDistributionProvider =
    StateNotifierProvider<TeamDistributionNotifier, Map<int, List<PlayerModel>>>(
  (ref) => TeamDistributionNotifier(),
);

/// Provider que mantém os jogadores que ainda não foram escalados.
final availablePlayersProvider =
    StateNotifierProvider<AvailablePlayersNotifier, List<PlayerModel>>(
  (ref) => AvailablePlayersNotifier(),
);

class TeamDistributionNotifier
    extends StateNotifier<Map<int, List<PlayerModel>>> {
  TeamDistributionNotifier()
      : super({0: [], 1: [], 2: [], 3: []});

  /// Adiciona um jogador a um time específico.
  void addToTeam(int teamIndex, PlayerModel player) {
    final updated = Map<int, List<PlayerModel>>.from(state);
    updated[teamIndex] = [...updated[teamIndex]!, player];
    state = updated;
  }

  /// Remove um jogador de um time específico.
  void removeFromTeam(int teamIndex, PlayerModel player) {
    final updated = Map<int, List<PlayerModel>>.from(state);
    updated[teamIndex] =
        updated[teamIndex]!.where((p) => p.id != player.id).toList();
    state = updated;
  }

  /// Limpa todos os times.
  void clearAll() {
    state = {0: [], 1: [], 2: [], 3: []};
  }
}

class AvailablePlayersNotifier extends StateNotifier<List<PlayerModel>> {
  AvailablePlayersNotifier() : super([]);

  /// Inicializa com a lista de jogadores ativos.
  void initialize(List<PlayerModel> players) {
    state = players;
  }

  /// Remove um jogador da lista de disponíveis (foi escalado).
  void remove(PlayerModel player) {
    state = state.where((p) => p.id != player.id).toList();
  }

  /// Retorna um jogador para a lista de disponíveis (foi removido do time).
  void addBack(PlayerModel player) {
    state = [...state, player];
  }
}

class TeamSetupScreen extends ConsumerStatefulWidget {
  /// ID da partida para a qual os times estão sendo montados
  final String matchId;

  const TeamSetupScreen({super.key, required this.matchId});

  @override
  ConsumerState<TeamSetupScreen> createState() => _TeamSetupScreenState();
}

class _TeamSetupScreenState extends ConsumerState<TeamSetupScreen> {
  bool _initialized = false;

  @override
  Widget build(BuildContext context) {
    final playersAsync = ref.watch(activePlayersProvider);
    final teamDistribution = ref.watch(teamDistributionProvider);
    final availablePlayers = ref.watch(availablePlayersProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Montar Times'),
        actions: [
          // Botão para limpar todos os times
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Limpar times',
            onPressed: () {
              ref.read(teamDistributionProvider.notifier).clearAll();
              // Recarrega jogadores disponíveis
              final players = playersAsync.valueOrNull ?? [];
              ref.read(availablePlayersProvider.notifier).initialize(players);
            },
          ),
          // Botão para confirmar e iniciar a partida
          IconButton(
            icon: const Icon(Icons.check, color: AppTheme.gold),
            tooltip: 'Confirmar times',
            onPressed: () => _confirmTeams(context, teamDistribution),
          ),
        ],
      ),
      body: playersAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppTheme.gold),
        ),
        error: (error, stack) => Center(
          child: Text('Erro ao carregar jogadores: $error'),
        ),
        data: (players) {
          // Inicializa os jogadores disponíveis apenas uma vez
          if (!_initialized) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              ref
                  .read(availablePlayersProvider.notifier)
                  .initialize(players);
              _initialized = true;
            });
          }

          return _buildContent(
            context,
            availablePlayers,
            teamDistribution,
          );
        },
      ),
    );
  }

  /// Conteúdo principal: jogadores disponíveis + 4 times.
  Widget _buildContent(
    BuildContext context,
    List<PlayerModel> available,
    Map<int, List<PlayerModel>> teams,
  ) {
    return Column(
      children: [
        // Área de jogadores disponíveis (topo)
        _buildAvailablePlayersArea(context, available),

        const Divider(height: 1),

        // Área dos 4 times (grade 2x2)
        Expanded(
          child: _buildTeamsGrid(context, teams),
        ),
      ],
    );
  }

  /// Área horizontal scrollável com os jogadores ainda não escalados.
  /// Cada avatar é um Draggable que pode ser arrastado para um time.
  Widget _buildAvailablePlayersArea(
    BuildContext context,
    List<PlayerModel> available,
  ) {
    return Container(
      height: 160,
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: const BoxDecoration(
        color: AppTheme.surfaceDark,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              'Jogadores Disponíveis (${available.length})',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: AppTheme.gold,
                    fontWeight: FontWeight.bold,
                  ),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: available.isEmpty
                ? const Center(
                    child: Text(
                      'Todos os jogadores foram escalados!',
                      style: TextStyle(color: Colors.grey),
                    ),
                  )
                : ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    itemCount: available.length,
                    itemBuilder: (context, index) {
                      final player = available[index];
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Draggable<PlayerModel>(
                          data: player,
                          // Widget exibido durante o arraste
                          feedback: Material(
                            color: Colors.transparent,
                            child: CartoonPlayerAvatar(
                              player: player,
                              size: 80,
                              showName: false,
                            ),
                          ),
                          // Widget exibido no lugar original durante o arraste
                          childWhenDragging: Opacity(
                            opacity: 0.3,
                            child: CartoonPlayerAvatar(
                              player: player,
                              size: 80,
                            ),
                          ),
                          child: CartoonPlayerAvatar(
                            player: player,
                            size: 80,
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  /// Grade 2x2 com os 4 times.
  /// Cada time é um DragTarget que aceita jogadores arrastados.
  Widget _buildTeamsGrid(
    BuildContext context,
    Map<int, List<PlayerModel>> teams,
  ) {
    return GridView.count(
      crossAxisCount: 2,
      padding: const EdgeInsets.all(8),
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      childAspectRatio: 0.7,
      children: List.generate(4, (teamIndex) {
        return _TeamDropZone(
          teamIndex: teamIndex,
          teamName: AppConstants.teamColors[teamIndex],
          players: teams[teamIndex] ?? [],
          onPlayerDropped: (player) {
            ref.read(teamDistributionProvider.notifier)
                .addToTeam(teamIndex, player);
            ref.read(availablePlayersProvider.notifier).remove(player);
          },
          onPlayerRemoved: (player) {
            ref.read(teamDistributionProvider.notifier)
                .removeFromTeam(teamIndex, player);
            ref.read(availablePlayersProvider.notifier).addBack(player);
          },
        );
      }),
    );
  }

  /// Valida e confirma a montagem dos times.
  void _confirmTeams(
    BuildContext context,
    Map<int, List<PlayerModel>> teams,
  ) {
    // Verifica se todos os times tem jogadores
    final hasEmptyTeam = teams.values.any((players) => players.isEmpty);
    if (hasEmptyTeam) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Todos os times precisam ter pelo menos 1 jogador!'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    // Navega para a tela de partida
    context.go('/matches/${widget.matchId}');
  }
}

/// Widget que representa a zona de drop de um time.
/// Aceita avatares arrastados e exibe os jogadores já escalados.
class _TeamDropZone extends StatelessWidget {
  final int teamIndex;
  final String teamName;
  final List<PlayerModel> players;
  final void Function(PlayerModel) onPlayerDropped;
  final void Function(PlayerModel) onPlayerRemoved;

  const _TeamDropZone({
    required this.teamIndex,
    required this.teamName,
    required this.players,
    required this.onPlayerDropped,
    required this.onPlayerRemoved,
  });

  @override
  Widget build(BuildContext context) {
    final teamColor = AppTheme.getTeamColor(teamIndex);

    return DragTarget<PlayerModel>(
      onWillAcceptWithDetails: (details) => true,
      onAcceptWithDetails: (details) => onPlayerDropped(details.data),
      builder: (context, candidateData, rejectedData) {
        // Destaca visualmente quando um avatar está sendo arrastado sobre o time
        final isHovering = candidateData.isNotEmpty;

        return AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(
            color: isHovering
                ? teamColor.withValues(alpha: 0.3)
                : AppTheme.cardDark,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isHovering ? teamColor : teamColor.withValues(alpha: 0.5),
              width: isHovering ? 3 : 2,
            ),
          ),
          child: Column(
            children: [
              // Cabeçalho do time com nome e cor
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  vertical: 8,
                  horizontal: 12,
                ),
                decoration: BoxDecoration(
                  color: teamColor,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(14),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Time $teamName',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${players.length}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Lista de jogadores escalados no time
              Expanded(
                child: players.isEmpty
                    ? Center(
                        child: Text(
                          'Arraste jogadores\npara cá',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.grey.withValues(alpha: 0.5),
                            fontSize: 12,
                          ),
                        ),
                      )
                    : Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 4,
                        runSpacing: 4,
                        children: players.map((player) {
                          return GestureDetector(
                            // Toque longo para remover do time
                            onLongPress: () => onPlayerRemoved(player),
                            child: CartoonPlayerAvatar(
                              key: ValueKey(player.id),
                              player: player,
                              size: 60,
                              teamColor: teamColor,
                              showName: true,
                            ),
                          );
                        }).toList(),
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}
