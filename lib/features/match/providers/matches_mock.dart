/// Dados de exemplo (mock) de partidas para desenvolvimento e testes.
/// Usados como fallback quando o Supabase não está configurado
/// ou não responde, permitindo testar o fluxo completo do app.
library;

import 'package:pelada_dos_amigos_cristaos/features/match/models/match_model.dart';

/// Lista de partidas de exemplo para testar o app sem banco de dados.
final List<MatchModel> mockMatches = [
  MatchModel(
    id: 'mock-match-001',
    date: DateTime(2026, 5, 20, 20, 0),
    playersPerTeam: 6,
    status: MatchStatus.finished,
    notes: 'Pelada de terça-feira no campo da igreja',
    createdAt: DateTime(2026, 5, 20),
  ),
  MatchModel(
    id: 'mock-match-002',
    date: DateTime(2026, 5, 27, 20, 0),
    playersPerTeam: 5,
    status: MatchStatus.finished,
    notes: 'Choveu no começo, mas depois firmou',
    createdAt: DateTime(2026, 5, 27),
  ),
  MatchModel(
    id: 'mock-match-003',
    date: DateTime(2026, 6, 3, 20, 0),
    playersPerTeam: 6,
    status: MatchStatus.setup,
    notes: null,
    createdAt: DateTime(2026, 6, 3),
  ),
];
