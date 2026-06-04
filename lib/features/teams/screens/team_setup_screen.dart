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
import 'package:pelada_dos_amigos_cristaos/features/players/providers/players_mock.dart';
import 'package:pelada_dos_amigos_cristaos/features/match/providers/match_provider.dart';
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

/// Provider que guarda os IDs dos jogadores presentes na pelada da noite.
/// Usado para filtrar quem realmente veio antes de montar os times.
/// Inicialmente todos os jogadores ativos estão marcados como presentes
/// para facilitar o uso (o usuário desmarca quem não veio).
final matchAttendanceProvider = StateProvider<Set<String>>((ref) => {});

/// Provider que controla se a seleção de presença já foi confirmada.
/// Enquanto não confirmada, exibe a tela de checkboxes ao invés do Drag & Drop.
final attendanceConfirmedProvider = StateProvider<bool>((ref) => false);

class TeamDistributionNotifier
    extends StateNotifier<Map<int, List<PlayerModel>>> {
  TeamDistributionNotifier()
      : super({0: [], 1: [], 2: [], 3: []});

  /// Inicializa o mapa de times com a quantidade correta de entradas vazias.
  void initialize(int teamCount) {
    final map = <int, List<PlayerModel>>{};
    for (int i = 0; i < teamCount; i++) {
      map[i] = [];
    }
    state = map;
  }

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

  /// Limpa todos os times. Se [teamCount] for informado, recria o mapa
  /// com a quantidade correta de times.
  void clearAll({int? teamCount}) {
    if (teamCount != null) {
      initialize(teamCount);
    } else {
      state = {0: [], 1: [], 2: [], 3: []};
    }
  }

  /// Distribui jogadores aleatoriamente entre os times.
  /// Preserva jogadores já escalados manualmente.
  /// Retorna a lista de jogadores que foram distribuídos.
  List<PlayerModel> randomizePlayers(List<PlayerModel> availablePlayers) {
    if (availablePlayers.isEmpty) return [];

    final shuffled = List<PlayerModel>.from(availablePlayers)..shuffle();
    final updated = Map<int, List<PlayerModel>>.from(state);

    // Distribui em round-robin para manter os times balanceados
    final teamCount = state.length;
    for (int i = 0; i < shuffled.length; i++) {
      final teamIndex = i % teamCount;
      updated[teamIndex] = [...updated[teamIndex]!, shuffled[i]];
    }

    state = updated;
    return shuffled;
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

  /// Remove múltiplos jogadores da lista de disponíveis.
  void removeAll(List<PlayerModel> playersToRemove) {
    final idsToRemove = playersToRemove.map((p) => p.id).toSet();
    state = state.where((p) => !idsToRemove.contains(p.id)).toList();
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
    final attendanceConfirmed = ref.watch(attendanceConfirmedProvider);

    // Carrega a partida para obter a quantidade de times
    final matchAsync = ref.watch(matchesProvider);
    final match = matchAsync.when(
      data: (matches) => matches.where((m) => m.id == widget.matchId).firstOrNull,
      loading: () => null,
      error: (e, st) => null,
    );
    final teamCount = match?.teamCount ?? 4;

    return Scaffold(
      appBar: AppBar(
        title: attendanceConfirmed
            ? const Text('Montar Times')
            : const Text('Quem veio hoje?'),
        actions: [
          if (attendanceConfirmed) ...[
            // Botão para editar a lista de presença
            IconButton(
              icon: const Icon(Icons.people_alt, color: AppTheme.gold),
              tooltip: 'Editar presença',
              onPressed: () {
                ref
                    .read(attendanceConfirmedProvider.notifier)
                    .state = false;
              },
            ),
            // Botão para randomizar times
            IconButton(
              icon: const Icon(Icons.shuffle, color: AppTheme.gold),
              tooltip: 'Randomizar times',
              onPressed: () => _randomizeTeams(context, ref),
            ),
            // Botão para limpar todos os times
            IconButton(
              icon: const Icon(Icons.refresh),
              tooltip: 'Limpar times',
              onPressed: () {
                ref.read(teamDistributionProvider.notifier).clearAll(
                      teamCount: teamCount,
                    );
                // Recarrega jogadores disponíveis (apenas os presentes)
                final rawPlayers = playersAsync.valueOrNull ?? [];
                final players = rawPlayers.isEmpty ? mockPlayers : rawPlayers;
                final presentIds = ref.read(matchAttendanceProvider);
                final presentPlayers = players
                    .where((p) => presentIds.contains(p.id))
                    .toList();
                ref
                    .read(availablePlayersProvider.notifier)
                    .initialize(presentPlayers);
              },
            ),
            // Botão para confirmar e iniciar a partida
            IconButton(
              icon: const Icon(Icons.check, color: AppTheme.gold),
              tooltip: 'Confirmar times',
              onPressed: () => _confirmTeams(context, teamDistribution),
            ),
          ],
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
          // Fallback para dados mock quando o Supabase não está configurado
          final allPlayers = players.isEmpty ? mockPlayers : players;

          // Inicializa os jogadores disponíveis apenas uma vez
          if (!_initialized) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              // Marca todos como presentes por padrão (facilita o uso)
              ref.read(matchAttendanceProvider.notifier).state =
                  allPlayers.map((p) => p.id).toSet();
              // Inicializa disponíveis com TODOS (até confirmar a presença)
              ref
                  .read(availablePlayersProvider.notifier)
                  .initialize(allPlayers);
              _initialized = true;
            });
          }

          // Fase 1: seleção de presença
          if (!attendanceConfirmed) {
            return _buildAttendanceSelection(context, ref, allPlayers, teamCount);
          }

          // Fase 2: montagem de times
          return _buildContent(
            context,
            availablePlayers,
            teamDistribution,
            teamCount,
          );
        },
      ),
    );
  }

  /// Tela de seleção de presença: exibe todos os jogadores ativos
  /// com checkbox para marcar quem realmente veio à pelada.
  /// Facilita o uso: todos começam marcados, o usuário desmarca quem faltou.
  Widget _buildAttendanceSelection(
    BuildContext context,
    WidgetRef ref,
    List<PlayerModel> players,
    int teamCount,
  ) {
    final presentIds = ref.watch(matchAttendanceProvider);
    final presentCount = presentIds.length;

    return Column(
      children: [
        // Header com contador de presentes
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: AppTheme.cardDark,
            border: Border(
              bottom: BorderSide(
                color: AppTheme.gold.withValues(alpha: 0.15),
              ),
            ),
          ),
          child: Row(
            children: [
              Icon(
                Icons.people_alt,
                color: AppTheme.gold.withValues(alpha: 0.8),
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                '$presentCount de ${players.length} jogadores presentes',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppTheme.gold.withValues(alpha: 0.9),
                      fontWeight: FontWeight.w600,
                    ),
              ),
              const Spacer(),
              // Botão para marcar todos
              TextButton(
                onPressed: () {
                  ref.read(matchAttendanceProvider.notifier).state =
                      players.map((p) => p.id).toSet();
                },
                child: const Text('Marcar todos'),
              ),
              // Botão para desmarcar todos
              TextButton(
                onPressed: () {
                  ref.read(matchAttendanceProvider.notifier).state = {};
                },
                child: const Text('Desmarcar todos'),
              ),
            ],
          ),
        ),

        // Grid de jogadores com checkbox
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.all(12),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 0.75,
            ),
            itemCount: players.length,
            itemBuilder: (context, index) {
              final player = players[index];
              final isPresent = presentIds.contains(player.id);

              return GestureDetector(
                onTap: () {
                  final current = Set<String>.from(presentIds);
                  if (isPresent) {
                    current.remove(player.id);
                  } else {
                    current.add(player.id);
                  }
                  ref.read(matchAttendanceProvider.notifier).state = current;
                },
                child: Container(
                  decoration: BoxDecoration(
                    color: isPresent
                        ? AppTheme.cardDark
                        : AppTheme.cardDark.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isPresent
                          ? AppTheme.gold.withValues(alpha: 0.4)
                          : Colors.grey.withValues(alpha: 0.2),
                      width: isPresent ? 2 : 1,
                    ),
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Avatar do jogador
                      Padding(
                        padding: const EdgeInsets.all(8),
                        child: Opacity(
                          opacity: isPresent ? 1.0 : 0.4,
                          child: CartoonPlayerAvatar(
                            player: player,
                            size: 70,
                            showName: true,
                          ),
                        ),
                      ),
                      // Checkbox overlay no topo direito
                      Positioned(
                        top: 6,
                        right: 6,
                        child: Container(
                          decoration: BoxDecoration(
                            color: isPresent
                                ? AppTheme.gold
                                : Colors.grey.withValues(alpha: 0.6),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.black,
                              width: 1.5,
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: Icon(
                              isPresent ? Icons.check : Icons.close,
                              size: 14,
                              color: isPresent
                                  ? Colors.black
                                  : Colors.white70,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),

        // Botão de confirmar presença
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.cardDark,
            border: Border(
              top: BorderSide(
                color: AppTheme.gold.withValues(alpha: 0.15),
              ),
            ),
          ),
          child: SafeArea(
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: presentCount >= teamCount
                    ? () => _confirmAttendance(ref, players, teamCount)
                    : null,
                child: Text(
                  presentCount >= teamCount
                      ? 'Confirmar presença ($presentCount)'
                      : 'Selecione pelo menos $teamCount jogadores',
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// Confirma a seleção de presença e inicializa a fase de montagem de times.
  /// Filtra os jogadores disponíveis para apenas os presentes e reseta os times.
  void _confirmAttendance(
    WidgetRef ref,
    List<PlayerModel> allPlayers,
    int teamCount,
  ) {
    final presentIds = ref.read(matchAttendanceProvider);
    final presentPlayers =
        allPlayers.where((p) => presentIds.contains(p.id)).toList();

    // Reseta os times com a quantidade correta de times
    ref.read(teamDistributionProvider.notifier).clearAll(
          teamCount: teamCount,
        );

    // Inicializa a área de disponíveis apenas com os presentes
    ref.read(availablePlayersProvider.notifier).initialize(presentPlayers);

    // Avança para a fase de montagem de times
    ref.read(attendanceConfirmedProvider.notifier).state = true;
  }

  /// Conteúdo principal: jogadores disponíveis + N times.
  Widget _buildContent(
    BuildContext context,
    List<PlayerModel> available,
    Map<int, List<PlayerModel>> teams,
    int teamCount,
  ) {
    return Column(
      children: [
        // Área de jogadores disponíveis (topo)
        _buildAvailablePlayersArea(context, available),

        const Divider(height: 1),

        // Área dos N times (grade adaptativa)
        Expanded(
          child: _buildTeamsGrid(context, teams, teamCount),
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

  /// Grade adaptativa com os N times.
  /// Cada time é um DragTarget que aceita jogadores arrastados.
  Widget _buildTeamsGrid(
    BuildContext context,
    Map<int, List<PlayerModel>> teams,
    int teamCount,
  ) {
    return GridView.count(
      crossAxisCount: teamCount <= 2 ? 2 : 2,
      padding: const EdgeInsets.all(8),
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      childAspectRatio: teamCount <= 2 ? 1.0 : 0.7,
      children: List.generate(teamCount, (teamIndex) {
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

  /// Randomiza a distribuição dos jogadores disponíveis entre os times.
  /// Jogadores já escalados manualmente permanecem fixos.
  void _randomizeTeams(BuildContext context, WidgetRef ref) {
    final available = ref.read(availablePlayersProvider);
    if (available.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Não há jogadores disponíveis para randomizar!'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final distributed = ref
        .read(teamDistributionProvider.notifier)
        .randomizePlayers(available);

    ref.read(availablePlayersProvider.notifier).removeAll(distributed);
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
        SnackBar(
          content: Text(
              'Todos os ${teams.length} times precisam ter pelo menos 1 jogador!'),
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
                        children: players.asMap().entries.map((entry) {
                          final index = entry.key;
                          final player = entry.value;
                          final isCaptain = index == 0;

                          return GestureDetector(
                            // Toque longo para remover do time
                            onLongPress: () => onPlayerRemoved(player),
                            child: Stack(
                              alignment: Alignment.topRight,
                              children: [
                                CartoonPlayerAvatar(
                                  key: ValueKey(player.id),
                                  player: player,
                                  size: 60,
                                  teamColor: teamColor,
                                  showName: true,
                                ),
                                if (isCaptain)
                                  Container(
                                    padding: const EdgeInsets.all(2),
                                    decoration: BoxDecoration(
                                      color: AppTheme.gold,
                                      shape: BoxShape.circle,
                                      border: Border.all(color: Colors.white, width: 1.5),
                                    ),
                                    child: const Icon(
                                      Icons.star,
                                      size: 12,
                                      color: Colors.black,
                                    ),
                                  ),
                              ],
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
