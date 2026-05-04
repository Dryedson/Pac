/// Model que representa um time montado para uma noite de pelada.
/// Cada partida tem 4 times, cada time com 5 ou 6 jogadores.
/// Mapeia para a tabela 'teams' no Supabase.
library;

import 'package:flutter/material.dart';
import 'package:pelada_dos_amigos_cristaos/features/players/models/player_model.dart';

class TeamModel {
  /// ID único do time (UUID)
  final String id;

  /// ID da partida à qual este time pertence
  final String matchId;

  /// Nome/cor do time (ex: "Azul", "Vermelho")
  final String name;

  /// Índice do time (0-3) para determinar a cor visual
  final int colorIndex;

  /// Lista de jogadores escalados neste time
  final List<PlayerModel> players;

  /// Data de criação
  final DateTime createdAt;

  const TeamModel({
    required this.id,
    required this.matchId,
    required this.name,
    required this.colorIndex,
    this.players = const [],
    required this.createdAt,
  });

  /// Retorna a cor visual do time baseada no índice
  Color get color {
    const colors = [
      Color(0xFF1565C0), // Azul
      Color(0xFFC62828), // Vermelho
      Color(0xFF2E7D32), // Verde
      Color(0xFFF9A825), // Amarelo
    ];
    return colors[colorIndex % colors.length];
  }

  /// Converte o JSON do Supabase para o model
  factory TeamModel.fromJson(Map<String, dynamic> json) {
    return TeamModel(
      id: json['id'] as String,
      matchId: json['match_id'] as String,
      name: json['name'] as String,
      colorIndex: json['color_index'] as int,
      players: [], // Jogadores são carregados separadamente
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  /// Converte o model para JSON para salvar no Supabase
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'match_id': matchId,
      'name': name,
      'color_index': colorIndex,
      'created_at': createdAt.toIso8601String(),
    };
  }

  /// Cria uma cópia do model com campos alterados
  TeamModel copyWith({
    String? id,
    String? matchId,
    String? name,
    int? colorIndex,
    List<PlayerModel>? players,
    DateTime? createdAt,
  }) {
    return TeamModel(
      id: id ?? this.id,
      matchId: matchId ?? this.matchId,
      name: name ?? this.name,
      colorIndex: colorIndex ?? this.colorIndex,
      players: players ?? this.players,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TeamModel && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
