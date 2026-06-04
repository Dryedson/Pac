/// Tela principal de partidas — lista todas as noites de pelada.
/// Exibe as partidas recentes com status e permite criar novas.
/// É a tela inicial do app (primeira aba).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:pelada_dos_amigos_cristaos/app/theme.dart';
import 'package:pelada_dos_amigos_cristaos/features/match/models/match_model.dart';
import 'package:pelada_dos_amigos_cristaos/features/match/providers/match_provider.dart';

class MatchesScreen extends ConsumerWidget {
  const MatchesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final matchesAsync = ref.watch(matchesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('PAC'),
        actions: [
          // Ícone de informações/sobre
          IconButton(
            icon: const Icon(Icons.info_outline),
            onPressed: () => _showAboutDialog(context),
          ),
        ],
      ),
      // Botão flutuante para criar nova partida
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/matches/new'),
        icon: const Icon(Icons.add),
        label: const Text('Nova Pelada'),
      ),
      // Stack para sobrepor o conteúdo sobre a logo de fundo
      body: Stack(
        children: [
          // === LOGO DE FUNDO (fosca/transparente) ===
          // Centralizada atrás de todo o conteúdo
          Positioned.fill(
            child: Center(
              child: Opacity(
                opacity: 0.06, // Bem sutil para não atrapalhar a leitura
                child: Image.asset(
                  'assets/images/logo_pac.png',
                  width: MediaQuery.of(context).size.width * 0.85,
                  fit: BoxFit.contain,
                ),
              ),
            ),
          ),

          // === CONTEÚDO PRINCIPAL ===
          matchesAsync.when(
            // Estado de carregamento
            loading: () => const Center(
              child: CircularProgressIndicator(color: AppTheme.gold),
            ),
            // Estado de erro
            error: (error, stack) => Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 64, color: Colors.red),
                  const SizedBox(height: 16),
                  Text(
                    'Erro ao carregar partidas',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    error.toString(),
                    style: Theme.of(context).textTheme.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => ref.invalidate(matchesProvider),
                    child: const Text('Tentar novamente'),
                  ),
                ],
              ),
            ),
            // Estado com dados
            data: (matches) {
              if (matches.isEmpty) {
                return _buildEmptyState(context);
              }
              return _buildMatchList(context, matches);
            },
          ),
        ],
      ),
    );
  }

  /// Estado vazio — exibe a logo PAC em destaque + mensagem.
  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Logo PAC no topo com brilho dourado
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.gold.withValues(alpha: 0.2),
                    blurRadius: 30,
                    spreadRadius: 5,
                  ),
                ],
              ),
              child: Image.asset(
                'assets/images/logo_pac.png',
                width: 180,
                height: 180,
              ),
            ),
            const SizedBox(height: 32),
            Text(
              'Pelada dos Amigos em Cristo',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: AppTheme.gold,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Nenhuma pelada registrada ainda!',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: Colors.white70,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              'Toque no botão abaixo para criar\na primeira noite de pelada.',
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

  /// Lista de partidas agrupadas por mês — logo no topo + seções mensais.
  /// Pré-processa as partidas em um mapa {chave_mês: [partidas]} e gera
  /// uma lista linear de items mistos (header de mês ou card de partida).
  Widget _buildMatchList(BuildContext context, List<MatchModel> matches) {
    // Agrupa partidas por mês/ano preservando a ordem (mais recente primeiro)
    final Map<String, List<MatchModel>> groupedByMonth = {};
    for (final match in matches) {
      // Chave: "2026-05" para ordenação + agrupamento
      final key = '${match.date.year}-${match.date.month.toString().padLeft(2, '0')}';
      groupedByMonth.putIfAbsent(key, () => []).add(match);
    }

    // Monta lista linear: [logo, header_mês1, card, card, header_mês2, card, ...]
    // Cada item é identificado pelo tipo para o builder
    final List<_ListItem> items = [];
    items.add(const _ListItem.logo()); // Header com logo no topo

    for (final entry in groupedByMonth.entries) {
      items.add(_ListItem.monthHeader(entry.key));
      for (final match in entry.value) {
        items.add(_ListItem.matchCard(match));
      }
    }

    return ListView.builder(
      padding: const EdgeInsets.only(top: 8, left: 16, right: 16, bottom: 80),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        switch (item.type) {
          case _ListItemType.logo:
            return _buildLogoHeader(context);
          case _ListItemType.monthHeader:
            return _MonthHeader(monthKey: item.monthKey!);
          case _ListItemType.matchCard:
            return _MatchCard(match: item.match!);
        }
      },
    );
  }

  /// Header com logo PAC compacta no topo da lista de partidas.
  Widget _buildLogoHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        children: [
          // Logo compacta com glow dourado
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppTheme.gold.withValues(alpha: 0.15),
                  blurRadius: 20,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: Image.asset(
              'assets/images/logo_pac.png',
              width: 100,
              height: 100,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Pelada dos Amigos em Cristo',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: AppTheme.gold,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.5,
                ),
          ),
          const SizedBox(height: 4),
          // Linha divisória dourada sutil
          Container(
            width: 60,
            height: 2,
            decoration: BoxDecoration(
              color: AppTheme.gold.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(1),
            ),
          ),
        ],
      ),
    );
  }

  /// Diálogo "sobre" do app.
  void _showAboutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Pelada dos Amigos Cristãos'),
        content: const Text(
          'App para gerenciar as peladas de futebol.\n\n'
          'Registre gols, monte times, premie os melhores\n'
          'e gere relatórios completos!',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Fechar'),
          ),
        ],
      ),
    );
  }
}

/// Card individual de uma partida na lista.
/// Exibe data, status, quantidade de jogadores por time.
class _MatchCard extends StatelessWidget {
  final MatchModel match;

  const _MatchCard({required this.match});

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('dd/MM/yyyy', 'pt_BR');
    final dayFormat = DateFormat('EEEE', 'pt_BR');

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () => context.push('/matches/${match.id}'),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Ícone com cor baseada no status
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: _getStatusColor().withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  _getStatusIcon(),
                  color: _getStatusColor(),
                  size: 28,
                ),
              ),
              const SizedBox(width: 16),
              // Informações da partida
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pelada - ${dateFormat.format(match.date)}',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${_capitalize(dayFormat.format(match.date))} • ${match.teamCount} times de ${match.playersPerTeam}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Colors.grey,
                          ),
                    ),
                  ],
                ),
              ),
              // Badge de status
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: _getStatusColor().withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  _getStatusText(),
                  style: TextStyle(
                    color: _getStatusColor(),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Retorna a cor associada ao status da partida
  Color _getStatusColor() {
    switch (match.status) {
      case MatchStatus.setup:
        return Colors.orange;
      case MatchStatus.inProgress:
        return AppTheme.gold;
      case MatchStatus.finished:
        return Colors.blue;
    }
  }

  /// Retorna o ícone associado ao status da partida
  IconData _getStatusIcon() {
    switch (match.status) {
      case MatchStatus.setup:
        return Icons.build;
      case MatchStatus.inProgress:
        return Icons.play_arrow;
      case MatchStatus.finished:
        return Icons.check_circle;
    }
  }

  /// Retorna o texto amigável do status
  String _getStatusText() {
    switch (match.status) {
      case MatchStatus.setup:
        return 'Montando';
      case MatchStatus.inProgress:
        return 'Em jogo';
      case MatchStatus.finished:
        return 'Finalizada';
    }
  }

  /// Capitaliza a primeira letra de uma string
  String _capitalize(String text) {
    if (text.isEmpty) return text;
    return text[0].toUpperCase() + text.substring(1);
  }
}

// ============================================================
// Classes auxiliares para lista agrupada por mês
// ============================================================

/// Tipos de item na lista mista (header de mês ou card de partida)
enum _ListItemType { logo, monthHeader, matchCard }

/// Item genérico da lista — pode ser logo, header de mês ou card de partida.
/// Permite usar um único ListView.builder com items mistos.
class _ListItem {
  final _ListItemType type;
  final String? monthKey;
  final MatchModel? match;

  const _ListItem._({required this.type, this.monthKey, this.match});

  /// Item: logo PAC no topo
  const _ListItem.logo() : this._(type: _ListItemType.logo);

  /// Item: header de seção mensal (ex: "Maio 2026")
  _ListItem.monthHeader(String key)
      : this._(type: _ListItemType.monthHeader, monthKey: key);

  /// Item: card de uma partida
  _ListItem.matchCard(MatchModel m)
      : this._(type: _ListItemType.matchCard, match: m);
}

/// Header visual que separa as partidas por mês.
/// Exibe o nome do mês e ano em português (ex: "Maio 2026")
/// com linha decorativa dourada.
class _MonthHeader extends StatelessWidget {
  /// Chave no formato "2026-05"
  final String monthKey;

  const _MonthHeader({required this.monthKey});

  @override
  Widget build(BuildContext context) {
    // Converte a chave "2026-05" para DateTime para formatar
    final parts = monthKey.split('-');
    final year = int.parse(parts[0]);
    final month = int.parse(parts[1]);
    final date = DateTime(year, month);

    // Formato: "Maio 2026" (mês por extenso + ano)
    final monthName = DateFormat('MMMM yyyy', 'pt_BR').format(date);
    final capitalizedMonth = monthName[0].toUpperCase() + monthName.substring(1);

    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 8),
      child: Row(
        children: [
          // Ícone de calendário dourado
          Icon(
            Icons.calendar_month_rounded,
            size: 18,
            color: AppTheme.gold.withValues(alpha: 0.7),
          ),
          const SizedBox(width: 8),
          // Nome do mês
          Text(
            capitalizedMonth,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: AppTheme.gold,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.3,
                ),
          ),
          const SizedBox(width: 12),
          // Linha decorativa dourada que preenche o espaço restante
          Expanded(
            child: Container(
              height: 1,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppTheme.gold.withValues(alpha: 0.4),
                    AppTheme.gold.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
