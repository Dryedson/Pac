/// Tela de celebração pós-pelada — exibe banners dos premiados em PageView.
/// Cada banner pode ser exportado individualmente ou todos de uma vez.
/// Usa RepaintBoundary + screenshot para captura de imagem.
/// Navega automaticamente após o salvamento das premiações.
library;

import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'dart:ui' as ui;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:pelada_dos_amigos_cristaos/app/theme.dart';
import 'package:pelada_dos_amigos_cristaos/features/awards/models/award_model.dart';
import 'package:pelada_dos_amigos_cristaos/features/players/models/player_model.dart';
import 'package:pelada_dos_amigos_cristaos/features/reports/widgets/award_banner_widget.dart';

/// Dados de um premiado para exibição no banner
class AwardData {
  final AwardType type;
  final PlayerModel player;
  final String? extraInfo;

  const AwardData({
    required this.type,
    required this.player,
    this.extraInfo,
  });
}

/// Tela full-screen de celebração com PageView de banners.
/// Recebe a lista de premiados e exibe um banner por página.
class AwardCelebrationScreen extends StatefulWidget {
  /// Lista de premiados a exibir
  final List<AwardData> awards;

  const AwardCelebrationScreen({super.key, required this.awards});

  @override
  State<AwardCelebrationScreen> createState() =>
      _AwardCelebrationScreenState();
}

class _AwardCelebrationScreenState extends State<AwardCelebrationScreen>
    with TickerProviderStateMixin {
  /// Controller do PageView para navegação entre banners
  late PageController _pageController;

  /// Página atual (para indicador de dots)
  int _currentPage = 0;

  /// GlobalKeys para captura de cada banner via RepaintBoundary
  late List<GlobalKey> _bannerKeys;

  /// Animação de entrada dos banners
  late AnimationController _entryController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

  /// Flag para indicar que está exportando
  bool _exporting = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();

    // Cria uma GlobalKey para cada banner (captura individual)
    _bannerKeys = List.generate(
      widget.awards.length,
      (_) => GlobalKey(),
    );

    // Animação de entrada — scale + fade
    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _scaleAnimation = Tween<double>(begin: 0.7, end: 1.0).animate(
      CurvedAnimation(parent: _entryController, curve: Curves.elasticOut),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _entryController, curve: Curves.easeOut),
    );

    // Inicia a animação de entrada
    _entryController.forward();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _entryController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundDark,
      appBar: AppBar(
        title: const Text('Premiações da Noite'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          // Botão para exportar todos os banners de uma vez
          if (widget.awards.length > 1)
            IconButton(
              icon: const Icon(Icons.share, color: AppTheme.gold),
              tooltip: 'Compartilhar Todos',
              onPressed: _exporting ? null : _shareAllBanners,
            ),
        ],
      ),
      body: Column(
        children: [
          // Título celebrativo
          _buildHeader(),

          // PageView com os banners
          Expanded(
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: ScaleTransition(
                scale: _scaleAnimation,
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: widget.awards.length,
                  onPageChanged: (index) {
                    setState(() => _currentPage = index);
                  },
                  itemBuilder: (context, index) {
                    final award = widget.awards[index];
                    return _buildBannerPage(award, index);
                  },
                ),
              ),
            ),
          ),

          // Indicador de página (dots) + botões de ação
          _buildBottomControls(),
        ],
      ),
    );
  }

  /// Cabeçalho celebrativo com ícone e texto
  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      child: Column(
        children: [
          const Icon(Icons.celebration, color: AppTheme.gold, size: 36),
          const SizedBox(height: 4),
          Text(
            'Pelada Encerrada!',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            'Deslize para ver os premiados',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Colors.grey,
                ),
          ),
        ],
      ),
    );
  }

  /// Página individual de banner com RepaintBoundary para captura
  Widget _buildBannerPage(AwardData award, int index) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Column(
        children: [
          // Banner capturável via RepaintBoundary
          Expanded(
            child: RepaintBoundary(
              key: _bannerKeys[index],
              child: AwardBannerWidget(
                awardType: award.type,
                playerName: award.player.nickname,
                playerPhotoUrl: award.player.photoUrl,
                extraInfo: award.extraInfo,
                isPreview: false,
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Botões de ação para este banner individual
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Botão baixar imagem
              _ActionButton(
                icon: Icons.download,
                label: 'Baixar',
                color: AppTheme.gold,
                onPressed: _exporting ? null : () => _saveBanner(index),
              ),
              const SizedBox(width: 16),
              // Botão compartilhar via WhatsApp
              _ActionButton(
                icon: Icons.chat,
                label: 'WhatsApp',
                color: const Color(0xFF25D366),
                onPressed: _exporting
                    ? null
                    : () => _shareBanner(index, via: 'whatsapp'),
              ),
              const SizedBox(width: 16),
              // Botão compartilhar via Instagram
              _ActionButton(
                icon: Icons.camera_alt,
                label: 'Instagram',
                color: const Color(0xFFE1306C),
                onPressed: _exporting
                    ? null
                    : () => _shareBanner(index, via: 'instagram'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Indicador de dots + botão de concluir
  Widget _buildBottomControls() {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
      child: Column(
        children: [
          // Dots indicadores de página
          if (widget.awards.length > 1)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(widget.awards.length, (index) {
                final isActive = index == _currentPage;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: isActive ? 24 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: isActive
                        ? AppTheme.gold
                        : Colors.grey.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(4),
                  ),
                );
              }),
            ),
          const SizedBox(height: 16),

          // Botão de concluir
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton.icon(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.check_circle),
              label: const Text(
                'Concluir',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.gold,
                foregroundColor: Colors.black,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // MÉTODOS DE EXPORTAÇÃO
  // ============================================================

  /// Captura o banner no índice especificado como imagem PNG.
  /// Usa RepaintBoundary para capturar exatamente o widget renderizado.
  Future<Uint8List?> _captureBanner(int index) async {
    try {
      final boundary = _bannerKeys[index].currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) return null;

      // Captura com resolução 3x para qualidade alta
      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      return byteData?.buffer.asUint8List();
    } catch (e) {
      debugPrint('Erro ao capturar banner: $e');
      return null;
    }
  }

  /// Retorna o nome do arquivo baseado no tipo de premiação
  String _getFileName(AwardType type) {
    switch (type) {
      case AwardType.topScorer:
        return 'artilheiro_da_noite';
      case AwardType.bestGoalkeeper:
        return 'melhor_goleiro';
      case AwardType.bolaMurcha:
        return 'bola_murcha';
    }
  }

  /// Salva o banner como imagem na galeria/diretório temporário
  Future<void> _saveBanner(int index) async {
    setState(() => _exporting = true);
    try {
      final bytes = await _captureBanner(index);
      if (bytes == null) {
        _showError('Não foi possível capturar o banner');
        return;
      }

      // Salva no diretório temporário
      final dir = await getTemporaryDirectory();
      final fileName = _getFileName(widget.awards[index].type);
      final file = File('${dir.path}/$fileName.png');
      await file.writeAsBytes(bytes);

      // Compartilha para que o usuário escolha onde salvar
      await Share.shareXFiles(
        [XFile(file.path)],
        text: 'Premiação - Pelada dos Amigos Cristãos',
      );
    } catch (e) {
      _showError('Erro ao salvar: $e');
    } finally {
      setState(() => _exporting = false);
    }
  }

  /// Compartilha um banner individual via WhatsApp ou Instagram
  Future<void> _shareBanner(int index, {required String via}) async {
    setState(() => _exporting = true);
    try {
      final bytes = await _captureBanner(index);
      if (bytes == null) {
        _showError('Não foi possível capturar o banner');
        return;
      }

      // Salva temporariamente
      final dir = await getTemporaryDirectory();
      final fileName = _getFileName(widget.awards[index].type);
      final file = File('${dir.path}/$fileName.png');
      await file.writeAsBytes(bytes);

      final award = widget.awards[index];
      final text =
          '${award.type == AwardType.topScorer ? "⚽ Artilheiro" : award.type == AwardType.bestGoalkeeper ? "🧤 Melhor Goleiro" : "😢 Bola Murcha"}'
          ' da Noite: ${award.player.nickname}!'
          '\n\nPelada dos Amigos Cristãos';

      // Compartilha com share_plus — o sistema operacional abre o app correto
      await Share.shareXFiles(
        [XFile(file.path)],
        text: text,
      );
    } catch (e) {
      _showError('Erro ao compartilhar: $e');
    } finally {
      setState(() => _exporting = false);
    }
  }

  /// Compartilha todos os banners de uma vez
  Future<void> _shareAllBanners() async {
    setState(() => _exporting = true);
    try {
      final dir = await getTemporaryDirectory();
      final files = <XFile>[];

      for (int i = 0; i < widget.awards.length; i++) {
        final bytes = await _captureBanner(i);
        if (bytes != null) {
          final fileName = _getFileName(widget.awards[i].type);
          final file = File('${dir.path}/$fileName.png');
          await file.writeAsBytes(bytes);
          files.add(XFile(file.path));
        }
      }

      if (files.isEmpty) {
        _showError('Não foi possível capturar os banners');
        return;
      }

      await Share.shareXFiles(
        files,
        text: 'Premiações da Noite — Pelada dos Amigos Cristãos',
      );
    } catch (e) {
      _showError('Erro ao compartilhar: $e');
    } finally {
      setState(() => _exporting = false);
    }
  }

  /// Exibe mensagem de erro via SnackBar
  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }
}

/// Botão de ação circular com ícone e label — usado nos banners.
/// Estilo compacto para caber 3 botões lado a lado.
class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback? onPressed;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.color,
    this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Botão circular com ícone
        Material(
          color: color.withValues(alpha: 0.15),
          shape: const CircleBorder(),
          child: InkWell(
            onTap: onPressed,
            customBorder: const CircleBorder(),
            child: Container(
              width: 52,
              height: 52,
              alignment: Alignment.center,
              child: Icon(icon, color: color, size: 24),
            ),
          ),
        ),
        const SizedBox(height: 6),
        // Label abaixo do botão
        Text(
          label,
          style: TextStyle(
            color: color,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
