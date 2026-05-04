/// Tela de listagem de jogadores cadastrados.
/// Exibe os avatares cabeção em grid com opções de gestão.
/// Permite adicionar, editar e desativar jogadores.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pelada_dos_amigos_cristaos/app/theme.dart';
import 'package:pelada_dos_amigos_cristaos/features/players/models/player_model.dart';
import 'package:pelada_dos_amigos_cristaos/features/players/providers/player_provider.dart';
import 'package:pelada_dos_amigos_cristaos/shared/widgets/cartoon_avatar.dart';

class PlayersScreen extends ConsumerWidget {
  const PlayersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playersAsync = ref.watch(playersProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Jogadores'),
      ),
      // Botão para adicionar novo jogador
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push('/players/add'),
        child: const Icon(Icons.person_add),
      ),
      body: playersAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppTheme.gold),
        ),
        error: (error, stack) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 64, color: Colors.red),
              const SizedBox(height: 16),
              Text('Erro: $error'),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => ref.invalidate(playersProvider),
                child: const Text('Tentar novamente'),
              ),
            ],
          ),
        ),
        data: (players) {
          if (players.isEmpty) {
            return _buildEmptyState(context);
          }
          return _buildPlayerGrid(context, ref, players);
        },
      ),
    );
  }

  /// Estado vazio — visual mais atrativo com animação sutil
  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Ícone animado de jogadores
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.0, end: 1.0),
              duration: const Duration(milliseconds: 800),
              curve: Curves.elasticOut,
              builder: (context, value, child) {
                return Transform.scale(
                  scale: value,
                  child: child,
                );
              },
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppTheme.cardDark,
                  border: Border.all(
                    color: AppTheme.gold.withValues(alpha: 0.3),
                    width: 2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.gold.withValues(alpha: 0.1),
                      blurRadius: 20,
                      spreadRadius: 5,
                    ),
                  ],
                ),
                child: Icon(
                  Icons.people_outline,
                  size: 64,
                  color: AppTheme.gold.withValues(alpha: 0.7),
                ),
              ),
            ),
            const SizedBox(height: 32),
            Text(
              'Nenhum jogador cadastrado!',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              'Adicione os jogadores da pelada\npara começar a montar os times.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.grey,
                  ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  /// Grid de avatares com animação de entrada escalonada (cascade).
  /// Cada jogador aparece com um pequeno atraso, criando efeito wave.
  Widget _buildPlayerGrid(
    BuildContext context,
    WidgetRef ref,
    List<PlayerModel> players,
  ) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(12),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        alignment: WrapAlignment.center,
        children: List.generate(players.length, (index) {
          final player = players[index];
          return _AnimatedPlayerGridItem(
            index: index,
            player: player,
            // Toque simples → abre tela de edição diretamente
            onTap: () => context.push('/players/edit', extra: player),
            // Toque longo → exibe opções extras (desativar)
            onLongPress: () => _showPlayerOptions(context, ref, player),
          );
        }),
      ),
    );
  }

  /// Exibe um bottom sheet com opções do jogador (editar, desativar, foto).
  void _showPlayerOptions(
    BuildContext context,
    WidgetRef ref,
    PlayerModel player,
  ) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surfaceDark,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Avatar do jogador grande
              CartoonPlayerAvatar(
                player: player,
                size: 100,
                showName: false,
              ),
              const SizedBox(height: 12),
              Text(
                player.name,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              Text(
                '"${player.nickname}" • ${player.position}',
                style: const TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 24),
              // Opções
              // Abre tela de edição — permite alterar foto e dados
              ListTile(
                leading: const Icon(Icons.edit, color: AppTheme.gold),
                title: const Text('Editar Jogador'),
                subtitle: const Text('Alterar foto, nome, apelido e posição'),
                onTap: () {
                  Navigator.pop(context);
                  context.push('/players/edit', extra: player);
                },
              ),
              if (player.isActive)
                ListTile(
                  leading: const Icon(Icons.block, color: Colors.red),
                  title: const Text('Desativar Jogador'),
                  onTap: () {
                    Navigator.pop(context);
                    _confirmDeactivate(context, ref, player);
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  /// Confirmação para desativar jogador.
  void _confirmDeactivate(
    BuildContext context,
    WidgetRef ref,
    PlayerModel player,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Desativar Jogador?'),
        content: Text(
          'O jogador "${player.nickname}" não aparecerá mais para '
          'escalação, mas seus dados históricos serão mantidos.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              ref.read(playersProvider.notifier).deactivatePlayer(player.id);
            },
            child: const Text(
              'Desativar',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }
}

/// Item do grid com animação de entrada escalonada.
/// Cada item surge com fade + slide de baixo, com delay baseado no index.
class _AnimatedPlayerGridItem extends StatefulWidget {
  final int index;
  final PlayerModel player;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  const _AnimatedPlayerGridItem({
    required this.index,
    required this.player,
    required this.onTap,
    this.onLongPress,
  });

  @override
  State<_AnimatedPlayerGridItem> createState() =>
      _AnimatedPlayerGridItemState();
}

class _AnimatedPlayerGridItemState extends State<_AnimatedPlayerGridItem>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entryController;
  late final Animation<double> _fadeIn;
  late final Animation<Offset> _slideUp;

  @override
  void initState() {
    super.initState();

    // Duração da entrada + delay escalonado por posição no grid
    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );

    // Fade: 0 → 1
    _fadeIn = CurvedAnimation(
      parent: _entryController,
      curve: Curves.easeOut,
    );

    // Slide: sobe 30px → posição final
    _slideUp = Tween<Offset>(
      begin: const Offset(0, 30),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _entryController,
      curve: Curves.easeOutCubic,
    ));

    // Delay escalonado: cada item aparece 60ms depois do anterior
    Future.delayed(Duration(milliseconds: widget.index * 60), () {
      if (mounted) _entryController.forward();
    });
  }

  @override
  void dispose() {
    _entryController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _entryController,
      builder: (context, child) {
        return Transform.translate(
          offset: _slideUp.value,
          child: Opacity(
            opacity: _fadeIn.value,
            child: child,
          ),
        );
      },
      // GestureDetector externo: apenas long press (tap é tratado pelo CartoonPlayerAvatar)
      child: GestureDetector(
        onLongPress: widget.onLongPress,
        child: SizedBox(
          width: 110,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Posição do jogador — badge dourado acima do avatar
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.gold.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: AppTheme.gold.withValues(alpha: 0.25),
                    width: 0.5,
                  ),
                ),
                child: Text(
                  widget.player.position,
                  style: TextStyle(
                    color: AppTheme.gold.withValues(alpha: 0.9),
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              // Avatar animado com nome (já inclui apelido embaixo)
              // onTap passado para o CartoonPlayerAvatar (que tem GestureDetector interno)
              Stack(
                alignment: Alignment.center,
                children: [
                  CartoonPlayerAvatar(
                    player: widget.player,
                    size: 100,
                    showAddPhotoHint: true,
                    onTap: widget.onTap,
                  ),
                  // Indicador de inativo — overlay escuro com ícone
                  if (!widget.player.isActive)
                    Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.block,
                          color: Colors.red,
                          size: 40,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
