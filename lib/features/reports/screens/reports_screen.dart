/// Tela de relatórios — exibe rankings, estatísticas e permite exportação.
/// Oferece filtros por período (trimestral, semestral, anual).
/// Também gera os banners comemorativos dos premiados.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pelada_dos_amigos_cristaos/app/theme.dart';
import 'package:pelada_dos_amigos_cristaos/shared/constants/app_constants.dart';
import 'package:pelada_dos_amigos_cristaos/features/awards/models/award_model.dart';
import 'package:pelada_dos_amigos_cristaos/features/reports/widgets/award_banner_widget.dart';

/// Provider para controle do período selecionado no relatório
final selectedPeriodProvider =
    StateProvider<String>((ref) => AppConstants.periodTrimestral);

class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedPeriod = ref.watch(selectedPeriodProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Relatórios'),
        actions: [
          // Botão para exportar relatório
          IconButton(
            icon: const Icon(Icons.share, color: AppTheme.gold),
            tooltip: 'Exportar Relatório',
            onPressed: () => _exportReport(context),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Seletor de período
            _buildPeriodSelector(context, ref, selectedPeriod),
            const SizedBox(height: 24),

            // Card: Ranking de Artilheiros
            _buildRankingCard(
              context,
              title: 'Ranking de Artilheiros',
              icon: Icons.sports_soccer,
              iconColor: AppTheme.gold,
              type: AwardType.topScorer,
            ),
            const SizedBox(height: 16),

            // Card: Ranking de Melhores Goleiros
            _buildRankingCard(
              context,
              title: 'Melhores Goleiros',
              icon: Icons.sports_handball,
              iconColor: Colors.blueAccent,
              type: AwardType.bestGoalkeeper,
            ),
            const SizedBox(height: 16),

            // Card: Ranking de Bola Murcha
            _buildRankingCard(
              context,
              title: 'Ranking Bola Murcha',
              icon: Icons.sentiment_very_dissatisfied,
              iconColor: Colors.redAccent,
              type: AwardType.bolaMurcha,
            ),
            const SizedBox(height: 24),

            // Seção: Preview dos banners
            Text(
              'Banners Comemorativos',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              'Toque em um banner para compartilhar',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.grey,
                  ),
            ),
            const SizedBox(height: 16),

            // Banners preview (quando houver dados)
            _buildBannerPreview(context),
            const SizedBox(height: 24),

            // Estatísticas gerais
            _buildStatsCard(context),
          ],
        ),
      ),
    );
  }

  /// Seletor de período com chips (Trimestral, Semestral, Anual).
  Widget _buildPeriodSelector(
    BuildContext context,
    WidgetRef ref,
    String selected,
  ) {
    final periods = {
      AppConstants.periodTrimestral: 'Trimestral',
      AppConstants.periodSemestral: 'Semestral',
      AppConstants.periodAnual: 'Anual',
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Período',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 8),
        Row(
          children: periods.entries.map((entry) {
            final isSelected = selected == entry.key;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(entry.value),
                selected: isSelected,
                selectedColor: AppTheme.gold,
                labelStyle: TextStyle(
                  color: isSelected ? Colors.white : Colors.grey,
                  fontWeight:
                      isSelected ? FontWeight.bold : FontWeight.normal,
                ),
                onSelected: (selected) {
                  if (selected) {
                    ref.read(selectedPeriodProvider.notifier).state =
                        entry.key;
                  }
                },
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  /// Card de ranking genérico para qualquer tipo de premiação.
  Widget _buildRankingCard(
    BuildContext context, {
    required String title,
    required IconData icon,
    required Color iconColor,
    required AwardType type,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: iconColor, size: 28),
                const SizedBox(width: 12),
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ],
            ),
            const Divider(height: 24),
            // Placeholder — dados serão carregados do Supabase
            Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Icon(
                      icon,
                      size: 48,
                      color: Colors.grey.withValues(alpha: 0.3),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Dados serão exibidos após as partidas',
                      style: TextStyle(
                        color: Colors.grey.withValues(alpha: 0.5),
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Preview dos banners comemorativos (artilheiro, goleiro, bola murcha).
  Widget _buildBannerPreview(BuildContext context) {
    return SizedBox(
      height: 200,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: const [
          // Banner do Artilheiro
          SizedBox(
            width: 300,
            child: AwardBannerWidget(
              awardType: AwardType.topScorer,
              playerName: 'Artilheiro',
              isPreview: true,
            ),
          ),
          SizedBox(width: 12),
          // Banner do Goleiro
          SizedBox(
            width: 300,
            child: AwardBannerWidget(
              awardType: AwardType.bestGoalkeeper,
              playerName: 'Melhor Goleiro',
              isPreview: true,
            ),
          ),
          SizedBox(width: 12),
          // Banner do Bola Murcha
          SizedBox(
            width: 300,
            child: AwardBannerWidget(
              awardType: AwardType.bolaMurcha,
              playerName: 'Bola Murcha',
              isPreview: true,
            ),
          ),
        ],
      ),
    );
  }

  /// Card com estatísticas gerais do período.
  Widget _buildStatsCard(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Estatísticas Gerais',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const Divider(height: 24),
            // Placeholder para estatísticas
            _StatRow(
              icon: Icons.sports_soccer,
              label: 'Total de Partidas',
              value: '0',
              color: AppTheme.gold,
            ),
            _StatRow(
              icon: Icons.emoji_events,
              label: 'Total de Gols',
              value: '0',
              color: AppTheme.gold,
            ),
            _StatRow(
              icon: Icons.people,
              label: 'Jogadores Ativos',
              value: '0',
              color: Colors.blue,
            ),
          ],
        ),
      ),
    );
  }

  /// Exporta o relatório como PDF ou imagem.
  void _exportReport(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surfaceDark,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Exportar Relatório',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 16),
                ListTile(
                  leading: const Icon(Icons.picture_as_pdf, color: Colors.red),
                  title: const Text('Exportar como PDF'),
                  subtitle: const Text('Relatório completo com rankings'),
                  onTap: () {
                    Navigator.pop(context);
                    // TODO: Implementar exportação PDF
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Exportação PDF será implementada com dados reais.',
                        ),
                      ),
                    );
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.image, color: AppTheme.gold),
                  title: const Text('Exportar Banners'),
                  subtitle:
                      const Text('Imagens dos premiados para compartilhar'),
                  onTap: () {
                    Navigator.pop(context);
                    // TODO: Implementar exportação de banners
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Exportação de banners será implementada com dados reais.',
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Linha de estatística individual.
class _StatRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _StatRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontSize: 14),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
