/// Tela para criar uma nova noite de pelada.
/// Permite selecionar a quantidade de jogadores por time (5 ou 6)
/// e adicionar observações opcionais.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pelada_dos_amigos_cristaos/app/theme.dart';
import 'package:pelada_dos_amigos_cristaos/features/match/providers/match_provider.dart';

class NewMatchScreen extends ConsumerStatefulWidget {
  const NewMatchScreen({super.key});

  @override
  ConsumerState<NewMatchScreen> createState() => _NewMatchScreenState();
}

class _NewMatchScreenState extends ConsumerState<NewMatchScreen> {
  /// Quantidade de jogadores por time selecionada (5 ou 6)
  int _playersPerTeam = 6;

  /// Quantidade de times selecionada (2, 3 ou 4)
  int _teamCount = 4;

  /// Controlador do campo de observações
  final _notesController = TextEditingController();

  /// Flag para indicar que está salvando
  bool _isSaving = false;

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Nova Pelada'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Cabeçalho visual
            Center(
              child: Icon(
                Icons.sports_soccer,
                size: 80,
                color: AppTheme.gold.withValues(alpha: 0.7),
              ),
            ),
            const SizedBox(height: 24),

            // Seleção de quantidade de times
            Text(
              'Quantidade de Times',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              'Quantos times serão formados esta noite?',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.grey,
                  ),
            ),
            const SizedBox(height: 16),

            // Botões de seleção: 2, 3 ou 4 times
            Row(
              children: [
                Expanded(
                  child: _TeamCountOption(
                    count: 2,
                    isSelected: _teamCount == 2,
                    onTap: () => setState(() => _teamCount = 2),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _TeamCountOption(
                    count: 3,
                    isSelected: _teamCount == 3,
                    onTap: () => setState(() => _teamCount = 3),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _TeamCountOption(
                    count: 4,
                    isSelected: _teamCount == 4,
                    onTap: () => setState(() => _teamCount = 4),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 32),

            // Seleção de jogadores por time
            Text(
              'Jogadores por Time',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              'Quantos jogadores terão em cada time?',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.grey,
                  ),
            ),
            const SizedBox(height: 16),

            // Botões de seleção: 5 ou 6 jogadores
            Row(
              children: [
                Expanded(
                  child: _PlayerCountOption(
                    count: 5,
                    isSelected: _playersPerTeam == 5,
                    onTap: () => setState(() => _playersPerTeam = 5),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _PlayerCountOption(
                    count: 6,
                    isSelected: _playersPerTeam == 6,
                    onTap: () => setState(() => _playersPerTeam = 6),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Info: total de jogadores na noite
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.gold.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppTheme.gold.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.people,
                    color: AppTheme.gold,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'Total: ${_playersPerTeam * _teamCount} jogadores ($_teamCount times de $_playersPerTeam)',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AppTheme.gold,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),

            // Campo de observações
            Text(
              'Observações (opcional)',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _notesController,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'Ex: Pelada especial de aniversário...',
              ),
            ),
            const SizedBox(height: 40),

            // Botão de criar partida
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton.icon(
                onPressed: _isSaving ? null : _createMatch,
                icon: _isSaving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.play_arrow),
                label: Text(
                  _isSaving ? 'Criando...' : 'Criar Pelada',
                  style: const TextStyle(fontSize: 18),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Cria a partida e navega para a tela de montagem de times.
  Future<void> _createMatch() async {
    setState(() => _isSaving = true);

    try {
      final match = await ref.read(matchesProvider.notifier).createMatch(
            playersPerTeam: _playersPerTeam,
            teamCount: _teamCount,
            notes: _notesController.text.isNotEmpty
                ? _notesController.text
                : null,
          );

      if (mounted) {
        // Navega para a tela de montagem de times
        context.go('/matches/${match.id}/teams');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao criar pelada: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }
}

/// Widget de opção de quantidade de times (2, 3 ou 4).
class _TeamCountOption extends StatelessWidget {
  final int count;
  final bool isSelected;
  final VoidCallback onTap;

  const _TeamCountOption({
    required this.count,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 20),
        decoration: BoxDecoration(
          color: isSelected
              ? AppTheme.gold.withValues(alpha: 0.2)
              : AppTheme.cardDark,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? AppTheme.gold : Colors.transparent,
            width: 2,
          ),
        ),
        child: Column(
          children: [
            Text(
              '$count',
              style: TextStyle(
                fontSize: 36,
                fontWeight: FontWeight.w900,
                color: isSelected ? AppTheme.gold : Colors.grey,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              count == 1 ? 'time' : 'times',
              style: TextStyle(
                fontSize: 12,
                color: isSelected ? AppTheme.gold : Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Widget de opção de quantidade de jogadores (5 ou 6).
/// Visual grande e claro para fácil seleção.
class _PlayerCountOption extends StatelessWidget {
  final int count;
  final bool isSelected;
  final VoidCallback onTap;

  const _PlayerCountOption({
    required this.count,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 24),
        decoration: BoxDecoration(
          color: isSelected
              ? AppTheme.gold.withValues(alpha: 0.2)
              : AppTheme.cardDark,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? AppTheme.gold : Colors.transparent,
            width: 2,
          ),
        ),
        child: Column(
          children: [
            Text(
              '$count',
              style: TextStyle(
                fontSize: 48,
                fontWeight: FontWeight.w900,
                color: isSelected ? AppTheme.gold : Colors.grey,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'jogadores',
              style: TextStyle(
                fontSize: 14,
                color: isSelected ? AppTheme.gold : Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
