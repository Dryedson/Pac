/// Serviço centralizado de conexão com o Supabase.
/// Gerencia a inicialização e fornece acesso ao cliente Supabase
/// em todo o app através do Riverpod.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:pelada_dos_amigos_cristaos/shared/constants/app_constants.dart';

/// Provider global que fornece acesso ao cliente Supabase.
/// Usado por todos os repositories para operações no banco de dados.
final supabaseClientProvider = Provider<SupabaseClient>((ref) {
  return Supabase.instance.client;
});

/// Classe responsável por inicializar a conexão com o Supabase.
/// Deve ser chamada no início do app (main.dart) antes de qualquer uso.
class SupabaseService {
  SupabaseService._();

  /// Inicializa o Supabase com as credenciais do .env.
  /// Valida se as credenciais foram injetadas via --dart-define-from-file.
  /// Deve ser chamado apenas uma vez, no início do app.
  static Future<void> initialize() async {
    final url = AppConstants.supabaseUrl;
    final anonKey = AppConstants.supabaseAnonKey;

    // Valida se as credenciais foram configuradas
    if (url.isEmpty || anonKey.isEmpty) {
      throw Exception(
        'Credenciais do Supabase não configuradas!\n'
        'Execute com: flutter run --dart-define-from-file=.env',
      );
    }

    await Supabase.initialize(
      url: url,
      anonKey: anonKey,
    );
  }

  /// Atalho para acessar o cliente Supabase de qualquer lugar
  static SupabaseClient get client => Supabase.instance.client;
}
