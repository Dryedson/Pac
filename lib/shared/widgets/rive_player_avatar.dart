/// Widget de avatar com animação Rive (esqueletal profissional).
///
/// Carrega um personagem .riv com state machine de idle e sobrepõe
/// a foto do jogador como rosto circular na região da cabeça.
///
/// Hierarquia de renderização (Stack):
///   1. Sombra no chão (elipse animada)
///   2. Personagem Rive (corpo animado com ossos)
///   3. Face overlay (foto com filtro pop-art OU iniciais)
///   4. Badge de câmera (quando sem foto)
///
/// Fallback: quando o .riv não carrega, exibe o avatar estático
/// PNG (corpo chibi) como era antes.
///
/// Requisitos:
///   - Chamar `RiveNative.init()` no main.dart ANTES de usar este widget
///   - Arquivo `assets/rive/character.riv` presente no bundle
library;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:rive/rive.dart' as rive;
import 'package:pelada_dos_amigos_cristaos/app/theme.dart';
import 'package:pelada_dos_amigos_cristaos/features/players/models/player_model.dart';

class RivePlayerAvatar extends StatefulWidget {
  /// Jogador a ser representado pelo avatar
  final PlayerModel player;

  /// Tamanho total do avatar (largura e altura do corpo)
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

  const RivePlayerAvatar({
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
  State<RivePlayerAvatar> createState() => _RivePlayerAvatarState();
}

class _RivePlayerAvatarState extends State<RivePlayerAvatar>
    with SingleTickerProviderStateMixin {
  /// FileLoader do Rive — carrega o .riv do asset
  late final rive.FileLoader _fileLoader;

  /// Controlador para animação de tap bounce
  late final AnimationController _tapController;
  late final Animation<double> _tapScale;

  /// Filtro de cor para efeito cartoon no rosto
  /// Aumenta contraste + saturação para visual "pop-art/comic"
  static const ColorFilter _cartoonFilter = ColorFilter.matrix(<double>[
    1.4, -0.15, -0.05, 0, 10, // Canal R
    -0.1, 1.4, -0.1, 0, 10, // Canal G
    -0.05, -0.15, 1.4, 0, 10, // Canal B
    0, 0, 0, 1, 0, // Canal A (sem alteração)
  ]);

  /// Mapeamento de fallback — PNG estáticos por time
  static const Map<int, String> _teamAvatarAssets = {
    0: 'assets/avatars/avatar_blue.png',
    1: 'assets/avatars/avatar_red.png',
    2: 'assets/avatars/avatar_green.png',
    3: 'assets/avatars/avatar_yellow.png',
  };
  static const String _defaultAvatar = 'assets/avatars/avatar_default.png';
  static const String _goalkeeperAvatar = 'assets/avatars/avatar_goleiro.png';

  /// Path do asset PNG de fallback
  String get _fallbackAssetPath {
    if (widget.player.position == 'Goleiro') return _goalkeeperAvatar;
    return _teamAvatarAssets[widget.teamIndex] ?? _defaultAvatar;
  }

  @override
  void initState() {
    super.initState();

    // Carrega o arquivo .riv do personagem
    // Usa Factory.flutter para máxima compatibilidade (web + mobile)
    _fileLoader = rive.FileLoader.fromAsset(
      'assets/rive/character.riv',
      riveFactory: rive.Factory.flutter,
    );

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
    _fileLoader.dispose();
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
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _tapController,
          builder: (context, child) {
            final scale =
                _tapController.isAnimating ? _tapScale.value : 1.0;
            return Transform.scale(scale: scale, child: child);
          },
          child: _buildAvatarContent(color),
        ),
      ),
    );
  }

  /// Conteúdo do avatar: Rive body + face overlay + nome
  Widget _buildAvatarContent(Color color) {
    return SizedBox(
      width: widget.size,
      height: widget.showName ? widget.size * 1.25 : widget.size,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Avatar: Rive animação + face overlay + sombra
          SizedBox(
            width: widget.size,
            height: widget.size,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.topCenter,
              children: [
                // Sombra no chão — simula profundidade
                Positioned(
                  bottom: -widget.size * 0.01,
                  child: _buildGroundShadow(),
                ),
                // Corpo: animação Rive com fallback para PNG
                Positioned.fill(
                  child: _buildRiveCharacter(color),
                ),
                // Face overlay: foto com filtro cartoon ou iniciais
                Positioned(
                  top: widget.size * 0.02,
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
              padding: const EdgeInsets.only(top: 4),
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

  /// Personagem Rive com state machine automática.
  /// Quando o .riv falha ao carregar, exibe o PNG estático como fallback.
  Widget _buildRiveCharacter(Color color) {
    return rive.RiveWidgetBuilder(
      fileLoader: _fileLoader,
      builder: (context, state) => switch (state) {
        // Enquanto carrega, mostra o PNG estático como placeholder
        rive.RiveLoading() => _buildFallbackBody(color),
        // Se falhar, mantém o PNG estático
        rive.RiveFailed() => _buildFallbackBody(color),
        // Rive carregado — exibe a animação esqueletal
        rive.RiveLoaded() => rive.RiveWidget(
            controller: state.controller,
            fit: rive.Fit.contain,
          ),
      },
    );
  }

  /// Sombra elíptica no chão — dá sensação de profundidade
  Widget _buildGroundShadow() {
    return Container(
      width: widget.size * 0.45,
      height: widget.size * 0.06,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(widget.size * 0.03),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: widget.size * 0.08,
            spreadRadius: widget.size * 0.01,
          ),
        ],
      ),
    );
  }

  /// Fallback: imagem PNG estática do corpo chibi
  Widget _buildFallbackBody(Color color) {
    return Image.asset(
      _fallbackAssetPath,
      fit: BoxFit.contain,
      errorBuilder: (context, error, stackTrace) {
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
      },
    );
  }

  /// Rosto do jogador com filtro cartoon (pop-art).
  /// Quando sem foto, exibe iniciais do apelido.
  Widget _buildFaceOverlay(Color color) {
    final faceSize = widget.size * 0.48;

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

  /// Badge de câmera para indicar que pode adicionar foto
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
