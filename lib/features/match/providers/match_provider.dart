/// Providers Riverpod para gerenciamento de estado das partidas e gols.
/// Controla o fluxo completo: criação da partida → registro de gols → finalização.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import 'package:pelada_dos_amigos_cristaos/features/match/models/match_model.dart';
import 'package:pelada_dos_amigos_cristaos/features/match/models/goal_model.dart';
import 'package:pelada_dos_amigos_cristaos/features/match/repository/match_repository.dart';

/// Provider que carrega o histórico de todas as partidas.
final matchesProvider =
    AsyncNotifierProvider<MatchesNotifier, List<MatchModel>>(
  MatchesNotifier.new,
);

class MatchesNotifier extends AsyncNotifier<List<MatchModel>> {
  late MatchRepository _repository;

  @override
  Future<List<MatchModel>> build() async {
    _repository = ref.watch(matchRepositoryProvider);
    return _repository.getAllMatches();
  }

  /// Cria uma nova noite de pelada.
  /// [playersPerTeam] define se são 5 ou 6 jogadores por time.
  Future<MatchModel> createMatch({
    required int playersPerTeam,
    String? notes,
  }) async {
    const uuid = Uuid();
    final match = MatchModel(
      id: uuid.v4(),
      date: DateTime.now(),
      playersPerTeam: playersPerTeam,
      status: MatchStatus.setup,
      notes: notes,
      createdAt: DateTime.now(),
    );

    final created = await _repository.createMatch(match);

    // Atualiza a lista
    state = await AsyncValue.guard(() => _repository.getAllMatches());

    return created;
  }

  /// Atualiza o status da partida.
  Future<void> updateStatus(String matchId, MatchStatus status) async {
    await _repository.updateMatchStatus(matchId, status);
    state = await AsyncValue.guard(() => _repository.getAllMatches());
  }
}

/// Provider que gerencia os gols da partida ativa.
/// Recebe o matchId como parâmetro via .family.
final matchGoalsProvider = AsyncNotifierProvider.family<MatchGoalsNotifier,
    List<GoalModel>, String>(
  MatchGoalsNotifier.new,
);

class MatchGoalsNotifier extends FamilyAsyncNotifier<List<GoalModel>, String> {
  late MatchRepository _repository;

  @override
  Future<List<GoalModel>> build(String arg) async {
    _repository = ref.watch(matchRepositoryProvider);
    return _repository.getGoalsByMatch(arg);
  }

  /// Registra um novo gol na partida.
  Future<void> addGoal({
    required String playerId,
    required String teamId,
    int gameNumber = 1,
  }) async {
    const uuid = Uuid();
    final goal = GoalModel(
      id: uuid.v4(),
      matchId: arg,
      playerId: playerId,
      teamId: teamId,
      gameNumber: gameNumber,
      createdAt: DateTime.now(),
    );

    await _repository.addGoal(goal);

    // Recarrega a lista de gols
    state = await AsyncValue.guard(() => _repository.getGoalsByMatch(arg));
  }

  /// Remove um gol registrado por engano.
  Future<void> removeGoal(String goalId) async {
    await _repository.removeGoal(goalId);
    state = await AsyncValue.guard(() => _repository.getGoalsByMatch(arg));
  }
}

/// Provider para a partida atualmente ativa (em andamento).
/// Mantém o ID da partida selecionada para navegação.
final activeMatchIdProvider = StateProvider<String?>((ref) => null);
