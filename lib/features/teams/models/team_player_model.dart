/// Model que representa a relação entre um jogador e um time em uma partida.
/// Tabela intermediária (N:N) entre teams e players.
/// Mapeia para a tabela 'team_players' no Supabase.
library;

class TeamPlayerModel {
  /// ID único do registro (UUID)
  final String id;

  /// ID do time
  final String teamId;

  /// ID do jogador
  final String playerId;

  /// Data de criação do registro
  final DateTime createdAt;

  const TeamPlayerModel({
    required this.id,
    required this.teamId,
    required this.playerId,
    required this.createdAt,
  });

  /// Converte o JSON do Supabase para o model
  factory TeamPlayerModel.fromJson(Map<String, dynamic> json) {
    return TeamPlayerModel(
      id: json['id'] as String,
      teamId: json['team_id'] as String,
      playerId: json['player_id'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  /// Converte o model para JSON para salvar no Supabase
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'team_id': teamId,
      'player_id': playerId,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
