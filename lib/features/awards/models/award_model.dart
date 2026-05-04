/// Model que representa uma premiação da noite.
/// Cada partida pode ter: Artilheiro, Melhor Goleiro e Bola Murcha.
/// Mapeia para a tabela 'awards' no Supabase.
library;

/// Tipos de premiação disponíveis
enum AwardType {
  /// Jogador que mais fez gols na noite
  topScorer,

  /// Melhor goleiro da noite (votação ou escolha manual)
  bestGoalkeeper,

  /// Pior jogador da noite — o famoso "bola murcha"
  bolaMurcha,
}

class AwardModel {
  /// ID único da premiação (UUID)
  final String id;

  /// ID da partida em que a premiação foi dada
  final String matchId;

  /// ID do jogador premiado
  final String playerId;

  /// Tipo da premiação
  final AwardType type;

  /// Observação opcional (ex: "3 gols na noite")
  final String? notes;

  /// Data de criação
  final DateTime createdAt;

  const AwardModel({
    required this.id,
    required this.matchId,
    required this.playerId,
    required this.type,
    this.notes,
    required this.createdAt,
  });

  /// Retorna o nome amigável do tipo de premiação
  String get typeName {
    switch (type) {
      case AwardType.topScorer:
        return 'Artilheiro da Noite';
      case AwardType.bestGoalkeeper:
        return 'Melhor Goleiro';
      case AwardType.bolaMurcha:
        return 'Bola Murcha';
    }
  }

  /// Retorna o emoji associado ao tipo de premiação
  String get typeEmoji {
    switch (type) {
      case AwardType.topScorer:
        return '⚽';
      case AwardType.bestGoalkeeper:
        return '🧤';
      case AwardType.bolaMurcha:
        return '😢';
    }
  }

  /// Converte o JSON do Supabase para o model
  factory AwardModel.fromJson(Map<String, dynamic> json) {
    return AwardModel(
      id: json['id'] as String,
      matchId: json['match_id'] as String,
      playerId: json['player_id'] as String,
      type: AwardType.values.firstWhere(
        (e) => e.name == (json['type'] as String),
        orElse: () => AwardType.topScorer,
      ),
      notes: json['notes'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  /// Converte o model para JSON para salvar no Supabase
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'match_id': matchId,
      'player_id': playerId,
      'type': type.name,
      'notes': notes,
      'created_at': createdAt.toIso8601String(),
    };
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AwardModel && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
