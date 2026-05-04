/// Constantes globais do aplicativo Pelada dos Amigos Cristãos.
/// Centraliza valores fixos usados em todo o app para fácil manutenção.
library;

class AppConstants {
  AppConstants._();

  // Nome do aplicativo
  static const String appName = 'Pelada dos Amigos Cristãos';

  // Configurações padrão da pelada
  static const int defaultTeamCount = 4; // 4 times por padrão
  static const int minPlayersPerTeam = 5; // Mínimo de jogadores por time
  static const int maxPlayersPerTeam = 6; // Máximo de jogadores por time

  // Cores dos times (índice = número do time)
  static const List<String> teamColors = [
    'Azul',
    'Vermelho',
    'Verde',
    'Amarelo',
  ];

  // Períodos para relatórios
  static const String periodTrimestral = 'trimestral';
  static const String periodSemestral = 'semestral';
  static const String periodAnual = 'anual';

  // Supabase — Credenciais injetadas via --dart-define-from-file=.env
  // NUNCA hardcode as chaves aqui! Use o .env + comando de build
  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: '',
  );
  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: '',
  );

  // Google Gemini AI — API key gratuita para geração de avatares cartoon
  // Obtenha em https://ai.google.dev → Create API Key
  static const String geminiApiKey = String.fromEnvironment(
    'GEMINI_API_KEY',
    defaultValue: '',
  );

  // Nomes das tabelas no Supabase
  static const String tablePlayers = 'players';
  static const String tableMatches = 'matches';
  static const String tableTeams = 'teams';
  static const String tableTeamPlayers = 'team_players';
  static const String tableGoals = 'goals';
  static const String tableAwards = 'awards';
}
