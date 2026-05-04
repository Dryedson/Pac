/// Repositório responsável pelas operações CRUD de jogadores no Supabase.
/// Faz a ponte entre os providers (UI) e o banco de dados.
library;

import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:pelada_dos_amigos_cristaos/shared/constants/app_constants.dart';
import 'package:pelada_dos_amigos_cristaos/shared/services/supabase_service.dart';
import 'package:pelada_dos_amigos_cristaos/features/players/models/player_model.dart';

/// Provider do repositório de jogadores — injeta o client Supabase automaticamente.
final playerRepositoryProvider = Provider<PlayerRepository>((ref) {
  return PlayerRepository(ref.watch(supabaseClientProvider));
});

class PlayerRepository {
  final SupabaseClient _client;

  PlayerRepository(this._client);

  /// Busca todos os jogadores ativos ordenados por nome.
  /// Retorna lista vazia se não houver jogadores.
  Future<List<PlayerModel>> getAllPlayers() async {
    try {
      final response = await _client
          .from(AppConstants.tablePlayers)
          .select()
          .order('name');

      return (response as List?)?.map((json) => PlayerModel.fromJson(json)).toList() ?? [];
    } catch (e) {
      // Retorna lista vazia se a tabela não existir ou houver erro de conexão
      return [];
    }
  }

  /// Busca apenas jogadores ativos (disponíveis para escalar).
  Future<List<PlayerModel>> getActivePlayers() async {
    try {
      final response = await _client
          .from(AppConstants.tablePlayers)
          .select()
          .eq('is_active', true)
          .order('name');

      return (response as List?)?.map((json) => PlayerModel.fromJson(json)).toList() ?? [];
    } catch (e) {
      return [];
    }
  }

  /// Busca um jogador específico pelo ID.
  Future<PlayerModel?> getPlayerById(String id) async {
    final response = await _client
        .from(AppConstants.tablePlayers)
        .select()
        .eq('id', id)
        .maybeSingle();

    if (response == null) return null;
    return PlayerModel.fromJson(response);
  }

  /// Cria um novo jogador no banco de dados.
  /// Usa toInsertJson para omitir created_at (o banco gera com DEFAULT NOW()).
  Future<PlayerModel> createPlayer(PlayerModel player) async {
    final response = await _client
        .from(AppConstants.tablePlayers)
        .insert(player.toInsertJson())
        .select()
        .single();

    return PlayerModel.fromJson(response);
  }

  /// Atualiza os dados de um jogador existente.
  Future<PlayerModel> updatePlayer(PlayerModel player) async {
    final response = await _client
        .from(AppConstants.tablePlayers)
        .update(player.toJson())
        .eq('id', player.id)
        .select()
        .single();

    return PlayerModel.fromJson(response);
  }

  /// Desativa um jogador (soft delete — não remove do banco).
  /// Preserva os dados históricos para relatórios.
  Future<void> deactivatePlayer(String id) async {
    await _client
        .from(AppConstants.tablePlayers)
        .update({'is_active': false})
        .eq('id', id);
  }

  /// Faz upload da foto do jogador para o Supabase Storage.
  /// Retorna a URL pública da imagem.
  Future<String> uploadPlayerPhoto(String playerId, Uint8List imageBytes) async {
    final path = 'players/$playerId.jpg';

    await _client.storage.from('avatars').uploadBinary(
      path,
      imageBytes,
      fileOptions: const FileOptions(
        cacheControl: '3600',
        upsert: true, // Sobrescreve se já existir
        contentType: 'image/jpeg', // MIME type correto para o CachedNetworkImage decodificar
      ),
    );

    // Retorna a URL pública com cache-busting timestamp.
    // Sem isso, o browser usa a imagem cacheada após re-upload (mesma URL).
    final publicUrl = _client.storage.from('avatars').getPublicUrl(path);
    final cacheBuster = DateTime.now().millisecondsSinceEpoch;
    return '$publicUrl?t=$cacheBuster';
  }
}
