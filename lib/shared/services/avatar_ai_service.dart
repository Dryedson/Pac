/// Serviço de IA para geração de avatares cartoon estilo Pixar/Disney 3D.
///
/// Abordagem em 2 passos (ambos GRATUITOS):
///   1. Google Gemini (free tier) → analisa a foto e descreve a aparência
///   2. Pollinations.ai (100% grátis, sem API key) → gera o avatar cartoon
///
/// Custo total: ZERO
/// Latência: ~15-30 segundos (5s Gemini + 10-25s Pollinations)
///
/// Requisitos:
///   - GEMINI_API_KEY no arquivo .env (grátis em https://ai.google.dev)
///   - Conexão com internet
library;

import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:pelada_dos_amigos_cristaos/shared/constants/app_constants.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AvatarAIService {
  AvatarAIService._();

  // ─── Configuração Gemini (Passo 1: análise de foto) ───

  /// URL base da API Gemini
  static const String _geminiBaseUrl =
      'https://generativelanguage.googleapis.com/v1beta';

  /// Modelo Gemini para análise de texto/imagem (grátis no free tier)
  static const String _geminiModel = 'gemini-2.5-flash';

  // ─── Configuração Pollinations (Passo 2: geração de imagem) ───

  /// URL base do Pollinations.ai — 100% grátis, sem API key
  /// Usa modelos FLUX para gerar imagens de alta qualidade
  static const String _pollinationsBaseUrl = 'https://image.pollinations.ai';

  /// Timeout para a análise da foto com Gemini
  static const Duration _geminiTimeout = Duration(seconds: 30);

  /// Timeout para download da imagem do Pollinations (pode levar 10-25s)
  static const Duration _pollinationsTimeout = Duration(seconds: 60);

  /// Gera um avatar cartoon 3D estilo Pixar a partir da foto do jogador.
  /// Retorna apenas a URL (para uso offline/referência).
  ///
  /// Passo 1: Gemini analisa a foto e descreve aparência (cabelo, pele, etc.)
  /// Passo 2: Monta URL do Pollinations.ai com a descrição
  ///
  /// NOTA: No Flutter Web, prefira [generateCartoonAvatarBytes] que também
  /// baixa os bytes (evita problemas de CORS com CanvasKit).
  static Future<String> generateCartoonAvatarUrl({
    required Uint8List photoBytes,
    String? playerName,
    String uniformColor = 'azul',
  }) async {
    final apiKey = _validateApiKey();

    debugPrint('[PAC-AI] ═══ Iniciando geração de avatar (2 passos) ═══');
    debugPrint('[PAC-AI] Tamanho da foto: ${photoBytes.length} bytes');

    try {
      // ─── PASSO 1: Gemini descreve a aparência da pessoa ───
      debugPrint('[PAC-AI] Passo 1/2: Analisando foto com Gemini...');
      final description = await _describePersonWithGemini(
        photoBytes: photoBytes,
        apiKey: apiKey,
      );
      debugPrint('[PAC-AI] Descrição obtida: $description');

      // ─── PASSO 2: Monta URL do Pollinations.ai ───
      debugPrint('[PAC-AI] Passo 2/2: Montando URL do avatar...');
      final avatarUrl = _buildPollinationsUrl(
        description: description,
        playerName: playerName,
        uniformColor: uniformColor,
      );
      debugPrint('[PAC-AI] ✅ URL gerada: ${avatarUrl.substring(0, 80)}...');

      return avatarUrl;
    } on AvatarAIException {
      rethrow;
    } catch (e) {
      throw AvatarAIException('Erro ao gerar avatar: $e');
    }
  }


  /// Gera o avatar cartoon E retorna os bytes da imagem.
  /// Retorna os bytes PNG/JPEG prontos para upload no Supabase Storage.
  ///
  /// Fluxo em 2 passos:
  ///   1. Gemini analisa foto → descrição textual da pessoa
  ///   2. Pollinations.ai gera imagem cartoon via:
  ///      - Web: Supabase Edge Function (proxy server-side, sem CORS)
  ///      - Mobile: GET direto ao Pollinations (sem CORS)
  ///
  /// A Edge Function 'generate-avatar' precisa estar deployada no Supabase.
  /// Deploy: supabase functions deploy generate-avatar --no-verify-jwt
  static Future<Uint8List> generateCartoonAvatarBytes({
    required Uint8List photoBytes,
    String? playerName,
    String uniformColor = 'azul',
  }) async {
    final apiKey = _validateApiKey();

    debugPrint('[PAC-AI] ═══ Iniciando geração de avatar (2 passos) ═══');
    debugPrint('[PAC-AI] Tamanho da foto: ${photoBytes.length} bytes');

    try {
      // ─── PASSO 1: Gemini descreve a aparência ───
      debugPrint('[PAC-AI] Passo 1/2: Analisando foto com Gemini...');
      final description = await _describePersonWithGemini(
        photoBytes: photoBytes,
        apiKey: apiKey,
      );
      debugPrint('[PAC-AI] Descrição obtida: $description');

      // ─── PASSO 2: Pollinations gera a imagem cartoon ───
      final prompt = _buildImagePrompt(
        description: description,
        playerName: playerName,
        uniformColor: uniformColor,
      );
      final seed = description.hashCode.abs() % 100000;

      debugPrint('[PAC-AI] Passo 2/2: Gerando imagem com Pollinations...');
      Uint8List imageBytes;

      if (kIsWeb) {
        // No Web, usa Supabase Edge Function como proxy (sem CORS)
        imageBytes = await _generateViaEdgeFunction(
          prompt: prompt,
          seed: seed,
        );
      } else {
        // No mobile, acessa Pollinations diretamente (sem CORS)
        imageBytes = await _downloadFromPollinations(
          prompt: prompt,
          seed: seed,
        );
      }

      debugPrint('[PAC-AI] ✅ Avatar gerado: ${imageBytes.length} bytes');
      return imageBytes;
    } on AvatarAIException {
      rethrow;
    } catch (e) {
      throw AvatarAIException('Erro ao gerar avatar: $e');
    }
  }

  /// Gera imagem via Supabase Edge Function (proxy server-side).
  /// Usado no Flutter Web para contornar CORS do Pollinations.
  /// A Edge Function 'generate-avatar' baixa a imagem server-side
  /// e retorna como base64 no JSON.
  static Future<Uint8List> _generateViaEdgeFunction({
    required String prompt,
    int seed = 42,
    int width = 512,
    int height = 512,
  }) async {
    debugPrint('[PAC-AI] Chamando Edge Function generate-avatar...');

    try {
      final response = await Supabase.instance.client.functions.invoke(
        'generate-avatar',
        body: {
          'prompt': prompt,
          'width': width,
          'height': height,
          'seed': seed,
        },
      );

      final data = response.data;

      if (data == null || data['error'] != null) {
        final error = data?['error'] ?? 'Resposta vazia da Edge Function';
        throw AvatarAIException('Edge Function: $error');
      }

      final base64Data = data['data'] as String?;
      if (base64Data == null || base64Data.isEmpty) {
        throw AvatarAIException('Edge Function retornou sem dados de imagem');
      }

      debugPrint('[PAC-AI] Edge Function retornou ${base64Data.length} chars base64');
      return base64Decode(base64Data);
    } on AvatarAIException {
      rethrow;
    } catch (e) {
      throw AvatarAIException(
        'Erro ao chamar Edge Function. '
        'Verifique se a função generate-avatar está deployada no Supabase. '
        'Deploy: supabase functions deploy generate-avatar --no-verify-jwt\n'
        'Erro: $e',
      );
    }
  }

  /// Fallback: download direto do Pollinations via GET.
  /// Funciona em mobile/desktop (sem CORS). NÃO funciona no Flutter Web.
  static Future<Uint8List> _downloadFromPollinations({
    required String prompt,
    int seed = 42,
  }) async {
    final encodedPrompt = Uri.encodeComponent(prompt);
    final url = '$_pollinationsBaseUrl/prompt/$encodedPrompt'
        '?width=512&height=512&nologo=true&nofeed=true&seed=$seed';

    debugPrint('[PAC-AI] GET Pollinations: ${url.substring(0, 80)}...');

    final response = await http
        .get(Uri.parse(url))
        .timeout(_pollinationsTimeout);

    if (response.statusCode != 200) {
      throw AvatarAIException(
        'Pollinations falhou (HTTP ${response.statusCode})',
      );
    }

    if (response.bodyBytes.isEmpty) {
      throw AvatarAIException('Pollinations retornou imagem vazia.');
    }

    return response.bodyBytes;
  }

  /// Valida se a API key do Gemini está configurada.
  /// Lança exceção com instruções se não estiver.
  static String _validateApiKey() {
    final apiKey = AppConstants.geminiApiKey;
    if (apiKey.isEmpty) {
      throw AvatarAIException(
        'GEMINI_API_KEY não configurada.\n'
        'Obtenha uma chave gratuita em https://ai.google.dev\n'
        'e adicione ao arquivo .env:\n'
        'GEMINI_API_KEY=sua_chave_aqui',
      );
    }
    return apiKey;
  }

  /// Verifica se a API key do Gemini está configurada
  static bool get isConfigured => AppConstants.geminiApiKey.isNotEmpty;

  // ═══════════════════════════════════════════════════════════
  // PASSO 1: Análise da foto com Gemini (FREE TIER)
  // ═══════════════════════════════════════════════════════════

  /// Envia a foto ao Gemini e pede uma descrição detalhada da aparência.
  /// Retorna uma string em inglês descrevendo: cabelo, pele, rosto, etc.
  static Future<String> _describePersonWithGemini({
    required Uint8List photoBytes,
    required String apiKey,
  }) async {
    final base64Photo = base64Encode(photoBytes);

    final response = await http
        .post(
          Uri.parse(
            '$_geminiBaseUrl/models/$_geminiModel:generateContent?key=$apiKey',
          ),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'contents': [
              {
                'parts': [
                  {
                    'text':
                        'Describe this person\'s physical appearance for an artist to draw a cartoon character. '
                            'Be specific about: hair color and style, skin tone, facial hair (beard/mustache), '
                            'eye shape, nose, whether they wear glasses, approximate age range, build. '
                            'Answer in English, maximum 3 sentences, only physical description, no names or opinions.'
                  },
                  {
                    'inlineData': {
                      'mimeType': 'image/jpeg',
                      'data': base64Photo,
                    },
                  },
                ],
              },
            ],
          }),
        )
        .timeout(_geminiTimeout);

    if (response.statusCode != 200) {
      final errorMsg = _tryParseError(response.body);
      throw AvatarAIException(
        'Erro ao analisar foto (Gemini ${response.statusCode}): $errorMsg',
      );
    }

    // Extrai o texto da resposta
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final candidates = data['candidates'] as List?;
    if (candidates == null || candidates.isEmpty) {
      throw AvatarAIException('Gemini não retornou descrição da foto.');
    }

    final content = candidates[0]['content'] as Map<String, dynamic>?;
    final parts = content?['parts'] as List?;
    if (parts == null || parts.isEmpty) {
      throw AvatarAIException('Resposta do Gemini sem conteúdo.');
    }

    final text = (parts[0] as Map<String, dynamic>)['text'] as String? ?? '';
    if (text.isEmpty) {
      throw AvatarAIException('Gemini retornou descrição vazia.');
    }

    return text.trim();
  }

  // ═══════════════════════════════════════════════════════════
  // PASSO 2: URL do Pollinations.ai (GRÁTIS, sem download)
  // ═══════════════════════════════════════════════════════════

  /// Monta a URL do Pollinations.ai para o avatar cartoon.
  /// A URL é usada diretamente pelo widget Image.network() / CachedNetworkImage,
  /// evitando problemas de CORS no Flutter Web.
  /// Com seed fixo (baseado no hash da descrição), a URL é determinística.
  static String _buildPollinationsUrl({
    required String description,
    String? playerName,
    String uniformColor = 'azul',
  }) {
    // Monta o prompt combinando a descrição da pessoa + estilo desejado
    final prompt = _buildImagePrompt(
      description: description,
      playerName: playerName,
      uniformColor: uniformColor,
    );

    // Codifica o prompt na URL (Pollinations usa URL encoding)
    final encodedPrompt = Uri.encodeComponent(prompt);

    // Seed baseado no hash da descrição — mesma pessoa = mesmo avatar
    final seed = description.hashCode.abs() % 100000;

    // URL completa — será carregada via <img> tag (sem CORS)
    return '$_pollinationsBaseUrl/prompt/$encodedPrompt'
        '?width=512&height=512&nologo=true&nofeed=true&seed=$seed';
  }

  /// Constrói o prompt de geração de imagem combinando
  /// a descrição física da pessoa com o estilo visual desejado.
  static String _buildImagePrompt({
    required String description,
    String? playerName,
    String uniformColor = 'azul',
  }) {
    return '3D Pixar Disney style cartoon character, full body, '
        'soccer futsal player standing on a soccer field, '
        'chibi proportions big head small body, '
        '$uniformColor color soccer uniform jersey shorts socks cleats, '
        'soccer ball at feet, confident pose hands on hips, '
        'warm studio lighting, simple blurred stadium background, '
        'IMPORTANT the character MUST look like this person: $description, '
        'high quality detailed 3D rendering, centered composition, '
        'cute adorable cartoon style'
        '${playerName != null ? ', jersey number 10' : ''}';
  }

  /// Gera uma URL de avatar cartoon GENÉRICO (sem foto base).
  /// Usado para jogadores que não têm foto — gera um personagem
  /// baseado na posição e no ID do jogador (seed determinístico).
  ///
  /// NÃO precisa de API key nem de foto — é instantâneo.
  static String buildGenericAvatarUrl({
    required String playerId,
    required String playerName,
    required String position,
    String uniformColor = 'azul',
  }) {
    // Mapeia posição do jogador para descrição em inglês
    final positionDesc = _positionMap[position] ?? 'midfielder soccer player';

    // Seed determinístico baseado no ID — mesmo jogador = mesmo avatar
    final seed = playerId.hashCode.abs() % 100000;

    final prompt = '3D Pixar Disney style cartoon character, full body, '
        '$positionDesc standing on a soccer field, '
        'chibi proportions big head small body, '
        '$uniformColor color soccer uniform jersey shorts socks cleats, '
        'soccer ball at feet, confident happy pose, '
        'warm studio lighting, simple blurred stadium background, '
        'high quality detailed 3D rendering, centered composition, '
        'cute adorable cartoon style, bright colors';

    final encodedPrompt = Uri.encodeComponent(prompt);
    return '$_pollinationsBaseUrl/prompt/$encodedPrompt'
        '?width=512&height=512&nologo=true&nofeed=true&seed=$seed';
  }

  /// Mapeamento de posições para descrições em inglês
  static const Map<String, String> _positionMap = {
    'Goleiro': 'goalkeeper with big gloves',
    'Linha': 'midfielder soccer player',
    'Fixo': 'strong defender soccer player',
    'Ala': 'fast wing player',
    'Pivô': 'forward striker soccer player',
  };

  /// Tenta extrair mensagem de erro do body da resposta
  static String _tryParseError(String body) {
    try {
      final data = jsonDecode(body) as Map<String, dynamic>;
      final error = data['error'] as Map<String, dynamic>?;
      return error?['message'] as String? ?? body;
    } catch (_) {
      return body.length > 200 ? '${body.substring(0, 200)}...' : body;
    }
  }
}

/// Exceção específica para erros na geração de avatar via IA.
/// Permite diferenciar erros de IA de outros erros no app.
class AvatarAIException implements Exception {
  final String message;
  const AvatarAIException(this.message);

  @override
  String toString() => message;
}
