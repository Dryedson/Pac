/// Providers Riverpod para gerenciamento de estado das partidas e gols.
/// Controla o fluxo completo: criação da partida → registro de gols → finalização.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import 'package:pelada_dos_amigos_cristaos/features/match/models/match_model.dart';
import 'package:pelada_dos_amigos_cristaos/features/match/models/goal_model.dart';
import 'package:pelada_dos_amigos_cristaos/features/match/repository/match_repository.dart';
import 'package:pelada_dos_amigos_cristaos/features/match/providers/matches_mock.dart';

/// Provider que carrega o histórico de todas as partidas.
final matchesProvider =
    AsyncNotifierProvider<MatchesNotifier, List<MatchModel>>(
  MatchesNotifier.new,
);

class MatchesNotifier extends AsyncNotifier<List<MatchModel>> {
  late MatchRepository _repository;

  /// Lista local de partidas usada quando o Supabase está offline.
  /// Inicializada com dados mock para permitir testes sem banco.
  final List<MatchModel> _localMatches = List.from(mockMatches);

  /// Flag que indica se o Supabase está respondendo.
  /// Quando false, todas as operações usam _localMatches em memória.
  bool _isOnline = true;

  @override
  Future<List<MatchModel>> build() async {
    _repository = ref.watch(matchRepositoryProvider);
    try {
      final matches = await _repository.getAllMatches();
      // Se o banco retornar vazio mas temos mocks locais,
      // assumimos modo offline para consistência
      if (matches.isEmpty && _localMatches.isNotEmpty) {
        _isOnline = false;
        return List.unmodifiable(_localMatches);
      }
      _isOnline = true;
      return matches;
    } catch (e) {
      // Supabase indisponível — modo offline
      _isOnline = false;
      return List.unmodifiable(_localMatches);
    }
  }

  /// Cria uma nova noite de pelada.
  /// [playersPerTeam] define se são 5 ou 6 jogadores por time.
  /// [teamCount] define se são 2, 3 ou 4 times.
  Future<MatchModel> createMatch({
    required int playersPerTeam,
    int teamCount = 4,
    String? notes,
  }) async {
    const uuid = Uuid();
    final match = MatchModel(
      id: uuid.v4(),
      date: DateTime.now(),
      playersPerTeam: playersPerTeam,
      teamCount: teamCount,
      status: MatchStatus.setup,
      notes: notes,
      createdAt: DateTime.now(),
    );

    if (_isOnline) {
      try {
        final created = await _repository.createMatch(match);
        state = await AsyncValue.guard(() => _repository.getAllMatches());
        return created;
      } catch (e) {
        // Falha no Supabase — cai para modo offline
        _isOnline = false;
      }
    }

    // Modo offline: salva localmente em memória
    _localMatches.insert(0, match);
    state = AsyncValue.data(List.unmodifiable(_localMatches));
    return match;
  }

  /// Atualiza o status da partida.
  Future<void> updateStatus(String matchId, MatchStatus status) async {
    if (_isOnline) {
      try {
        await _repository.updateMatchStatus(matchId, status);
        state = await AsyncValue.guard(() => _repository.getAllMatches());
        return;
      } catch (e) {
        _isOnline = false;
      }
    }

    // Modo offline: atualiza na lista local
    final index = _localMatches.indexWhere((m) => m.id == matchId);
    if (index != -1) {
      _localMatches[index] = _localMatches[index].copyWith(status: status);
      state = AsyncValue.data(List.unmodifiable(_localMatches));
    }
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
