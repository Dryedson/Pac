/// Widget de banner comemorativo para premiações.
/// Gera banners visuais para:
/// - Artilheiro: avatar comemorando com troféu/bola na mão
/// - Melhor Goleiro: avatar levantando troféu
/// - Bola Murcha: avatar triste com bola murcha
///
/// Pode ser capturado como imagem usando o package 'screenshot'
/// para exportação e compartilhamento.
library;

import 'package:flutter/material.dart';
import 'package:pelada_dos_amigos_cristaos/app/theme.dart';
import 'package:pelada_dos_amigos_cristaos/features/awards/models/award_model.dart';

class AwardBannerWidget extends StatelessWidget {
  /// Tipo da premiação (define o visual do banner)
  final AwardType awardType;

  /// Nome do jogador premiado
  final String playerName;

  /// URL da foto do jogador (opcional)
  final String? playerPhotoUrl;

  /// Informação adicional (ex: "5 gols na noite")
  final String? extraInfo;

  /// Se é apenas um preview (visual reduzido)
  final bool isPreview;

  const AwardBannerWidget({
    super.key,
    required this.awardType,
    required this.playerName,
    this.playerPhotoUrl,
    this.extraInfo,
    this.isPreview = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: _getGradient(),
        boxShadow: [
          BoxShadow(
            color: _getPrimaryColor().withValues(alpha: 0.4),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          children: [
            // Fundo decorativo com padrões
            _buildBackgroundPattern(),

            // Conteúdo principal do banner
            Padding(
              padding: EdgeInsets.all(isPreview ? 16 : 24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Ícone/Emoji principal
                  _buildMainIcon(),
                  SizedBox(height: isPreview ? 8 : 16),

                  // Avatar do jogador com decoração
                  _buildPlayerDisplay(),
                  SizedBox(height: isPreview ? 8 : 16),

                  // Título da premiação
                  Text(
                    _getTitle(),
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: isPreview ? 16 : 28,
                      fontWeight: FontWeight.w900,
                      shadows: [
                        Shadow(
                          color: Colors.black.withValues(alpha: 0.5),
                          blurRadius: 4,
                        ),
                      ],
                    ),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: isPreview ? 4 : 8),

                  // Nome do jogador
                  Text(
                    playerName,
                    style: TextStyle(
                      color: _getAccentColor(),
                      fontSize: isPreview ? 20 : 36,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.5,
                    ),
                    textAlign: TextAlign.center,
                  ),

                  // Info adicional
                  if (extraInfo != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      extraInfo!,
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: isPreview ? 10 : 16,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Gradiente de fundo baseado no tipo de premiação
  LinearGradient _getGradient() {
    switch (awardType) {
      case AwardType.topScorer:
        // Dourado majestoso para o artilheiro
        return const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1A1A2E), Color(0xFF16213E), Color(0xFF0F3460)],
        );
      case AwardType.bestGoalkeeper:
        // Azul profundo para o goleiro
        return const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0D1B2A), Color(0xFF1B2838), Color(0xFF1565C0)],
        );
      case AwardType.bolaMurcha:
        // Vermelho/escuro para o bola murcha
        return const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2D1B1B), Color(0xFF3E1616), Color(0xFF5C1010)],
        );
    }
  }

  /// Cor primária do banner
  Color _getPrimaryColor() {
    switch (awardType) {
      case AwardType.topScorer:
        return AppTheme.gold;
      case AwardType.bestGoalkeeper:
        return Colors.blueAccent;
      case AwardType.bolaMurcha:
        return Colors.redAccent;
    }
  }

  /// Cor de destaque do texto
  Color _getAccentColor() {
    switch (awardType) {
      case AwardType.topScorer:
        return AppTheme.gold;
      case AwardType.bestGoalkeeper:
        return Colors.lightBlueAccent;
      case AwardType.bolaMurcha:
        return Colors.redAccent;
    }
  }

  /// Título do banner
  String _getTitle() {
    switch (awardType) {
      case AwardType.topScorer:
        return 'ARTILHEIRO DA NOITE';
      case AwardType.bestGoalkeeper:
        return 'MELHOR GOLEIRO';
      case AwardType.bolaMurcha:
        return 'BOLA MURCHA DA NOITE';
    }
  }

  /// Ícone principal animado do topo do banner.
  Widget _buildMainIcon() {
    final iconSize = isPreview ? 32.0 : 56.0;

    switch (awardType) {
      case AwardType.topScorer:
        // Troféu dourado para o artilheiro
        return Icon(
          Icons.emoji_events,
          size: iconSize,
          color: AppTheme.gold,
        );
      case AwardType.bestGoalkeeper:
        // Luvas/escudo para o goleiro
        return Icon(
          Icons.shield,
          size: iconSize,
          color: Colors.lightBlueAccent,
        );
      case AwardType.bolaMurcha:
        // Emoji triste para o bola murcha
        return Icon(
          Icons.sentiment_very_dissatisfied,
          size: iconSize,
          color: Colors.redAccent,
        );
    }
  }

  /// Exibição do avatar/foto do jogador com decoração temática.
  Widget _buildPlayerDisplay() {
    final avatarSize = isPreview ? 50.0 : 90.0;

    return Container(
      width: avatarSize,
      height: avatarSize,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: _getAccentColor(),
          width: 3,
        ),
        boxShadow: [
          BoxShadow(
            color: _getPrimaryColor().withValues(alpha: 0.5),
            blurRadius: 16,
            spreadRadius: 2,
          ),
        ],
        color: AppTheme.cardDark,
      ),
      child: ClipOval(
        child: playerPhotoUrl != null
            ? Image.network(
                playerPhotoUrl!,
                fit: BoxFit.cover,
                errorBuilder: (_, e, st) => _buildPlaceholder(avatarSize),
              )
            : _buildPlaceholder(avatarSize),
      ),
    );
  }

  /// Placeholder quando não há foto do jogador.
  Widget _buildPlaceholder(double size) {
    IconData icon;
    switch (awardType) {
      case AwardType.topScorer:
        icon = Icons.sports_soccer;
        break;
      case AwardType.bestGoalkeeper:
        icon = Icons.sports_handball;
        break;
      case AwardType.bolaMurcha:
        icon = Icons.sentiment_dissatisfied;
        break;
    }

    return Center(
      child: Icon(
        icon,
        size: size * 0.5,
        color: _getAccentColor().withValues(alpha: 0.7),
      ),
    );
  }

  /// Padrão decorativo de fundo do banner.
  Widget _buildBackgroundPattern() {
    return Positioned.fill(
      child: CustomPaint(
        painter: _BannerPatternPainter(
          color: _getPrimaryColor().withValues(alpha: 0.08),
        ),
      ),
    );
  }
}

/// Painter que desenha um padrão decorativo no fundo do banner.
/// Cria círculos e linhas sutis para dar profundidade visual.
class _BannerPatternPainter extends CustomPainter {
  final Color color;

  _BannerPatternPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    // Círculos decorativos
    canvas.drawCircle(
      Offset(size.width * 0.1, size.height * 0.2),
      40,
      paint,
    );
    canvas.drawCircle(
      Offset(size.width * 0.9, size.height * 0.8),
      60,
      paint,
    );
    canvas.drawCircle(
      Offset(size.width * 0.5, size.height * 0.1),
      25,
      paint,
    );

    // Linhas diagonais sutis
    final linePaint = Paint()
      ..color = color
      ..strokeWidth = 0.8;

    for (int i = 0; i < 5; i++) {
      canvas.drawLine(
        Offset(size.width * (0.2 * i), 0),
        Offset(size.width * (0.2 * i) + 50, size.height),
        linePaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BannerPatternPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}
