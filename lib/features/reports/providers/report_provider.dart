/// Providers Riverpod para a tela de relatórios.
/// Carrega rankings reais do Supabase filtrados por período.
/// Calcula datas de início/fim baseado no período selecionado.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pelada_dos_amigos_cristaos/shared/constants/app_constants.dart';
import 'package:pelada_dos_amigos_cristaos/features/awards/models/award_model.dart';
import 'package:pelada_dos_amigos_cristaos/features/awards/repository/award_repository.dart';
import 'package:pelada_dos_amigos_cristaos/features/match/repository/match_repository.dart';
import 'package:pelada_dos_amigos_cristaos/features/players/models/player_model.dart';
import 'package:pelada_dos_amigos_cristaos/features/players/providers/player_provider.dart';

/// Provider do período selecionado nos relatórios
final selectedPeriodProvider =
    StateProvider<String>((ref) => AppConstants.periodTrimestral);

/// Calcula as datas de início e fim baseado no período selecionado.
/// Retorna (startDate, endDate).
({DateTime start, DateTime end}) calculatePeriodDates(String period) {
  final now = DateTime.now();
  late DateTime start;

  switch (period) {
    case AppConstants.periodTrimestral:
      // Últimos 3 meses
      start = DateTime(now.year, now.month - 3, now.day);
      break;
    case AppConstants.periodSemestral:
      // Últimos 6 meses
      start = DateTime(now.year, now.month - 6, now.day);
      break;
    case AppConstants.periodAnual:
      // Últimos 12 meses
      start = DateTime(now.year - 1, now.month, now.day);
      break;
    default:
      start = DateTime(now.year, now.month - 3, now.day);
  }

  return (start: start, end: now);
}

/// Dados consolidados de um relatório
class ReportData {
  /// Ranking de artilheiros: lista de (jogador, qtd premiações)
  final List<RankingEntry> topScorers;

  /// Ranking de melhores goleiros: lista de (jogador, qtd premiações)
  final List<RankingEntry> bestGoalkeepers;

  /// Ranking de bola murcha: lista de (jogador, qtd premiações)
  final List<RankingEntry> bolaMurcha;

  /// Total de partidas no período
  final int totalMatches;

  /// Total de gols no período
  final int totalGoals;

  /// Total de jogadores ativos
  final int activePlayers;

  /// Período descritivo
  final String periodLabel;

  const ReportData({
    required this.topScorers,
    required this.bestGoalkeepers,
    required this.bolaMurcha,
    required this.totalMatches,
    required this.totalGoals,
    required this.activePlayers,
    required this.periodLabel,
  });
}

/// Entrada individual de ranking com dados do jogador
class RankingEntry {
  final PlayerModel player;
  final int count;

  const RankingEntry({required this.player, required this.count});
}

/// Provider principal que carrega todos os dados do relatório.
/// Reage automaticamente quando o período selecionado muda.
final reportDataProvider = FutureProvider<ReportData>((ref) async {
  final period = ref.watch(selectedPeriodProvider);
  final dates = calculatePeriodDates(period);

  // Acessa repositórios
  final awardRepo = ref.read(awardRepositoryProvider);
  final matchRepo = ref.read(matchRepositoryProvider);

  // Carrega jogadores para resolver nomes
  final playersAsync = ref.read(playersProvider);
  final players = playersAsync.valueOrNull ?? [];
  final playerMap = {for (final p in players) p.id: p};

  // Carrega dados em paralelo para performance
  final results = await Future.wait([
    // Ranking de artilheiros (premiações topScorer)
    awardRepo.getAwardRanking(
      AwardType.topScorer,
      startDate: dates.start,
      endDate: dates.end,
    ),
    // Ranking de melhores goleiros
    awardRepo.getAwardRanking(
      AwardType.bestGoalkeeper,
      startDate: dates.start,
      endDate: dates.end,
    ),
    // Ranking de bola murcha
    awardRepo.getAwardRanking(
      AwardType.bolaMurcha,
      startDate: dates.start,
      endDate: dates.end,
    ),
    // Partidas no período
    matchRepo.getMatchesByPeriod(dates.start, dates.end),
    // Ranking de gols totais
    matchRepo.getTopScorers(startDate: dates.start, endDate: dates.end),
  ]);

  final topScorerMap = results[0] as Map<String, int>;
  final goalkeeperMap = results[1] as Map<String, int>;
  final bolaMurchaMap = results[2] as Map<String, int>;
  final matches = results[3] as List;
  final goalRanking = results[4] as Map<String, int>;

  // Total de gols no período
  final totalGoals = goalRanking.values.fold(0, (sum, v) => sum + v);

  // Converte mapas para RankingEntry com dados do jogador
  List<RankingEntry> toEntries(Map<String, int> map) {
    return map.entries
        .where((e) => playerMap.containsKey(e.key))
        .map((e) => RankingEntry(player: playerMap[e.key]!, count: e.value))
        .toList();
  }

  // Label descritivo do período
  final periodLabel = period == AppConstants.periodTrimestral
      ? 'Trimestral'
      : period == AppConstants.periodSemestral
          ? 'Semestral'
          : 'Anual';

  return ReportData(
    topScorers: toEntries(topScorerMap),
    bestGoalkeepers: toEntries(goalkeeperMap),
    bolaMurcha: toEntries(bolaMurchaMap),
    totalMatches: matches.length,
    totalGoals: totalGoals,
    activePlayers: players.where((p) => p.isActive).length,
    periodLabel: periodLabel,
  );
});
