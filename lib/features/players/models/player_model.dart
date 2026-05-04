/// Model que representa um jogador cadastrado no sistema.
/// Contém dados pessoais, avatar e estatísticas básicas.
/// Mapeia diretamente para a tabela 'players' no Supabase.
library;

class PlayerModel {
  /// ID único do jogador (UUID gerado pelo Supabase)
  final String id;

  /// Nome completo do jogador
  final String name;

  /// Apelido usado na pelada (exibido no avatar)
  final String nickname;

  /// URL da foto do jogador no Supabase Storage (pode ser null)
  final String? photoUrl;

  /// Posição preferida do jogador (goleiro, defensor, atacante, etc.)
  final String position;

  /// Se o jogador está ativo (pode ser escalado)
  final bool isActive;

  /// Data de cadastro
  final DateTime createdAt;

  const PlayerModel({
    required this.id,
    required this.name,
    required this.nickname,
    this.photoUrl,
    this.position = 'Linha',
    this.isActive = true,
    required this.createdAt,
  });

  /// Converte o JSON do Supabase para o model
  factory PlayerModel.fromJson(Map<String, dynamic> json) {
    return PlayerModel(
      id: json['id'] as String,
      name: json['name'] as String,
      nickname: json['nickname'] as String,
      photoUrl: json['photo_url'] as String?,
      position: json['position'] as String? ?? 'Linha',
      isActive: json['is_active'] as bool? ?? true,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  /// Converte o model para JSON para salvar no Supabase
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'nickname': nickname,
      'photo_url': photoUrl,
      'position': position,
      'is_active': isActive,
      'created_at': createdAt.toIso8601String(),
    };
  }

  /// JSON para INSERT — omite created_at para usar DEFAULT NOW() do banco.
  /// Evita conflito de timezone entre client e TIMESTAMPTZ.
  Map<String, dynamic> toInsertJson() {
    return {
      'id': id,
      'name': name,
      'nickname': nickname,
      'photo_url': photoUrl,
      'position': position,
      'is_active': isActive,
    };
  }

  /// Cria uma cópia do model com campos alterados
  PlayerModel copyWith({
    String? id,
    String? name,
    String? nickname,
    String? photoUrl,
    String? position,
    bool? isActive,
    DateTime? createdAt,
  }) {
    return PlayerModel(
      id: id ?? this.id,
      name: name ?? this.name,
      nickname: nickname ?? this.nickname,
      photoUrl: photoUrl ?? this.photoUrl,
      position: position ?? this.position,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PlayerModel &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'PlayerModel(id: $id, nickname: $nickname)';
}
