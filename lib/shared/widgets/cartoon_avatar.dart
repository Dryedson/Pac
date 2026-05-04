/// Widget de avatar cartoon com animações Flutter.
///
/// Exibe o avatar cartoon gerado por IA (imagem completa de corpo inteiro)
/// com animações suaves de idle:
///   - Float: oscilação vertical sinusoidal (simula flutuação)
///   - Breathe: pulsação sutil de escala (simula respiração)
///   - Tap bounce: escala elástica ao tocar
///   - Sombra dinâmica no chão
///
/// Fallback: quando não há avatar (photoUrl == null), exibe
/// um círculo com as iniciais do jogador + ícone de câmera.
///
/// Performance: usa RepaintBoundary para isolar repaints de cada avatar.
/// Offset de fase único por jogador (baseado no ID) para evitar
/// movimentos sincronizados no grid.
library;

import 'dart:math';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:pelada_dos_amigos_cristaos/app/theme.dart';
import 'package:pelada_dos_amigos_cristaos/features/players/models/player_model.dart';
import 'package:pelada_dos_amigos_cristaos/shared/services/avatar_ai_service.dart';

class CartoonPlayerAvatar extends StatefulWidget {
  /// Jogador a ser representado pelo avatar
  final PlayerModel player;

  /// Tamanho total do avatar (largura)
  final double size;

  /// Cor do uniforme/time (para fallback visual)
  final Color? teamColor;

  /// Índice do time (0=Azul, 1=Vermelho, etc.)
  final int? teamIndex;

  /// Se deve exibir o apelido abaixo do avatar
  final bool showName;

  /// Callback ao tocar no avatar
  final VoidCallback? onTap;

  /// Se deve exibir indicador de "adicionar foto"
  final bool showAddPhotoHint;

  const CartoonPlayerAvatar({
    super.key,
    required this.player,
    this.size = 140,
    this.teamColor,
    this.teamIndex,
    this.showName = true,
    this.onTap,
    this.showAddPhotoHint = false,
  });

  @override
  State<CartoonPlayerAvatar> createState() => _CartoonPlayerAvatarState();
}

class _CartoonPlayerAvatarState extends State<CartoonPlayerAvatar>
    with TickerProviderStateMixin {
  /// Controlador da animação contínua (float + breathing)
  /// Duração de 3 segundos com repetição reversa (ida e volta)
  late final AnimationController _idleController;

  /// Controlador da animação de toque (bounce elástico)
  late final AnimationController _tapController;
  late final Animation<double> _tapScale;

  /// Offset de fase único por jogador — evita todos flutuarem sincronizados
  /// Calculado a partir do hashCode do ID do jogador
  late final double _phaseOffset;

  @override
  void initState() {
    super.initState();

    // Fase única baseada no ID do jogador (0.0 a 1.0)
    _phaseOffset = (widget.player.id.hashCode % 1000) / 1000.0;

    // Animação idle contínua: 3s ida + 3s volta
    _idleController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);

    // Animação de toque: bounce elástico em 400ms
    _tapController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );

    // Sequência de bounce: encolhe → estica → volta ao normal
    _tapScale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 1.0, end: 0.85)
            .chain(CurveTween(curve: Curves.easeIn)),
        weight: 25,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 0.85, end: 1.12)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 40,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 1.12, end: 1.0)
            .chain(CurveTween(curve: Curves.elasticOut)),
        weight: 35,
      ),
    ]).animate(_tapController);
  }

  @override
  void dispose() {
    _idleController.dispose();
    _tapController.dispose();
    super.dispose();
  }

  /// Dispara animação de bounce + callback externo ao tocar
  void _handleTap() {
    _tapController.forward(from: 0.0);
    widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _handleTap,
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: Listenable.merge([_idleController, _tapController]),
          builder: (context, child) {
            // Valor da animação com offset de fase único por jogador
            final t = (_idleController.value + _phaseOffset) % 1.0;

            // Float: oscilação vertical suave (amplitude proporcional ao tamanho)
            final floatOffset =
                sin(t * 2 * pi) * widget.size * 0.025;

            // Breathe: pulsação sutil de escala
            final breathScale = 1.0 + sin(t * 2 * pi) * 0.012;

            // Tap bounce: escala elástica ao tocar
            final tapScale =
                _tapController.isAnimating ? _tapScale.value : 1.0;

            // Sway: leve inclinação lateral (simula troca de peso)
            final swayAngle = sin(t * 2 * pi) * 0.015;

            return Transform.translate(
              offset: Offset(0, floatOffset),
              child: Transform.scale(
                scale: breathScale * tapScale,
                child: Transform.rotate(
                  angle: swayAngle,
                  child: child,
                ),
              ),
            );
          },
          child: _buildContent(),
        ),
      ),
    );
  }

  /// Conteúdo do avatar: imagem + sombra + nome
  Widget _buildContent() {
    return SizedBox(
      width: widget.size,
      height: widget.showName ? widget.size * 1.35 : widget.size * 1.1,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Avatar: imagem cartoon + sombra
          SizedBox(
            width: widget.size,
            height: widget.size,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                // Sombra no chão — dá sensação de profundidade
                Positioned(
                  bottom: -widget.size * 0.02,
                  child: _buildGroundShadow(),
                ),
                // Imagem do avatar cartoon — sempre exibe imagem
                // Se tem photoUrl salva, usa ela; senão gera URL genérica
                Positioned.fill(
                  child: _buildCartoonImage(),
                ),
                // Badge de câmera para adicionar foto
                if (widget.showAddPhotoHint &&
                    widget.player.photoUrl == null)
                  Positioned(
                    bottom: widget.size * 0.08,
                    right: widget.size * 0.12,
                    child: _buildCameraBadge(),
                  ),
              ],
            ),
          ),
          // Nome do jogador (apelido) com sombra de texto
          if (widget.showName)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                widget.player.nickname,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: widget.size * 0.1,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                  shadows: [
                    Shadow(
                      color: Colors.black.withValues(alpha: 0.6),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
            ),
        ],
      ),
    );
  }

  /// Resolve a URL da imagem do avatar:
  /// - Se o jogador tem photoUrl (salva via IA ou upload no Supabase), usa ela
  /// - Senão, no mobile gera URL genérica via Pollinations (baseada na posição)
  /// - No Web sem photoUrl, retorna null (mostra fallback com iniciais)
  ///   porque URLs do Pollinations via GET são bloqueadas por CORS no CanvasKit
  String? get _avatarImageUrl {
    if (widget.player.photoUrl != null) {
      return widget.player.photoUrl!;
    }
    // No Web, sem photoUrl salva não tenta Pollinations (CORS 403)
    // Mostra fallback com iniciais em vez de imagem quebrada
    if (kIsWeb) return null;
    // No mobile, URL genérica determinística — mesmo jogador = mesma imagem
    return AvatarAIService.buildGenericAvatarUrl(
      playerId: widget.player.id,
      playerName: widget.player.nickname,
      position: widget.player.position,
    );
  }

  /// Imagem do avatar cartoon (Image.network para compatibilidade com Web).
  /// Usa Image.network em vez de CachedNetworkImage porque:
  ///   - Melhor compatibilidade com Flutter Web (sem problemas de CORS)
  ///   - Suporta URLs do Pollinations.ai que demoram 10-25s para gerar
  ///   - loadingBuilder nativo do Flutter, sem dependência de cache layer
  Widget _buildCartoonImage() {
    final imageUrl = _avatarImageUrl;

    // Se não tem URL (web sem photoUrl salva), mostra fallback com iniciais
    if (imageUrl == null) {
      return _buildFallbackAvatar(widget.teamColor ?? AppTheme.gold);
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.size * 0.12),
      child: Image.network(
        imageUrl,
        fit: BoxFit.cover,
        width: widget.size,
        height: widget.size,
        // Placeholder enquanto a imagem carrega (Pollinations pode demorar ~10-25s)
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return _buildLoadingPlaceholder();
        },
        // Se falhar, mostra fallback com iniciais
        errorBuilder: (context, error, stack) =>
            _buildFallbackAvatar(widget.teamColor ?? AppTheme.gold),
      ),
    );
  }

  /// Placeholder de carregamento com iniciais + spinner
  Widget _buildLoadingPlaceholder() {
    final initials = widget.player.nickname.length >= 2
        ? widget.player.nickname.substring(0, 2).toUpperCase()
        : widget.player.nickname.toUpperCase();

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.cardDark,
        borderRadius: BorderRadius.circular(widget.size * 0.12),
        border: Border.all(
          color: AppTheme.gold.withValues(alpha: 0.3),
          width: 1.5,
        ),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Iniciais enquanto carrega
            Text(
              initials,
              style: TextStyle(
                fontSize: widget.size * 0.22,
                fontWeight: FontWeight.w900,
                color: AppTheme.gold.withValues(alpha: 0.6),
              ),
            ),
            SizedBox(height: widget.size * 0.04),
            // Spinner compacto
            SizedBox(
              width: widget.size * 0.15,
              height: widget.size * 0.15,
              child: const CircularProgressIndicator(
                color: AppTheme.gold,
                strokeWidth: 2,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Avatar fallback quando não há foto/avatar gerado.
  /// Exibe círculo com iniciais do apelido e gradiente de cor.
  Widget _buildFallbackAvatar(Color color) {
    final initials = widget.player.nickname.length >= 2
        ? widget.player.nickname.substring(0, 2).toUpperCase()
        : widget.player.nickname.toUpperCase();

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(widget.size * 0.12),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            color.withValues(alpha: 0.7),
            color.withValues(alpha: 0.95),
          ],
        ),
        border: Border.all(
          color: AppTheme.gold.withValues(alpha: 0.4),
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.3),
            blurRadius: 12,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Ícone de futebol pequeno
            Icon(
              Icons.sports_soccer,
              size: widget.size * 0.18,
              color: Colors.white.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 4),
            // Iniciais do jogador
            Text(
              initials,
              style: TextStyle(
                fontSize: widget.size * 0.28,
                fontWeight: FontWeight.w900,
                color: Colors.white,
                letterSpacing: 2,
                shadows: [
                  Shadow(
                    color: Colors.black.withValues(alpha: 0.4),
                    blurRadius: 6,
                    offset: const Offset(1, 2),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Sombra elíptica no chão — dá sensação de profundidade e flutuação
  Widget _buildGroundShadow() {
    return Container(
      width: widget.size * 0.5,
      height: widget.size * 0.06,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(widget.size * 0.03),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: widget.size * 0.08,
            spreadRadius: widget.size * 0.01,
          ),
        ],
      ),
    );
  }

  /// Badge de câmera para indicar que pode adicionar foto
  Widget _buildCameraBadge() {
    return Container(
      padding: EdgeInsets.all(widget.size * 0.03),
      decoration: BoxDecoration(
        color: AppTheme.gold,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.black, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.4),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Icon(
        Icons.auto_awesome,
        size: widget.size * 0.1,
        color: Colors.black,
      ),
    );
  }
}
