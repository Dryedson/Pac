/// Tela para cadastrar um novo jogador na pelada.
/// Permite inserir nome, apelido, posição e foto opcional.
/// A foto pode ser tirada com a câmera ou selecionada da galeria.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:typed_data';
import 'package:pelada_dos_amigos_cristaos/app/theme.dart';
import 'package:pelada_dos_amigos_cristaos/features/players/providers/player_provider.dart';
import 'package:pelada_dos_amigos_cristaos/shared/services/avatar_ai_service.dart';

class AddPlayerScreen extends ConsumerStatefulWidget {
  const AddPlayerScreen({super.key});

  @override
  ConsumerState<AddPlayerScreen> createState() => _AddPlayerScreenState();
}

class _AddPlayerScreenState extends ConsumerState<AddPlayerScreen> {
  // Controladores dos campos de texto
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _nicknameController = TextEditingController();

  // Posição selecionada do jogador
  String _selectedPosition = 'Linha';

  // Foto selecionada (bytes para enviar ao Supabase)
  Uint8List? _photoBytes;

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
  void dispose() {
    _nameController.dispose();
    _nicknameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Novo Jogador'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Avatar preview com opção de adicionar foto
              _buildPhotoSelector(),
              const SizedBox(height: 16),

              // Botão de geração de avatar IA (só aparece se tem foto)
              if (_photoBytes != null) _buildAvatarGeneratorSection(),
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

              // Botão de salvar
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton.icon(
                  onPressed: _isSaving ? null : _savePlayer,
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
                    _isSaving ? 'Salvando...' : 'Salvar Jogador',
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

  /// Seletor de foto do jogador — exibe preview da foto original
  /// e, se houver avatar gerado, mostra o cartoon ao lado.
  Widget _buildPhotoSelector() {
    return GestureDetector(
      onTap: _showPhotoOptions,
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Foto original (pequena se tem avatar, normal se não)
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
                  image: _photoBytes != null
                      ? DecorationImage(
                          image: MemoryImage(_photoBytes!),
                          fit: BoxFit.cover,
                        )
                      : null,
                ),
                child: _photoBytes == null
                    ? const Icon(
                        Icons.camera_alt,
                        size: 40,
                        color: AppTheme.gold,
                      )
                    : null,
              ),
              // Avatar cartoon gerado (se existir)
              if (_avatarBytes != null) ...[
                const SizedBox(width: 16),
                // Seta indicando transformação
                const Icon(Icons.arrow_forward, color: AppTheme.gold, size: 20),
                const SizedBox(width: 16),
                // Preview do avatar cartoon (carrega via <img>, sem CORS)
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
                : (_photoBytes != null ? 'Trocar foto' : 'Adicionar foto'),
            style: TextStyle(
              color: _avatarBytes != null ? Colors.greenAccent : AppTheme.gold,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  /// Seção de geração de avatar IA — botão + loading + status
  Widget _buildAvatarGeneratorSection() {
    return Column(
      children: [
        // Botão de gerar avatar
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
                color: AppTheme.gold.withValues(alpha: 0.5),
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
        // Dica sobre a IA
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
    if (_photoBytes == null) return;

    setState(() => _isGeneratingAvatar = true);

    try {
      // Gera o avatar E baixa os bytes (evita CORS no Flutter Web)
      final avatarBytes = await AvatarAIService.generateCartoonAvatarBytes(
        photoBytes: _photoBytes!,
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

  /// Exibe opções para selecionar foto (câmera ou galeria).
  void _showPhotoOptions() {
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
                if (_photoBytes != null)
                  ListTile(
                    leading: const Icon(Icons.delete, color: Colors.red),
                    title: const Text('Remover Foto'),
                    onTap: () {
                      Navigator.pop(context);
                      setState(() => _photoBytes = null);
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
          _photoBytes = bytes;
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

  /// Valida o formulário e salva o jogador no Supabase.
  Future<void> _savePlayer() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      // Se tem avatar bytes (gerado por IA), envia esses; senão a foto original
      final photoOk = await ref.read(playersProvider.notifier).addPlayer(
            name: _nameController.text.trim(),
            nickname: _nicknameController.text.trim(),
            position: _selectedPosition,
            photoBytes: _avatarBytes ?? _photoBytes,
          );

      if (mounted) {
        // Mensagem de sucesso diferenciada: avisa se a foto não foi enviada
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              photoOk || _photoBytes == null
                  ? 'Jogador adicionado com sucesso!'
                  : 'Jogador salvo, mas a foto não foi enviada. '
                      'Verifique a conexão e tente atualizar a foto depois.',
            ),
            backgroundColor: photoOk || _photoBytes == null
                ? AppTheme.gold
                : Colors.orange,
            duration: Duration(
              seconds: photoOk || _photoBytes == null ? 2 : 5,
            ),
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
