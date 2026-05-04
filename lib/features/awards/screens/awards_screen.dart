/// Tela de premiações da noite — Artilheiro, Melhor Goleiro e Bola Murcha.
/// Permite selecionar os jogadores premiados e gerar os banners comemorativos.
/// É acessada ao finalizar uma partida.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pelada_dos_amigos_cristaos/app/theme.dart';
import 'package:pelada_dos_amigos_cristaos/features/players/models/player_model.dart';
import 'package:pelada_dos_amigos_cristaos/features/players/providers/player_provider.dart';
import 'package:pelada_dos_amigos_cristaos/shared/widgets/cartoon_avatar.dart';

/// Providers locais para a seleção de premiados
final selectedTopScorerProvider = StateProvider<PlayerModel?>((ref) => null);
final selectedBestGkProvider = StateProvider<PlayerModel?>((ref) => null);
final selectedBolaMurchaProvider = StateProvider<PlayerModel?>((ref) => null);

class AwardsScreen extends ConsumerWidget {
  /// ID da partida para registrar as premiações
  final String matchId;

  const AwardsScreen({super.key, required this.matchId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playersAsync = ref.watch(playersProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Premiações da Noite'),
        backgroundColor: AppTheme.primaryBlack,
      ),
      body: playersAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppTheme.gold),
        ),
        error: (error, _) => Center(child: Text('Erro: $error')),
        data: (players) => _buildContent(context, ref, players),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    WidgetRef ref,
    List<PlayerModel> players,
  ) {
    final topScorer = ref.watch(selectedTopScorerProvider);
    final bestGk = ref.watch(selectedBestGkProvider);
    final bolaMurcha = ref.watch(selectedBolaMurchaProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Cabeçalho visual
          Icon(
            Icons.emoji_events,
            size: 64,
            color: AppTheme.gold.withValues(alpha: 0.8),
          ),
          const SizedBox(height: 8),
          Text(
            'Selecione os premiados!',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 24),

          // Card: Artilheiro da Noite
          _AwardSelectionCard(
            title: 'Artilheiro da Noite',
            subtitle: 'Quem fez mais gols?',
            icon: Icons.sports_soccer,
            iconColor: AppTheme.gold,
            backgroundColor: const Color(0xFF1A1A2E),
            selectedPlayer: topScorer,
            players: players,
            onPlayerSelected: (player) {
              ref.read(selectedTopScorerProvider.notifier).state = player;
            },
          ),
          const SizedBox(height: 16),

          // Card: Melhor Goleiro
          _AwardSelectionCard(
            title: 'Melhor Goleiro',
            subtitle: 'Quem defendeu mais?',
            icon: Icons.sports_handball,
            iconColor: Colors.blueAccent,
            backgroundColor: const Color(0xFF0D1B2A),
            selectedPlayer: bestGk,
            players: players,
            onPlayerSelected: (player) {
              ref.read(selectedBestGkProvider.notifier).state = player;
            },
          ),
          const SizedBox(height: 16),

          // Card: Bola Murcha
          _AwardSelectionCard(
            title: 'Bola Murcha da Noite',
            subtitle: 'Quem jogou pior?',
            icon: Icons.sentiment_very_dissatisfied,
            iconColor: Colors.redAccent,
            backgroundColor: const Color(0xFF2D1B1B),
            selectedPlayer: bolaMurcha,
            players: players,
            onPlayerSelected: (player) {
              ref.read(selectedBolaMurchaProvider.notifier).state = player;
            },
          ),
          const SizedBox(height: 32),

          // Botão de confirmar premiações
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton.icon(
              onPressed: (topScorer != null ||
                      bestGk != null ||
                      bolaMurcha != null)
                  ? () => _confirmAwards(context, ref)
                  : null,
              icon: const Icon(Icons.emoji_events),
              label: const Text(
                'Confirmar Premiações',
                style: TextStyle(fontSize: 18),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.gold,
                foregroundColor: Colors.black,
                disabledBackgroundColor: Colors.grey[800],
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  /// Confirma as premiações e navega para visualização dos banners.
  void _confirmAwards(BuildContext context, WidgetRef ref) {
    final topScorer = ref.read(selectedTopScorerProvider);
    final bestGk = ref.read(selectedBestGkProvider);
    final bolaMurcha = ref.read(selectedBolaMurchaProvider);

    // Exibe preview dos banners em um diálogo
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Premiações Confirmadas!'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (topScorer != null)
              _AwardResultRow(
                emoji: '⚽',
                title: 'Artilheiro',
                playerName: topScorer.nickname,
              ),
            if (bestGk != null)
              _AwardResultRow(
                emoji: '🧤',
                title: 'Melhor Goleiro',
                playerName: bestGk.nickname,
              ),
            if (bolaMurcha != null)
              _AwardResultRow(
                emoji: '😢',
                title: 'Bola Murcha',
                playerName: bolaMurcha.nickname,
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Editar'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              // TODO: Salvar premiações no Supabase e gerar banners
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Premiações salvas com sucesso!'),
                  backgroundColor: AppTheme.gold,
                ),
              );
              context.go('/matches');
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.gold,
              foregroundColor: Colors.black,
            ),
            child: const Text('Salvar'),
          ),
        ],
      ),
    );
  }
}

/// Card para seleção de um jogador premiado.
/// Exibe título, ícone e lista de jogadores para seleção.
class _AwardSelectionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color iconColor;
  final Color backgroundColor;
  final PlayerModel? selectedPlayer;
  final List<PlayerModel> players;
  final void Function(PlayerModel) onPlayerSelected;

  const _AwardSelectionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.iconColor,
    required this.backgroundColor,
    required this.selectedPlayer,
    required this.players,
    required this.onPlayerSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: backgroundColor,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Cabeçalho do card
            Row(
              children: [
                Icon(icon, color: iconColor, size: 32),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: iconColor,
                                ),
                      ),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          color: Colors.grey,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                // Avatar do selecionado (se houver)
                if (selectedPlayer != null)
                  CartoonPlayerAvatar(
                    player: selectedPlayer!,
                    size: 50,
                    showName: false,
                  ),
              ],
            ),
            const SizedBox(height: 12),

            // Lista horizontal de jogadores para selecionar
            SizedBox(
              height: 90,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: players.length,
                itemBuilder: (context, index) {
                  final player = players[index];
                  final isSelected = selectedPlayer?.id == player.id;

                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: GestureDetector(
                      onTap: () => onPlayerSelected(player),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: isSelected
                              ? Border.all(color: iconColor, width: 3)
                              : null,
                          color: isSelected
                              ? iconColor.withValues(alpha: 0.1)
                              : null,
                        ),
                        child: CartoonPlayerAvatar(
                          player: player,
                          size: 55,
                          showName: true,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Linha de resultado de premiação no diálogo de confirmação.
class _AwardResultRow extends StatelessWidget {
  final String emoji;
  final String title;
  final String playerName;

  const _AwardResultRow({
    required this.emoji,
    required this.title,
    required this.playerName,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 24)),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              Text(
                playerName,
                style: const TextStyle(color: Colors.grey),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
