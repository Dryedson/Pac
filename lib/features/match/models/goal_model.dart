/// Model que representa um gol marcado durante uma partida.
/// Registra qual jogador fez o gol, em qual partida e em qual time.
/// Mapeia para a tabela 'goals' no Supabase.
library;

class GoalModel {
  /// ID único do gol (UUID)
  final String id;

  /// ID da partida onde o gol foi marcado
  final String matchId;

  /// ID do jogador que fez o gol
  final String playerId;

  /// ID do time do jogador no momento do gol
  final String teamId;

  /// Número do jogo dentro da noite (ex: jogo 1, jogo 2...)
  final int gameNumber;

  /// Momento em que o gol foi registrado
  final DateTime createdAt;

  const GoalModel({
    required this.id,
    required this.matchId,
    required this.playerId,
    required this.teamId,
    this.gameNumber = 1,
    required this.createdAt,
  });

  /// Converte o JSON do Supabase para o model
  factory GoalModel.fromJson(Map<String, dynamic> json) {
    return GoalModel(
      id: json['id'] as String,
      matchId: json['match_id'] as String,
      playerId: json['player_id'] as String,
      teamId: json['team_id'] as String,
      gameNumber: json['game_number'] as int? ?? 1,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  /// Converte o model para JSON para salvar no Supabase
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'match_id': matchId,
      'player_id': playerId,
      'team_id': teamId,
      'game_number': gameNumber,
      'created_at': createdAt.toIso8601String(),
    };
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GoalModel && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
