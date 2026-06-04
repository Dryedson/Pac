/// Providers Riverpod para gerenciamento de estado dos jogadores.
/// Conecta a UI ao repositório e mantém o estado reativo.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import 'package:pelada_dos_amigos_cristaos/features/players/models/player_model.dart';
import 'package:pelada_dos_amigos_cristaos/features/players/repository/player_repository.dart';
import 'package:pelada_dos_amigos_cristaos/features/players/providers/players_mock.dart';

/// Provider que carrega e mantém a lista de todos os jogadores.
/// Usa AsyncNotifier para gerenciar loading, error e data automaticamente.
final playersProvider =
    AsyncNotifierProvider<PlayersNotifier, List<PlayerModel>>(
  PlayersNotifier.new,
);

class PlayersNotifier extends AsyncNotifier<List<PlayerModel>> {
  late PlayerRepository _repository;

  @override
  Future<List<PlayerModel>> build() async {
    _repository = ref.watch(playerRepositoryProvider);
    final players = await _repository.getAllPlayers();
    // Fallback para dados mock quando o Supabase não está configurado
    return players.isEmpty ? mockPlayers : players;
  }

  /// Adiciona um novo jogador ao sistema.
  /// Gera um UUID e salva no Supabase.
  /// Retorna true se o upload da foto teve sucesso, false se falhou.
  /// IMPORTANTE: propaga erros de banco para que a UI exiba mensagens corretas.
  ///
  /// [directPhotoUrl] — URL direta (ex: avatar gerado por IA via Pollinations).
  ///   Se fornecida, pula o upload de bytes e usa essa URL diretamente.
  Future<bool> addPlayer({
    required String name,
    required String nickname,
    String position = 'Linha',
    Uint8List? photoBytes,
    String? directPhotoUrl,
  }) async {
    const uuid = Uuid();
    final playerId = uuid.v4();

    // Controle de sucesso do upload da foto
    bool photoUploadOk = true;

    // URL da foto: usa URL direta se fornecida, senão faz upload dos bytes
    String? photoUrl = directPhotoUrl;

    if (photoUrl == null && photoBytes != null) {
      try {
        photoUrl = await _repository.uploadPlayerPhoto(playerId, photoBytes);
        debugPrint('[PAC] Upload de foto OK para jogador $playerId');
      } catch (e) {
        // Loga o erro para diagnóstico — o jogador será salvo sem foto
        debugPrint('[PAC] ERRO no upload da foto: $e');
        photoUrl = null;
        photoUploadOk = false;
      }
    }

    final player = PlayerModel(
      id: playerId,
      name: name,
      nickname: nickname,
      photoUrl: photoUrl,
      position: position,
      createdAt: DateTime.now(),
    );

    // Salva no banco — qualquer erro será propagado para a UI
    await _repository.createPlayer(player);

    // Recarrega a lista completa para manter consistência
    state = await AsyncValue.guard(() => _repository.getAllPlayers());

    return photoUploadOk;
  }

  /// Atualiza os dados de um jogador existente.
  Future<void> updatePlayer(PlayerModel player) async {
    state = const AsyncValue.loading();

    state = await AsyncValue.guard(() async {
      await _repository.updatePlayer(player);
      return _repository.getAllPlayers();
    });
  }

  /// Atualiza a foto de um jogador.
  Future<void> updatePlayerPhoto(String playerId, Uint8List photoBytes) async {
    state = const AsyncValue.loading();

    state = await AsyncValue.guard(() async {
      final photoUrl =
          await _repository.uploadPlayerPhoto(playerId, photoBytes);

      // Busca o jogador atual e atualiza com a nova URL
      final currentPlayer = await _repository.getPlayerById(playerId);
      if (currentPlayer != null) {
        await _repository.updatePlayer(
          currentPlayer.copyWith(photoUrl: photoUrl),
        );
      }

      return _repository.getAllPlayers();
    });
  }

  /// Desativa um jogador (não aparece mais para escalação).
  Future<void> deactivatePlayer(String playerId) async {
    state = const AsyncValue.loading();

    state = await AsyncValue.guard(() async {
      await _repository.deactivatePlayer(playerId);
      return _repository.getAllPlayers();
    });
  }

  /// Força o recarregamento da lista de jogadores.
  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _repository.getAllPlayers());
  }
}

/// Provider filtrado que retorna apenas jogadores ativos.
/// Usado na tela de montagem de times.
final activePlayersProvider = FutureProvider<List<PlayerModel>>((ref) async {
  final repository = ref.watch(playerRepositoryProvider);
  final players = await repository.getActivePlayers();
  // Fallback para dados mock quando o Supabase não está configurado
  return players.isEmpty ? mockPlayers : players;
});
