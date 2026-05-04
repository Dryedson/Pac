/// Repositório responsável pelas operações de partidas e gols no Supabase.
/// Gerencia criação de partidas, registro de gols e consultas de histórico.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import 'package:pelada_dos_amigos_cristaos/shared/constants/app_constants.dart';
import 'package:pelada_dos_amigos_cristaos/shared/services/supabase_service.dart';
import 'package:pelada_dos_amigos_cristaos/features/match/models/match_model.dart';
import 'package:pelada_dos_amigos_cristaos/features/match/models/goal_model.dart';
import 'package:pelada_dos_amigos_cristaos/features/players/models/player_model.dart';

/// Provider do repositório de partidas
final matchRepositoryProvider = Provider<MatchRepository>((ref) {
  return MatchRepository(ref.watch(supabaseClientProvider));
});

class MatchRepository {
  final SupabaseClient _client;

  MatchRepository(this._client);

  // ==================== PARTIDAS ====================

  /// Busca todas as partidas ordenadas por data (mais recente primeiro).
  Future<List<MatchModel>> getAllMatches() async {
    try {
      final response = await _client
          .from(AppConstants.tableMatches)
          .select()
          .order('date', ascending: false);

      return (response as List?)?.map((json) => MatchModel.fromJson(json)).toList() ?? [];
    } catch (e) {
      // Retorna lista vazia se a tabela não existir ou houver erro de conexão
      return [];
    }
  }

  /// Busca partidas dentro de um período específico (para relatórios).
  Future<List<MatchModel>> getMatchesByPeriod(
    DateTime startDate,
    DateTime endDate,
  ) async {
    final response = await _client
        .from(AppConstants.tableMatches)
        .select()
        .gte('date', startDate.toIso8601String())
        .lte('date', endDate.toIso8601String())
        .order('date', ascending: false);

    return (response as List?)?.map((json) => MatchModel.fromJson(json)).toList() ?? [];
  }

  /// Cria uma nova partida (noite de pelada).
  Future<MatchModel> createMatch(MatchModel match) async {
    final response = await _client
        .from(AppConstants.tableMatches)
        .insert(match.toJson())
        .select()
        .single();

    return MatchModel.fromJson(response);
  }

  /// Atualiza o status de uma partida (setup → inProgress → finished).
  Future<MatchModel> updateMatchStatus(
    String matchId,
    MatchStatus status,
  ) async {
    final response = await _client
        .from(AppConstants.tableMatches)
        .update({'status': status.name})
        .eq('id', matchId)
        .select()
        .single();

    return MatchModel.fromJson(response);
  }

  // ==================== TIMES ====================

  /// Salva os times da partida no Supabase e retorna mapa playerId → teamId.
  /// Cria registros nas tabelas 'teams' e 'team_players'.
  /// Retorna mapa para associar gols aos times corretos.
  Future<Map<String, String>> saveTeams(
    String matchId,
    Map<int, List<PlayerModel>> teamDistribution,
  ) async {
    const uuid = Uuid();
    // Mapa: playerId → teamId (para usar ao salvar gols)
    final Map<String, String> playerTeamMap = {};

    for (final entry in teamDistribution.entries) {
      final teamIndex = entry.key;
      final players = entry.value;
      if (players.isEmpty) continue;

      final teamId = uuid.v4();

      // Salva o time na tabela 'teams'
      await _client.from(AppConstants.tableTeams).insert({
        'id': teamId,
        'match_id': matchId,
        'name': AppConstants.teamColors[teamIndex],
        'color_index': teamIndex,
      });

      // Salva os jogadores do time na tabela 'team_players'
      final teamPlayersData = players.map((p) => {
        'id': uuid.v4(),
        'team_id': teamId,
        'player_id': p.id,
      }).toList();

      await _client.from(AppConstants.tableTeamPlayers).insert(teamPlayersData);

      // Mapeia cada jogador ao time
      for (final p in players) {
        playerTeamMap[p.id] = teamId;
      }
    }

    return playerTeamMap;
  }

  /// Remove todos os times e jogadores de time de uma partida.
  /// Gols com FK para teams são removidos em cascata pelo banco.
  /// Usado para limpar dados de tentativas anteriores.
  Future<void> deleteTeamsByMatch(String matchId) async {
    // team_players tem FK cascade para teams, então basta deletar teams
    await _client
        .from(AppConstants.tableTeams)
        .delete()
        .eq('match_id', matchId);
  }

  // ==================== GOLS ====================

  /// Registra um novo gol na partida.
  Future<GoalModel> addGoal(GoalModel goal) async {
    final response = await _client
        .from(AppConstants.tableGoals)
        .insert(goal.toJson())
        .select()
        .single();

    return GoalModel.fromJson(response);
  }

  /// Remove um gol registrado por engano.
  Future<void> removeGoal(String goalId) async {
    await _client.from(AppConstants.tableGoals).delete().eq('id', goalId);
  }

  /// Remove todos os gols de uma partida (para re-salvar sem conflitos).
  Future<void> deleteGoalsByMatch(String matchId) async {
    await _client
        .from(AppConstants.tableGoals)
        .delete()
        .eq('match_id', matchId);
  }

  /// Busca todos os gols de uma partida específica.
  Future<List<GoalModel>> getGoalsByMatch(String matchId) async {
    final response = await _client
        .from(AppConstants.tableGoals)
        .select()
        .eq('match_id', matchId)
        .order('created_at');

    return (response as List?)?.map((json) => GoalModel.fromJson(json)).toList() ?? [];
  }

  /// Busca gols de um jogador em um período (para relatórios).
  /// Retorna a contagem total de gols do jogador no período.
  Future<int> getPlayerGoalCount(
    String playerId, {
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    var query = _client
        .from(AppConstants.tableGoals)
        .select()
        .eq('player_id', playerId);

    if (startDate != null) {
      query = query.gte('created_at', startDate.toIso8601String());
    }
    if (endDate != null) {
      query = query.lte('created_at', endDate.toIso8601String());
    }

    final response = await query;
    return response.length;
  }

  /// Busca o ranking de artilheiros em um período.
  /// Retorna um mapa {playerId: goalCount} ordenado por gols (desc).
  Future<Map<String, int>> getTopScorers({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    var query = _client.from(AppConstants.tableGoals).select('player_id');

    if (startDate != null) {
      query = query.gte('created_at', startDate.toIso8601String());
    }
    if (endDate != null) {
      query = query.lte('created_at', endDate.toIso8601String());
    }

    final response = await query;

    // Conta gols por jogador manualmente
    final Map<String, int> goalCounts = {};
    for (final row in response) {
      final playerId = row['player_id'] as String;
      goalCounts[playerId] = (goalCounts[playerId] ?? 0) + 1;
    }

    // Ordena por número de gols (decrescente)
    final sorted = Map.fromEntries(
      goalCounts.entries.toList()..sort((a, b) => b.value.compareTo(a.value)),
    );

    return sorted;
  }
}
