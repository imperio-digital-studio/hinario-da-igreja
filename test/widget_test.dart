import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:hinario_da_igreja/main.dart';
import 'package:hinario_da_igreja/data/hinos.dart';

void main() {
  test('corpus tem hinos com numero, titulo e letra', () {
    expect(hinos.length, greaterThanOrEqualTo(24));
    for (final h in hinos) {
      expect(h.titulo, isNotEmpty);
      expect(h.letra.length, greaterThan(80));
      expect(h.fonte, isNotEmpty);
    }
    final numeros = hinos.map((h) => h.numero).toSet();
    expect(numeros.length, hinos.length);
  });

  test('busca sem acento', () {
    expect(semAcento('Coração À Deus'), 'coracao a deus');
  });

  testWidgets('tela inicial mostra app e doacao', (tester) async {
    await tester.pumpWidget(ChangeNotifierProvider(
      create: (_) => AjustesProvider(),
      child: const HinarioApp(),
    ));
    await tester.pump();
    expect(find.text('Hino Pentecostal'), findsWidgets);
    expect(find.textContaining('Apoiar o app'), findsOneWidget);
    expect(find.bySemanticsLabel('Logo da Império Digital'), findsWidgets);
  });
}
