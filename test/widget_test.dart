// Teste básico do app Pelada dos Amigos Cristãos.
// Verifica se o app inicializa corretamente.

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pelada_dos_amigos_cristaos/main.dart';

void main() {
  testWidgets('App inicializa corretamente', (WidgetTester tester) async {
    // Constrói o app com ProviderScope (necessário para Riverpod)
    await tester.pumpWidget(
      const ProviderScope(
        child: PeladaApp(),
      ),
    );

    // Verifica que o app renderizou sem erros
    expect(find.text('Pelada dos Amigos Cristãos'), findsOneWidget);
  });
}
