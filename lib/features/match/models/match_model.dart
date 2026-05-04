/// Model que representa uma partida (noite de pelada).
/// Cada partida tem uma data, número de jogadores por time e status.
/// Mapeia para a tabela 'matches' no Supabase.
library;

/// Status possíveis de uma partida
enum MatchStatus {
  /// Partida sendo configurada (montando times)
  setup,

  /// Partida em andamento (registrando gols)
  inProgress,

  /// Partida finalizada (premiações definidas)
  finished,
}

class MatchModel {
  /// ID único da partida (UUID)
  final String id;

  /// Data da pelada
  final DateTime date;

  /// Quantidade de jogadores por time nesta noite (5 ou 6)
  final int playersPerTeam;

  /// Status atual da partida
  final MatchStatus status;

  /// Observações opcionais sobre a noite
  final String? notes;

  /// Data de criação do registro
  final DateTime createdAt;

  const MatchModel({
    required this.id,
    required this.date,
    required this.playersPerTeam,
    this.status = MatchStatus.setup,
    this.notes,
    required this.createdAt,
  });

  /// Converte o JSON do Supabase para o model
  factory MatchModel.fromJson(Map<String, dynamic> json) {
    return MatchModel(
      id: json['id'] as String,
      date: DateTime.parse(json['date'] as String),
      playersPerTeam: json['players_per_team'] as int,
      status: MatchStatus.values.firstWhere(
        (e) => e.name == (json['status'] as String? ?? 'setup'),
        orElse: () => MatchStatus.setup,
      ),
      notes: json['notes'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  /// Converte o model para JSON para salvar no Supabase
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'date': date.toIso8601String(),
      'players_per_team': playersPerTeam,
      'status': status.name,
      'notes': notes,
      'created_at': createdAt.toIso8601String(),
    };
  }

  /// Cria uma cópia do model com campos alterados
  MatchModel copyWith({
    String? id,
    DateTime? date,
    int? playersPerTeam,
    MatchStatus? status,
    String? notes,
    DateTime? createdAt,
  }) {
    return MatchModel(
      id: id ?? this.id,
      date: date ?? this.date,
      playersPerTeam: playersPerTeam ?? this.playersPerTeam,
      status: status ?? this.status,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MatchModel && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
