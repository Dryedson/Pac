// Ponto de entrada principal do aplicativo Pelada dos Amigos Cristãos.
// Inicializa o Supabase, configura o Riverpod como state management
// e aplica o tema escuro customizado com Material 3.
//
// Fluxo de inicialização:
// 1. WidgetsFlutterBinding.ensureInitialized()
// 2. Supabase.initialize() — conexão com o backend
// 3. Intl — locale pt_BR para formatação de datas
// 4. runApp com ProviderScope (Riverpod)

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:rive/rive.dart' as rive;
import 'package:pelada_dos_amigos_cristaos/app/router.dart';
import 'package:pelada_dos_amigos_cristaos/app/theme.dart';
import 'package:pelada_dos_amigos_cristaos/shared/services/supabase_service.dart';

void main() async {
  // Garante que os bindings do Flutter estão inicializados
  WidgetsFlutterBinding.ensureInitialized();

  // Inicializa formatação de datas em português do Brasil
  await initializeDateFormatting('pt_BR', null);

  // Inicializa o runtime Rive para animações esqueletais
  try {
    await rive.RiveNative.init();
  } catch (e) {
    debugPrint('⚠️ Rive não inicializado: $e');
  }

  // Inicializa a conexão com o Supabase
  // NOTA: Configure as credenciais em app_constants.dart antes de usar
  try {
    await SupabaseService.initialize();
  } catch (e) {
    // Se o Supabase não estiver configurado, o app ainda funciona
    // mas sem persistência de dados (útil durante desenvolvimento)
    debugPrint('⚠️ Supabase não inicializado: $e');
  }

  // Inicia o app com ProviderScope do Riverpod na raiz
  runApp(
    const ProviderScope(
      child: PeladaApp(),
    ),
  );
}

/// Widget raiz do aplicativo.
/// Configura o MaterialApp com GoRouter para navegação
/// e aplica o tema escuro personalizado.
class PeladaApp extends StatelessWidget {
  const PeladaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      // Configuração básica do app
      title: 'Pelada dos Amigos Cristãos',
      debugShowCheckedModeBanner: false,

      // Tema escuro customizado com verde campo e dourado
      theme: AppTheme.darkTheme,

      // GoRouter para navegação declarativa
      routerConfig: appRouter,
    );
  }
}
