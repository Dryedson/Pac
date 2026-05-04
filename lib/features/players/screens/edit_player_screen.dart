/// Tela para editar dados e foto de um jogador já cadastrado.
/// Reutiliza o mesmo padrão visual do AddPlayerScreen.
/// Pré-preenche os campos com os dados atuais do jogador.
/// Permite trocar a foto ou remover a existente.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'dart:typed_data';
import 'package:pelada_dos_amigos_cristaos/app/theme.dart';
import 'package:pelada_dos_amigos_cristaos/features/players/models/player_model.dart';
import 'package:pelada_dos_amigos_cristaos/features/players/providers/player_provider.dart';
import 'package:pelada_dos_amigos_cristaos/features/players/repository/player_repository.dart';
import 'package:pelada_dos_amigos_cristaos/shared/services/avatar_ai_service.dart';

class EditPlayerScreen extends ConsumerStatefulWidget {
  /// Jogador a ser editado — recebido via GoRouter extra
  final PlayerModel player;

  const EditPlayerScreen({super.key, required this.player});

  @override
  ConsumerState<EditPlayerScreen> createState() => _EditPlayerScreenState();
}

class _EditPlayerScreenState extends ConsumerState<EditPlayerScreen> {
  // Controladores dos campos de texto
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _nicknameController;

  // Posição selecionada do jogador
  late String _selectedPosition;

  // Foto nova selecionada (null = manter a atual)
  Uint8List? _newPhotoBytes;

  // Flag para indicar que o usuário removeu a foto existente
  bool _photoRemoved = false;

  // Bytes do avatar cartoon gerado pela IA (baixados do Pollinations.ai)
  // Salvos no Supabase Storage ao salvar o jogador
  Uint8List? _avatarBytes;

  // Flag de geração de avatar em progresso
  bool _isGeneratingAvatar = false;

  // Flag de salvamento em progresso
  bool _isSaving = false;

  // Posições disponíveis para seleção
  static const _positions = [
    'Goleiro',
    'Linha',
    'Fixo',
    'Ala',
    'Pivô',
  ];

  @override
  void initState() {
    super.initState();
    // Pré-preenche com os dados atuais do jogador
    _nameController = TextEditingController(text: widget.player.name);
    _nicknameController = TextEditingController(text: widget.player.nickname);
    _selectedPosition = widget.player.position;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _nicknameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Editar Jogador'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Preview da foto com opção de alterar
              _buildPhotoSelector(),
              const SizedBox(height: 16),

              // Botão de geração de avatar IA
              if (_newPhotoBytes != null || (widget.player.photoUrl != null && !_photoRemoved))
                _buildAvatarGeneratorSection(),
              const SizedBox(height: 24),

              // Campo: Nome completo
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Nome Completo',
                  prefixIcon: Icon(Icons.person),
                  hintText: 'Ex: João da Silva',
                ),
                textCapitalization: TextCapitalization.words,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Informe o nome do jogador';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Campo: Apelido (exibido no avatar)
              TextFormField(
                controller: _nicknameController,
                decoration: const InputDecoration(
                  labelText: 'Apelido',
                  prefixIcon: Icon(Icons.badge),
                  hintText: 'Ex: Joãozinho',
                ),
                textCapitalization: TextCapitalization.words,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Informe o apelido do jogador';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),

              // Seleção de posição
              Text(
                'Posição',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _positions.map((position) {
                  final isSelected = _selectedPosition == position;
                  return ChoiceChip(
                    label: Text(position),
                    selected: isSelected,
                    selectedColor: AppTheme.gold,
                    labelStyle: TextStyle(
                      color: isSelected ? Colors.white : Colors.grey,
                      fontWeight:
                          isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                    onSelected: (selected) {
                      if (selected) {
                        setState(() => _selectedPosition = position);
                      }
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 40),

              // Botão de salvar alterações
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton.icon(
                  onPressed: _isSaving ? null : _saveChanges,
                  icon: _isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.save),
                  label: Text(
                    _isSaving ? 'Salvando...' : 'Salvar Alterações',
                    style: const TextStyle(fontSize: 18),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Exibe a foto atual do jogador ou a nova selecionada.
  /// Se houver avatar cartoon gerado, mostra ao lado.
  Widget _buildPhotoSelector() {
    final hasNewPhoto = _newPhotoBytes != null;
    final hasExistingPhoto =
        widget.player.photoUrl != null && !_photoRemoved;

    return GestureDetector(
      onTap: _showPhotoOptions,
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Foto (menor se tem avatar gerado)
              Container(
                width: _avatarBytes != null ? 70 : 120,
                height: _avatarBytes != null ? 70 : 120,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppTheme.cardDark,
                  border: Border.all(
                    color: _avatarBytes != null
                        ? Colors.grey[600]!
                        : AppTheme.gold,
                    width: _avatarBytes != null ? 2 : 3,
                  ),
                  image: hasNewPhoto
                      ? DecorationImage(
                          image: MemoryImage(_newPhotoBytes!),
                          fit: BoxFit.cover,
                        )
                      : null,
                ),
                child: hasNewPhoto
                    ? null
                    : hasExistingPhoto
                        ? ClipOval(
                            child: CachedNetworkImage(
                              imageUrl: widget.player.photoUrl!,
                              fit: BoxFit.cover,
                              width: _avatarBytes != null ? 70 : 120,
                              height: _avatarBytes != null ? 70 : 120,
                              placeholder: (context, url) => const Center(
                                child: CircularProgressIndicator(
                                  color: AppTheme.gold,
                                  strokeWidth: 2,
                                ),
                              ),
                              errorWidget: (context, url, error) =>
                                  const Icon(Icons.broken_image,
                                      size: 40, color: Colors.grey),
                            ),
                          )
                        : const Icon(Icons.camera_alt,
                            size: 40, color: AppTheme.gold),
              ),
              // Avatar cartoon gerado (se existir)
              if (_avatarBytes != null) ...[
                const SizedBox(width: 16),
                const Icon(Icons.arrow_forward,
                    color: AppTheme.gold, size: 20),
                const SizedBox(width: 16),
                Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppTheme.gold, width: 3),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.gold.withValues(alpha: 0.3),
                        blurRadius: 12,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(13),
                    // Preview do avatar a partir dos bytes em memória
                    child: Image.memory(
                      _avatarBytes!,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _avatarBytes != null
                ? '✨ Avatar gerado!'
                : (hasNewPhoto || hasExistingPhoto
                    ? 'Trocar foto'
                    : 'Adicionar foto'),
            style: TextStyle(
              color:
                  _avatarBytes != null ? Colors.greenAccent : AppTheme.gold,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  /// Seção de geração de avatar IA
  Widget _buildAvatarGeneratorSection() {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          height: 48,
          child: OutlinedButton.icon(
            onPressed: _isGeneratingAvatar ? null : _generateAvatar,
            icon: _isGeneratingAvatar
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppTheme.gold,
                    ),
                  )
                : Icon(
                    _avatarBytes != null ? Icons.refresh : Icons.auto_awesome,
                    color: AppTheme.gold,
                  ),
            label: Text(
              _isGeneratingAvatar
                  ? 'Gerando avatar cartoon...'
                  : (_avatarBytes != null
                      ? 'Regenerar Avatar'
                      : '🎨 Gerar Avatar IA'),
              style: const TextStyle(color: AppTheme.gold, fontSize: 15),
            ),
            style: OutlinedButton.styleFrom(
              side: BorderSide(
                  color: AppTheme.gold.withValues(alpha: 0.5)),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ),
        if (!AvatarAIService.isConfigured)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              '⚠️ Configure GEMINI_API_KEY no .env para usar a IA',
              style: TextStyle(
                color: Colors.orange.withValues(alpha: 0.8),
                fontSize: 11,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        if (_isGeneratingAvatar)
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text(
              'A IA está criando seu avatar Pixar...\nIsso pode levar 10-20 segundos',
              style: TextStyle(color: Colors.grey, fontSize: 12),
              textAlign: TextAlign.center,
            ),
          ),
      ],
    );
  }

  /// Chama a API Gemini para gerar o avatar cartoon
  Future<void> _generateAvatar() async {
    // Precisa de foto base (nova ou existente) — aqui só funciona com nova
    if (_newPhotoBytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Selecione uma nova foto primeiro para gerar o avatar'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => _isGeneratingAvatar = true);

    try {
      // Gera o avatar E baixa os bytes (evita CORS no Flutter Web)
      final avatarBytes = await AvatarAIService.generateCartoonAvatarBytes(
        photoBytes: _newPhotoBytes!,
        playerName: _nicknameController.text.isNotEmpty
            ? _nicknameController.text.trim()
            : null,
      );

      if (mounted) {
        setState(() {
          _avatarBytes = avatarBytes;
          _isGeneratingAvatar = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✨ Avatar cartoon gerado com sucesso!'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isGeneratingAvatar = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao gerar avatar: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    }
  }

  /// Exibe opções para selecionar foto (câmera, galeria ou remover).
  void _showPhotoOptions() {
    final hasPhoto = _newPhotoBytes != null ||
        (widget.player.photoUrl != null && !_photoRemoved);

    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surfaceDark,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const Icon(Icons.camera_alt, color: AppTheme.gold),
                  title: const Text('Tirar Foto'),
                  onTap: () {
                    Navigator.pop(context);
                    _pickImage(ImageSource.camera);
                  },
                ),
                ListTile(
                  leading:
                      const Icon(Icons.photo_library, color: AppTheme.gold),
                  title: const Text('Galeria'),
                  onTap: () {
                    Navigator.pop(context);
                    _pickImage(ImageSource.gallery);
                  },
                ),
                // Opção de remover foto (se tiver alguma)
                if (hasPhoto)
                  ListTile(
                    leading: const Icon(Icons.delete, color: Colors.red),
                    title: const Text('Remover Foto'),
                    onTap: () {
                      Navigator.pop(context);
                      setState(() {
                        _newPhotoBytes = null;
                        _photoRemoved = true;
                      });
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Captura a imagem da câmera ou galeria.
  Future<void> _pickImage(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final image = await picker.pickImage(
        source: source,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 80, // Compressão para performance
      );

      if (image != null) {
        final bytes = await image.readAsBytes();
        setState(() {
          _newPhotoBytes = bytes;
          _photoRemoved = false;
          // Limpa avatar anterior quando troca a foto base
          _avatarBytes = null;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao selecionar foto: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  /// Salva as alterações do jogador no Supabase.
  /// Atualiza dados textuais e foto separadamente.
  Future<void> _saveChanges() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      final notifier = ref.read(playersProvider.notifier);

      // 1. Se tem foto nova, faz upload primeiro
      String? updatedPhotoUrl = widget.player.photoUrl;

      // Se tem avatar bytes (gerado por IA), faz upload desses; senão da foto nova
      if (_avatarBytes != null) {
        // Upload dos bytes do avatar cartoon para o Supabase Storage
        try {
          final repo = ref.read(playerRepositoryProvider);
          updatedPhotoUrl = await repo.uploadPlayerPhoto(
            widget.player.id,
            _avatarBytes!,
          );
          debugPrint('[PAC] Upload do avatar IA OK para jogador ${widget.player.id}');
        } catch (e) {
          debugPrint('[PAC] ERRO no upload do avatar IA: $e');
          // Continua salvando dados mesmo se o upload falhar
        }
      } else if (_newPhotoBytes != null) {
        // Upload da foto nova para o Supabase Storage
        try {
          await notifier.updatePlayerPhoto(
            widget.player.id,
            _newPhotoBytes!,
          );
          // Busca a URL atualizada do provider
          final updatedPlayers = ref.read(playersProvider).valueOrNull ?? [];
          final updated = updatedPlayers
              .where((p) => p.id == widget.player.id)
              .firstOrNull;
          updatedPhotoUrl = updated?.photoUrl ?? widget.player.photoUrl;
        } catch (e) {
          debugPrint('[PAC] ERRO ao atualizar foto: $e');
          // Continua salvando dados mesmo se a foto falhar
        }
      } else if (_photoRemoved) {
        // Usuário removeu a foto — salva com photoUrl null
        updatedPhotoUrl = null;
      }

      // 2. Atualiza os dados textuais do jogador
      final updatedPlayer = widget.player.copyWith(
        name: _nameController.text.trim(),
        nickname: _nicknameController.text.trim(),
        position: _selectedPosition,
        photoUrl: updatedPhotoUrl,
      );

      await notifier.updatePlayer(updatedPlayer);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Jogador atualizado com sucesso!'),
            backgroundColor: AppTheme.gold,
          ),
        );
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao salvar: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }
}
