-- ============================================================
-- SCHEMA SQL — Pelada dos Amigos em Cristo (PAC)
-- Execute este script no SQL Editor do Supabase
-- Painel: https://app.supabase.com → Seu Projeto → SQL Editor
-- ============================================================

-- Habilita a extensão UUID para geração automática de IDs
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- ============================================================
-- TABELA: players (Jogadores cadastrados)
-- Armazena todos os jogadores da pelada com dados pessoais,
-- posição e foto do avatar.
-- ============================================================
CREATE TABLE IF NOT EXISTS players (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  name TEXT NOT NULL,                          -- Nome completo do jogador
  nickname TEXT NOT NULL,                      -- Apelido (exibido no avatar)
  photo_url TEXT,                              -- URL da foto no Supabase Storage
  position TEXT NOT NULL DEFAULT 'Linha',      -- Posição: Goleiro, Linha, Fixo, Ala, Pivô
  is_active BOOLEAN NOT NULL DEFAULT TRUE,     -- Se o jogador está ativo para escalação
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Índice para busca rápida de jogadores ativos
CREATE INDEX IF NOT EXISTS idx_players_active ON players (is_active) WHERE is_active = TRUE;
-- Índice para ordenação por nome
CREATE INDEX IF NOT EXISTS idx_players_name ON players (name);

-- ============================================================
-- TABELA: matches (Partidas / Noites de pelada)
-- Cada registro representa uma noite de pelada completa.
-- ============================================================
CREATE TABLE IF NOT EXISTS matches (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  date TIMESTAMPTZ NOT NULL DEFAULT NOW(),     -- Data da pelada
  players_per_team INTEGER NOT NULL DEFAULT 6, -- 5 ou 6 jogadores por time
  team_count INTEGER NOT NULL DEFAULT 4,       -- 2, 3 ou 4 times
  status TEXT NOT NULL DEFAULT 'setup',        -- setup, inProgress, finished
  notes TEXT,                                  -- Observações opcionais
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

  -- Garante que players_per_team é 5 ou 6
  CONSTRAINT chk_players_per_team CHECK (players_per_team IN (5, 6)),
  -- Garante que a quantidade de times é válida
  CONSTRAINT chk_team_count CHECK (team_count IN (2, 3, 4)),
  -- Garante que o status é válido
  CONSTRAINT chk_match_status CHECK (status IN ('setup', 'inProgress', 'finished'))
);

-- Índice para busca por data (relatórios por período)
CREATE INDEX IF NOT EXISTS idx_matches_date ON matches (date DESC);
-- Índice para filtro por status
CREATE INDEX IF NOT EXISTS idx_matches_status ON matches (status);

-- ============================================================
-- TABELA: teams (Times de cada partida)
-- Cada partida tem 4 times com nomes/cores diferentes.
-- ============================================================
CREATE TABLE IF NOT EXISTS teams (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  match_id UUID NOT NULL REFERENCES matches(id) ON DELETE CASCADE,
  name TEXT NOT NULL,                          -- Nome do time (Azul, Vermelho, Verde, Amarelo)
  color_index INTEGER NOT NULL,                -- Índice da cor (0-3)
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

  -- Garante que o índice de cor é válido (0-3)
  CONSTRAINT chk_color_index CHECK (color_index >= 0 AND color_index <= 3)
);

-- Índice para busca de times por partida
CREATE INDEX IF NOT EXISTS idx_teams_match ON teams (match_id);

-- ============================================================
-- TABELA: team_players (Relação jogador ↔ time)
-- Tabela intermediária N:N entre teams e players.
-- Registra qual jogador está em qual time em cada partida.
-- ============================================================
CREATE TABLE IF NOT EXISTS team_players (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  team_id UUID NOT NULL REFERENCES teams(id) ON DELETE CASCADE,
  player_id UUID NOT NULL REFERENCES players(id) ON DELETE CASCADE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

  -- Garante que um jogador só aparece uma vez no mesmo time
  CONSTRAINT uq_team_player UNIQUE (team_id, player_id)
);

-- Índices para buscas frequentes
CREATE INDEX IF NOT EXISTS idx_team_players_team ON team_players (team_id);
CREATE INDEX IF NOT EXISTS idx_team_players_player ON team_players (player_id);

-- ============================================================
-- TABELA: goals (Gols registrados)
-- Cada gol é associado a um jogador, time e partida.
-- Base para o ranking de artilheiros e relatórios.
-- ============================================================
CREATE TABLE IF NOT EXISTS goals (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  match_id UUID NOT NULL REFERENCES matches(id) ON DELETE CASCADE,
  player_id UUID NOT NULL REFERENCES players(id) ON DELETE CASCADE,
  team_id UUID NOT NULL REFERENCES teams(id) ON DELETE CASCADE,
  game_number INTEGER NOT NULL DEFAULT 1,      -- Número do jogo dentro da noite
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Índices para consultas de relatórios (performance crítica)
CREATE INDEX IF NOT EXISTS idx_goals_match ON goals (match_id);
CREATE INDEX IF NOT EXISTS idx_goals_player ON goals (player_id);
CREATE INDEX IF NOT EXISTS idx_goals_created ON goals (created_at DESC);
-- Índice composto para ranking de artilheiros por período
CREATE INDEX IF NOT EXISTS idx_goals_player_date ON goals (player_id, created_at);

-- ============================================================
-- TABELA: awards (Premiações da noite)
-- Registra artilheiro, melhor goleiro e bola murcha de cada noite.
-- Base para rankings históricos nos relatórios.
-- ============================================================
CREATE TABLE IF NOT EXISTS awards (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  match_id UUID NOT NULL REFERENCES matches(id) ON DELETE CASCADE,
  player_id UUID NOT NULL REFERENCES players(id) ON DELETE CASCADE,
  type TEXT NOT NULL,                          -- topScorer, bestGoalkeeper, bolaMurcha
  notes TEXT,                                  -- Observação (ex: "3 gols na noite")
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

  -- Garante que o tipo de premiação é válido
  CONSTRAINT chk_award_type CHECK (type IN ('topScorer', 'bestGoalkeeper', 'bolaMurcha')),
  -- Garante que o mesmo jogador não receba o mesmo prêmio duas vezes na mesma partida
  CONSTRAINT uq_award_match_type_player UNIQUE (match_id, type, player_id)
);

-- Índices para consultas de relatórios
CREATE INDEX IF NOT EXISTS idx_awards_match ON awards (match_id);
CREATE INDEX IF NOT EXISTS idx_awards_player ON awards (player_id);
CREATE INDEX IF NOT EXISTS idx_awards_type ON awards (type);
-- Índice composto para ranking de premiações por período
CREATE INDEX IF NOT EXISTS idx_awards_player_type_date ON awards (player_id, type, created_at);

-- ============================================================
-- STORAGE BUCKET: avatars (Fotos dos jogadores)
-- Crie manualmente no painel do Supabase:
-- Storage → New Bucket → Nome: "avatars" → Public: ON
-- ============================================================

-- ============================================================
-- ROW LEVEL SECURITY (RLS)
-- Por padrão, habilita RLS mas permite acesso total via anon key.
-- Em produção, configure políticas mais restritivas.
-- ============================================================

ALTER TABLE players ENABLE ROW LEVEL SECURITY;
ALTER TABLE matches ENABLE ROW LEVEL SECURITY;
ALTER TABLE teams ENABLE ROW LEVEL SECURITY;
ALTER TABLE team_players ENABLE ROW LEVEL SECURITY;
ALTER TABLE goals ENABLE ROW LEVEL SECURITY;
ALTER TABLE awards ENABLE ROW LEVEL SECURITY;

-- Políticas permissivas para uso com anon key (desenvolvimento)
-- Permite leitura e escrita para qualquer usuário autenticado ou anônimo

CREATE POLICY "Acesso total players" ON players
  FOR ALL USING (true) WITH CHECK (true);

CREATE POLICY "Acesso total matches" ON matches
  FOR ALL USING (true) WITH CHECK (true);

CREATE POLICY "Acesso total teams" ON teams
  FOR ALL USING (true) WITH CHECK (true);

CREATE POLICY "Acesso total team_players" ON team_players
  FOR ALL USING (true) WITH CHECK (true);

CREATE POLICY "Acesso total goals" ON goals
  FOR ALL USING (true) WITH CHECK (true);

CREATE POLICY "Acesso total awards" ON awards
  FOR ALL USING (true) WITH CHECK (true);

-- ============================================================
-- VIEWS ÚTEIS PARA RELATÓRIOS
-- ============================================================

-- View: Ranking de artilheiros (total de gols por jogador)
CREATE OR REPLACE VIEW vw_top_scorers AS
SELECT
  p.id AS player_id,
  p.name,
  p.nickname,
  p.photo_url,
  COUNT(g.id) AS total_goals
FROM players p
LEFT JOIN goals g ON g.player_id = p.id
WHERE p.is_active = TRUE
GROUP BY p.id, p.name, p.nickname, p.photo_url
ORDER BY total_goals DESC;

-- View: Ranking de premiações (quantas vezes cada jogador ganhou cada prêmio)
CREATE OR REPLACE VIEW vw_award_rankings AS
SELECT
  p.id AS player_id,
  p.name,
  p.nickname,
  p.photo_url,
  a.type AS award_type,
  COUNT(a.id) AS total_awards
FROM players p
LEFT JOIN awards a ON a.player_id = p.id
WHERE p.is_active = TRUE AND a.type IS NOT NULL
GROUP BY p.id, p.name, p.nickname, p.photo_url, a.type
ORDER BY total_awards DESC;

-- View: Resumo de cada partida (data, total de gols, jogadores)
CREATE OR REPLACE VIEW vw_match_summary AS
SELECT
  m.id AS match_id,
  m.date,
  m.players_per_team,
  m.status,
  m.notes,
  COUNT(DISTINCT g.id) AS total_goals,
  COUNT(DISTINCT tp.player_id) AS total_players
FROM matches m
LEFT JOIN goals g ON g.match_id = m.id
LEFT JOIN teams t ON t.match_id = m.id
LEFT JOIN team_players tp ON tp.team_id = t.id
GROUP BY m.id, m.date, m.players_per_team, m.status, m.notes
ORDER BY m.date DESC;

-- ============================================================
-- FIM DO SCHEMA
-- Após executar, configure as credenciais no app:
-- lib/shared/constants/app_constants.dart
--   supabaseUrl = 'https://SEU-PROJETO.supabase.co'
--   supabaseAnonKey = 'SUA-ANON-KEY'
--
-- E crie o bucket de Storage:
-- Supabase Dashboard → Storage → New Bucket → "avatars" (público)
-- ============================================================
