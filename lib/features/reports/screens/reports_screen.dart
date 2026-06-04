/// Tela de relatórios — exibe rankings reais, estatísticas e permite exportação.
/// Oferece filtros por período (trimestral, semestral, anual).
/// Compartilhamento via WhatsApp e Instagram usando screenshot + share_plus.
library;

import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:pelada_dos_amigos_cristaos/app/theme.dart';
import 'package:pelada_dos_amigos_cristaos/shared/constants/app_constants.dart';
import 'package:pelada_dos_amigos_cristaos/features/awards/models/award_model.dart';
import 'package:pelada_dos_amigos_cristaos/features/reports/providers/report_provider.dart';
import 'package:pelada_dos_amigos_cristaos/features/reports/widgets/award_banner_widget.dart';
import 'package:pelada_dos_amigos_cristaos/shared/widgets/cartoon_avatar.dart';
import 'package:pelada_dos_amigos_cristaos/features/players/models/player_model.dart';

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  /// GlobalKey para captura de screenshot do relatório inteiro
  final _reportKey = GlobalKey();

  /// Flag de exportação em andamento
  bool _exporting = false;

  @override
  Widget build(BuildContext context) {
    final selectedPeriod = ref.watch(selectedPeriodProvider);
    final reportAsync = ref.watch(reportDataProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Relatórios'),
        actions: [
          // Botão para compartilhar relatório
          IconButton(
            icon: const Icon(Icons.share, color: AppTheme.gold),
            tooltip: 'Compartilhar Relatório',
            onPressed: _exporting ? null : () => _showShareOptions(context),
          ),
        ],
      ),
      body: reportAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppTheme.gold),
        ),
        error: (error, _) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, color: Colors.red, size: 48),
              const SizedBox(height: 12),
              Text('Erro ao carregar: $error',
                  style: const TextStyle(color: Colors.grey)),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () => ref.invalidate(reportDataProvider),
                child: const Text('Tentar novamente'),
              ),
            ],
          ),
        ),
        data: (report) => _buildBody(context, selectedPeriod, report),
      ),
      // Botão flutuante para gerar relatório do período
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _exporting ? null : () => _generateReport(context),
        icon: _exporting
            ? const SizedBox(
                width: 20, height: 20,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: Colors.black))
            : const Icon(Icons.description),
        label: Text(_exporting ? 'Gerando...' : 'Gerar Relatório'),
        backgroundColor: AppTheme.gold,
        foregroundColor: Colors.black,
      ),
    );
  }

  /// Corpo principal com dados reais do relatório
  Widget _buildBody(
    BuildContext context,
    String selectedPeriod,
    ReportData report,
  ) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: RepaintBoundary(
        key: _reportKey,
        child: Container(
          color: AppTheme.backgroundDark,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Seletor de período
              _buildPeriodSelector(context, selectedPeriod),
              const SizedBox(height: 24),

              // Card: Ranking de Artilheiros — dados reais
              _buildRankingCard(
                context,
                title: 'Ranking de Artilheiros',
                icon: Icons.sports_soccer,
                iconColor: AppTheme.gold,
                entries: report.topScorers,
              ),
              const SizedBox(height: 16),

              // Card: Ranking de Melhores Goleiros — dados reais
              _buildRankingCard(
                context,
                title: 'Melhores Goleiros',
                icon: Icons.sports_handball,
                iconColor: Colors.blueAccent,
                entries: report.bestGoalkeepers,
              ),
              const SizedBox(height: 16),

              // Card: Ranking de Bola Murcha — dados reais
              _buildRankingCard(
                context,
                title: 'Ranking Bola Murcha',
                icon: Icons.sentiment_very_dissatisfied,
                iconColor: Colors.redAccent,
                entries: report.bolaMurcha,
              ),
              const SizedBox(height: 24),

              // Banners dos líderes atuais
              _buildLeaderBanners(context, report),
              const SizedBox(height: 24),

              // Estatísticas gerais — dados reais
              _buildStatsCard(context, report),
              // Espaço para o FAB não sobrepor o conteúdo
              const SizedBox(height: 72),
            ],
          ),
        ),
      ),
    );
  }

  /// Seletor de período com chips (Trimestral, Semestral, Anual).
  Widget _buildPeriodSelector(BuildContext context, String selected) {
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

  /// Card de ranking com dados reais do Supabase.
  /// Exibe posição, avatar, nome e contagem de premiações.
  Widget _buildRankingCard(
    BuildContext context, {
    required String title,
    required IconData icon,
    required Color iconColor,
    required List<RankingEntry> entries,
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
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ),
                // Badge com total de entradas
                if (entries.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: iconColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${entries.length}',
                      style: TextStyle(
                          color: iconColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 12),
                    ),
                  ),
              ],
            ),
            const Divider(height: 24),
            // Ranking real ou placeholder
            if (entries.isEmpty)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Icon(icon, size: 48,
                          color: Colors.grey.withValues(alpha: 0.3)),
                      const SizedBox(height: 8),
                      Text(
                        'Nenhum dado no período selecionado',
                        style: TextStyle(
                          color: Colors.grey.withValues(alpha: 0.5),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              ...entries.asMap().entries.map((mapEntry) {
                final position = mapEntry.key + 1;
                final entry = mapEntry.value;
                return _RankingRow(
                  position: position,
                  player: entry.player,
                  count: entry.count,
                  accentColor: iconColor,
                  isTop: position <= 3,
                );
              }),
          ],
        ),
      ),
    );
  }

  /// Banners dos líderes atuais de cada categoria.
  /// Mostra banners somente se houver dados reais.
  Widget _buildLeaderBanners(BuildContext context, ReportData report) {
    // Verifica se há pelo menos um líder em qualquer categoria
    final hasAnyLeader = report.topScorers.isNotEmpty ||
        report.bestGoalkeepers.isNotEmpty ||
        report.bolaMurcha.isNotEmpty;

    if (!hasAnyLeader) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Líderes do Período',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 8),
        Text(
          'Toque no botão compartilhar para enviar',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Colors.grey,
              ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 220,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              // Banner do líder artilheiro
              if (report.topScorers.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: SizedBox(
                    width: 300,
                    child: AwardBannerWidget(
                      awardType: AwardType.topScorer,
                      playerName: report.topScorers.first.player.nickname,
                      playerPhotoUrl:
                          report.topScorers.first.player.photoUrl,
                      extraInfo:
                          '${report.topScorers.first.count}x Artilheiro',
                      isPreview: true,
                    ),
                  ),
                ),
              // Banner do líder goleiro
              if (report.bestGoalkeepers.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: SizedBox(
                    width: 300,
                    child: AwardBannerWidget(
                      awardType: AwardType.bestGoalkeeper,
                      playerName:
                          report.bestGoalkeepers.first.player.nickname,
                      playerPhotoUrl:
                          report.bestGoalkeepers.first.player.photoUrl,
                      extraInfo:
                          '${report.bestGoalkeepers.first.count}x Melhor Goleiro',
                      isPreview: true,
                    ),
                  ),
                ),
              // Banner do líder bola murcha
              if (report.bolaMurcha.isNotEmpty)
                SizedBox(
                  width: 300,
                  child: AwardBannerWidget(
                    awardType: AwardType.bolaMurcha,
                    playerName: report.bolaMurcha.first.player.nickname,
                    playerPhotoUrl:
                        report.bolaMurcha.first.player.photoUrl,
                    extraInfo:
                        '${report.bolaMurcha.first.count}x Bola Murcha',
                    isPreview: true,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  /// Card com estatísticas gerais reais do período.
  Widget _buildStatsCard(BuildContext context, ReportData report) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Estatísticas Gerais — ${report.periodLabel}',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const Divider(height: 24),
            _StatRow(
              icon: Icons.sports_soccer,
              label: 'Total de Partidas',
              value: '${report.totalMatches}',
              color: AppTheme.gold,
            ),
            _StatRow(
              icon: Icons.emoji_events,
              label: 'Total de Gols',
              value: '${report.totalGoals}',
              color: AppTheme.gold,
            ),
            _StatRow(
              icon: Icons.people,
              label: 'Jogadores Ativos',
              value: '${report.activePlayers}',
              color: Colors.blue,
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // MÉTODOS DE EXPORTAÇÃO E COMPARTILHAMENTO
  // ============================================================

  /// Captura o relatório como imagem via RepaintBoundary
  Future<Uint8List?> _captureReport() async {
    try {
      final boundary = _reportKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) return null;

      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      return byteData?.buffer.asUint8List();
    } catch (e) {
      debugPrint('Erro ao capturar relatório: $e');
      return null;
    }
  }

  /// Gera o relatório como imagem e abre o share sheet nativo
  Future<void> _generateReport(BuildContext context) async {
    setState(() => _exporting = true);
    try {
      // Pequeno delay para garantir que o frame renderizou
      await Future.delayed(const Duration(milliseconds: 200));

      final bytes = await _captureReport();
      if (bytes == null) {
        _showSnack('Não foi possível gerar o relatório', isError: true);
        return;
      }

      final dir = await getTemporaryDirectory();
      final period = ref.read(selectedPeriodProvider);
      final file = File('${dir.path}/relatorio_$period.png');
      await file.writeAsBytes(bytes);

      await Share.shareXFiles(
        [XFile(file.path)],
        text: 'Relatório ${_getPeriodLabel(period)} — Pelada dos Amigos Cristãos',
      );
    } catch (e) {
      _showSnack('Erro ao gerar relatório: $e', isError: true);
    } finally {
      setState(() => _exporting = false);
    }
  }

  /// Exibe opções de compartilhamento: WhatsApp, Instagram ou genérico
  void _showShareOptions(BuildContext context) {
    final period = ref.read(selectedPeriodProvider);
    final periodLabel = _getPeriodLabel(period);

    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surfaceDark,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Título
                Text(
                  'Compartilhar Relatório $periodLabel',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 20),
                // Opção: WhatsApp
                ListTile(
                  leading: Container(
                    width: 40, height: 40,
                    decoration: BoxDecoration(
                      color: const Color(0xFF25D366).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.chat,
                        color: Color(0xFF25D366), size: 22),
                  ),
                  title: const Text('WhatsApp'),
                  subtitle: const Text('Enviar para contato ou grupo'),
                  onTap: () {
                    Navigator.pop(ctx);
                    _shareVia('whatsapp');
                  },
                ),
                // Opção: Instagram
                ListTile(
                  leading: Container(
                    width: 40, height: 40,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE1306C).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.camera_alt,
                        color: Color(0xFFE1306C), size: 22),
                  ),
                  title: const Text('Instagram'),
                  subtitle: const Text('Compartilhar nos Stories'),
                  onTap: () {
                    Navigator.pop(ctx);
                    _shareVia('instagram');
                  },
                ),
                // Opção: Outros
                ListTile(
                  leading: Container(
                    width: 40, height: 40,
                    decoration: BoxDecoration(
                      color: AppTheme.gold.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.share,
                        color: AppTheme.gold, size: 22),
                  ),
                  title: const Text('Outros'),
                  subtitle: const Text('Escolher aplicativo'),
                  onTap: () {
                    Navigator.pop(ctx);
                    _shareVia('other');
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Compartilha o relatório via o canal especificado.
  /// Captura screenshot e usa share_plus para enviar.
  Future<void> _shareVia(String via) async {
    setState(() => _exporting = true);
    try {
      await Future.delayed(const Duration(milliseconds: 200));

      final bytes = await _captureReport();
      if (bytes == null) {
        _showSnack('Não foi possível capturar o relatório', isError: true);
        return;
      }

      final dir = await getTemporaryDirectory();
      final period = ref.read(selectedPeriodProvider);
      final file = File('${dir.path}/relatorio_$period.png');
      await file.writeAsBytes(bytes);

      final text =
          'Relatório ${_getPeriodLabel(period)} — Pelada dos Amigos Cristãos';

      // share_plus abre o share sheet nativo do sistema
      // O usuário seleciona WhatsApp/Instagram na lista do SO
      await Share.shareXFiles(
        [XFile(file.path)],
        text: text,
      );
    } catch (e) {
      _showSnack('Erro ao compartilhar: $e', isError: true);
    } finally {
      setState(() => _exporting = false);
    }
  }

  /// Retorna o label do período para exibição
  String _getPeriodLabel(String period) {
    switch (period) {
      case AppConstants.periodTrimestral:
        return 'Trimestral';
      case AppConstants.periodSemestral:
        return 'Semestral';
      case AppConstants.periodAnual:
        return 'Anual';
      default:
        return 'Trimestral';
    }
  }

  /// Exibe SnackBar de feedback
  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : AppTheme.gold,
      ),
    );
  }
}

/// Linha individual de ranking — exibe posição, avatar, nome e contagem.
/// Destaque visual para os top 3 (medalha de ouro, prata, bronze).
class _RankingRow extends StatelessWidget {
  final int position;
  final PlayerModel player;
  final int count;
  final Color accentColor;
  final bool isTop;

  const _RankingRow({
    required this.position,
    required this.player,
    required this.count,
    required this.accentColor,
    this.isTop = false,
  });

  @override
  Widget build(BuildContext context) {
    // Cores para medalhas do top 3
    final medalColor = position == 1
        ? AppTheme.gold
        : position == 2
            ? const Color(0xFFC0C0C0)
            : position == 3
                ? const Color(0xFFCD7F32)
                : null;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: isTop
            ? accentColor.withValues(alpha: 0.08)
            : AppTheme.cardDark,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isTop
              ? accentColor.withValues(alpha: 0.3)
              : Colors.transparent,
        ),
      ),
      child: Row(
        children: [
          // Posição no ranking (medalha ou número)
          SizedBox(
            width: 32,
            child: medalColor != null
                ? Icon(Icons.emoji_events, color: medalColor, size: 22)
                : Text(
                    '$position°',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.grey,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
          ),
          const SizedBox(width: 8),
          // Avatar do jogador
          CartoonPlayerAvatar(
            player: player,
            size: 38,
            showName: false,
          ),
          const SizedBox(width: 10),
          // Nome do jogador
          Expanded(
            child: Text(
              player.nickname,
              style: TextStyle(
                color: isTop ? accentColor : Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
          ),
          // Contagem de premiações
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '${count}x',
              style: TextStyle(
                color: accentColor,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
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
