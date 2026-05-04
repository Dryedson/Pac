/// Repositório responsável pelas operações de premiações no Supabase.
/// Gerencia artilheiro, melhor goleiro e bola murcha.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:pelada_dos_amigos_cristaos/shared/constants/app_constants.dart';
import 'package:pelada_dos_amigos_cristaos/shared/services/supabase_service.dart';
import 'package:pelada_dos_amigos_cristaos/features/awards/models/award_model.dart';

/// Provider do repositório de premiações
final awardRepositoryProvider = Provider<AwardRepository>((ref) {
  return AwardRepository(ref.watch(supabaseClientProvider));
});

class AwardRepository {
  final SupabaseClient _client;

  AwardRepository(this._client);

  /// Busca todas as premiações de uma partida específica.
  Future<List<AwardModel>> getAwardsByMatch(String matchId) async {
    try {
      final response = await _client
          .from(AppConstants.tableAwards)
          .select()
          .eq('match_id', matchId)
          .order('created_at');

      return (response as List?)?.map((json) => AwardModel.fromJson(json)).toList() ?? [];
    } catch (e) {
      return [];
    }
  }

  /// Salva uma premiação (artilheiro, goleiro ou bola murcha).
  Future<AwardModel> createAward(AwardModel award) async {
    final response = await _client
        .from(AppConstants.tableAwards)
        .insert(award.toJson())
        .select()
        .single();

    return AwardModel.fromJson(response);
  }

  /// Remove todas as premiações de uma partida (para re-salvar sem conflitos).
  Future<void> deleteAwardsByMatch(String matchId) async {
    await _client
        .from(AppConstants.tableAwards)
        .delete()
        .eq('match_id', matchId);
  }

  /// Atualiza uma premiação existente.
  Future<AwardModel> updateAward(AwardModel award) async {
    final response = await _client
        .from(AppConstants.tableAwards)
        .update(award.toJson())
        .eq('id', award.id)
        .select()
        .single();

    return AwardModel.fromJson(response);
  }

  /// Busca quantas vezes um jogador recebeu cada tipo de premiação.
  /// Usado nos relatórios para rankings históricos.
  Future<Map<AwardType, int>> getPlayerAwardCounts(
    String playerId, {
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    var query = _client
        .from(AppConstants.tableAwards)
        .select()
        .eq('player_id', playerId);

    if (startDate != null) {
      query = query.gte('created_at', startDate.toIso8601String());
    }
    if (endDate != null) {
      query = query.lte('created_at', endDate.toIso8601String());
    }

    final response = await query;

    // Conta premiações por tipo
    final Map<AwardType, int> counts = {};
    for (final row in response) {
      final type = AwardType.values.firstWhere(
        (e) => e.name == (row['type'] as String),
        orElse: () => AwardType.topScorer,
      );
      counts[type] = (counts[type] ?? 0) + 1;
    }

    return counts;
  }

  /// Busca o ranking de premiações por tipo em um período.
  /// Retorna mapa {playerId: count} para o tipo especificado.
  Future<Map<String, int>> getAwardRanking(
    AwardType type, {
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    var query = _client
        .from(AppConstants.tableAwards)
        .select('player_id')
        .eq('type', type.name);

    if (startDate != null) {
      query = query.gte('created_at', startDate.toIso8601String());
    }
    if (endDate != null) {
      query = query.lte('created_at', endDate.toIso8601String());
    }

    final response = await query;

    // Conta premiações por jogador
    final Map<String, int> counts = {};
    for (final row in response) {
      final playerId = row['player_id'] as String;
      counts[playerId] = (counts[playerId] ?? 0) + 1;
    }

    // Ordena decrescente
    return Map.fromEntries(
      counts.entries.toList()..sort((a, b) => b.value.compareTo(a.value)),
    );
  }
}
