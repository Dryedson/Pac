/// Widget do avatar ANIMADO de jogador de futebol estilo cartoon/chibi.
///
/// Animações incluídas:
///   - Float idle: o boneco flutua suavemente (onda senoidal vertical)
///   - Breathing: escala sutil que simula respiração
///   - Tap bounce: efeito elástico ao tocar no avatar
///
/// Cada jogador tem um offset de fase único (baseado no hash do ID),
/// evitando que todos os avatares se movam em sincronia.
///
/// A foto do rosto recebe um filtro de alto contraste + saturação
/// para criar um efeito visual "cartoon/pop-art" que combine com o corpo chibi.
///
/// Arquivos de imagem necessários em assets/avatars/:
///   - avatar_blue.png   (time Azul)
///   - avatar_red.png    (time Vermelho)
///   - avatar_green.png  (time Verde)
///   - avatar_yellow.png (time Amarelo)
///   - avatar_default.png (sem time / neutro)
///   - avatar_goleiro.png (goleiro — usado quando position == 'Goleiro')
library;

import 'dart:math';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:pelada_dos_amigos_cristaos/app/theme.dart';
import 'package:pelada_dos_amigos_cristaos/features/players/models/player_model.dart';

class PlayerAvatar extends StatefulWidget {
  /// Jogador a ser representado pelo avatar
  final PlayerModel player;

  /// Tamanho total do avatar (altura)
  final double size;

  /// Cor do uniforme do jogador (cor do time)
  final Color? teamColor;

  /// Índice do time (0=Azul, 1=Vermelho, 2=Verde, 3=Amarelo)
  final int? teamIndex;

  /// Se deve exibir o nome abaixo do avatar
  final bool showName;

  /// Callback ao tocar no avatar
  final VoidCallback? onTap;

  /// Se deve exibir indicador de "adicionar foto"
  final bool showAddPhotoHint;

  const PlayerAvatar({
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
  State<PlayerAvatar> createState() => _PlayerAvatarState();
}

class _PlayerAvatarState extends State<PlayerAvatar>
    with TickerProviderStateMixin {
  // Controlador da animação contínua (float + breathing)
  late final AnimationController _idleController;

  // Controlador da animação de toque (bounce elástico)
  late final AnimationController _tapController;

  // Curva de bounce ao tocar — encolhe → estica → volta
  late final Animation<double> _tapScale;

  // Offset de fase único por jogador — evita sincronia entre avatares
  late final double _phaseOffset;

  /// Mapeamento do índice do time para o arquivo PNG
  static const Map<int, String> _teamAvatarAssets = {
    0: 'assets/avatars/avatar_blue.png',
    1: 'assets/avatars/avatar_red.png',
    2: 'assets/avatars/avatar_green.png',
    3: 'assets/avatars/avatar_yellow.png',
  };
  static const String _defaultAvatar = 'assets/avatars/avatar_default.png';
  static const String _goalkeeperAvatar = 'assets/avatars/avatar_goleiro.png';

  /// Filtro de cor para efeito cartoon no rosto.
  /// Aumenta contraste + saturação para visual "pop-art/comic"
  /// que combine com o estilo chibi do corpo.
  static const ColorFilter _cartoonFilter = ColorFilter.matrix(<double>[
    1.4, -0.15, -0.05, 0, 10, // Canal R
    -0.1, 1.4, -0.1, 0, 10, // Canal G
    -0.05, -0.15, 1.4, 0, 10, // Canal B
    0, 0, 0, 1, 0, // Canal A (sem alteração)
  ]);

  /// Retorna o path do asset baseado na posição e no time
  String get _avatarAssetPath {
    if (widget.player.position == 'Goleiro') return _goalkeeperAvatar;
    return _teamAvatarAssets[widget.teamIndex] ?? _defaultAvatar;
  }

  @override
  void initState() {
    super.initState();

    // Fase baseada no hash do ID — gera valor 0.0 a 1.0 único por jogador
    _phaseOffset = (widget.player.id.hashCode.abs() % 1000) / 1000.0;

    // Animação idle: ciclo contínuo de 3s para float + breathing
    _idleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000),
    )..repeat();

    // Animação de toque: bounce elástico em 400ms
    _tapController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );

    // Sequência de bounce: encolhe → estica → volta ao normal
    _tapScale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 1.0, end: 0.88)
            .chain(CurveTween(curve: Curves.easeIn)),
        weight: 25,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 0.88, end: 1.1)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 40,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 1.1, end: 1.0)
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
    final color = widget.teamColor ?? Colors.grey[700]!;

    return GestureDetector(
      onTap: _handleTap,
      // RepaintBoundary isola o repaint deste avatar (performance)
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: Listenable.merge([_idleController, _tapController]),
          builder: (context, child) {
            // Progresso do ciclo idle (0.0 → 1.0)
            final t = _idleController.value;

            // Float vertical: onda senoidal com fase única por jogador
            final floatY =
                sin((t + _phaseOffset) * 2 * pi) * (widget.size * 0.025);

            // Breathing: escala sutil pulsante (frequência ligeiramente diferente)
            final breathScale =
                1.0 + sin((t + _phaseOffset) * 2 * pi * 0.7) * 0.012;

            // Scale de bounce ao tocar (1.0 quando não está animando)
            final tapScaleValue =
                _tapController.isAnimating ? _tapScale.value : 1.0;

            return Transform.translate(
              offset: Offset(0, floatY),
              child: Transform.scale(
                scale: breathScale * tapScaleValue,
                child: child,
              ),
            );
          },
          // child fixo — não reconstrói a cada frame da animação
          child: _buildAvatarContent(color),
        ),
      ),
    );
  }

  /// Conteúdo do avatar: corpo PNG + rosto + sombra + nome
  Widget _buildAvatarContent(Color color) {
    return SizedBox(
      width: widget.size,
      height: widget.showName ? widget.size * 1.18 : widget.size,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Avatar completo: sombra + corpo PNG + foto sobreposta
          SizedBox(
            width: widget.size,
            height: widget.size,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.topCenter,
              children: [
                // Sombra no chão — simula profundidade do float
                Positioned(
                  bottom: -widget.size * 0.02,
                  child: _buildGroundShadow(),
                ),
                // Imagem PNG do corpo cartoon
                Positioned.fill(
                  child: _buildBodyImage(color),
                ),
                // Foto do jogador sobreposta na cabeça
                Positioned(
                  top: widget.size * 0.01,
                  child: _buildFaceOverlay(color),
                ),
                // Badge de câmera para adicionar foto
                if (widget.showAddPhotoHint &&
                    widget.player.photoUrl == null)
                  Positioned(
                    top: widget.size * 0.35,
                    right: widget.size * 0.18,
                    child: _buildCameraBadge(),
                  ),
              ],
            ),
          ),
          // Nome do jogador (apelido) com sombra de texto
          if (widget.showName)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                widget.player.nickname,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: widget.size * 0.095,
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

  /// Sombra elíptica no "chão" — dá sensação de que o boneco flutua
  Widget _buildGroundShadow() {
    return Container(
      width: widget.size * 0.45,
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

  /// Imagem PNG do corpo cartoon do jogador
  Widget _buildBodyImage(Color color) {
    return Image.asset(
      _avatarAssetPath,
      fit: BoxFit.contain,
      errorBuilder: (context, error, stackTrace) {
        return _buildFallbackBody(color);
      },
    );
  }

  /// Fallback visual quando imagens PNG não estão disponíveis
  Widget _buildFallbackBody(Color color) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SizedBox(height: widget.size * 0.35),
        Icon(
          Icons.sports_soccer,
          size: widget.size * 0.35,
          color: color.withValues(alpha: 0.4),
        ),
      ],
    );
  }

  /// Rosto do jogador com filtro cartoon (pop-art).
  /// Quando sem foto, exibe iniciais do apelido.
  Widget _buildFaceOverlay(Color color) {
    final faceSize = widget.size * 0.52;

    return Container(
      width: faceSize,
      height: faceSize,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          // Sombra de profundidade
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.4),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
          // Glow sutil dourado ao redor do rosto
          BoxShadow(
            color: AppTheme.gold.withValues(alpha: 0.15),
            blurRadius: 12,
            spreadRadius: 2,
          ),
        ],
        // Borda estilo cartoon (escura grossa)
        border: Border.all(
          color: const Color(0xFF2A2A2A),
          width: widget.size * 0.022,
        ),
      ),
      child: ClipOval(
        child: widget.player.photoUrl != null
            // Foto com filtro cartoon aplicado
            ? ColorFiltered(
                colorFilter: _cartoonFilter,
                child: CachedNetworkImage(
                  imageUrl: widget.player.photoUrl!,
                  fit: BoxFit.cover,
                  width: faceSize,
                  height: faceSize,
                  placeholder: (context, url) =>
                      _buildInitialsCircle(faceSize, color),
                  errorWidget: (context, url, error) =>
                      _buildInitialsCircle(faceSize, color),
                ),
              )
            : _buildInitialsCircle(faceSize, color),
      ),
    );
  }

  /// Círculo com iniciais do jogador — exibido quando não há foto
  Widget _buildInitialsCircle(double faceSize, Color color) {
    final initials = widget.player.nickname.length >= 2
        ? widget.player.nickname.substring(0, 2).toUpperCase()
        : widget.player.nickname.toUpperCase();

    return Container(
      width: faceSize,
      height: faceSize,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            color.withValues(alpha: 0.8),
            color,
          ],
        ),
      ),
      child: Center(
        child: Text(
          initials,
          style: TextStyle(
            fontSize: faceSize * 0.38,
            fontWeight: FontWeight.w900,
            color: Colors.white,
            letterSpacing: 1,
            shadows: [
              Shadow(
                color: Colors.black.withValues(alpha: 0.3),
                blurRadius: 4,
                offset: const Offset(1, 1),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Badge de câmera pulsante para indicar que pode adicionar foto
  Widget _buildCameraBadge() {
    return Container(
      padding: EdgeInsets.all(widget.size * 0.025),
      decoration: BoxDecoration(
        color: AppTheme.gold,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.black, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Icon(
        Icons.camera_alt,
        size: widget.size * 0.08,
        color: Colors.black,
      ),
    );
  }
}
