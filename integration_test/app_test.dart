import 'package:flutter_test/flutter_test.dart';
import 'package:groovy_music_player/main.dart' as app;
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<void> settle(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 600));
  }

  testWidgets('app boots into the shell and navigates core tabs', (
    tester,
  ) async {
    await app.main();
    await settle(tester);

    final skip = find.text('Skip');
    if (skip.evaluate().isNotEmpty) {
      await tester.tap(skip);
      await settle(tester);
    }

    expect(find.text('Home'), findsWidgets);
    expect(find.text('Library'), findsWidgets);

    await tester.tap(find.text('Library').last);
    await settle(tester);
    expect(find.text('Songs'), findsWidgets);

    await tester.tap(find.text('Search').last);
    await settle(tester);
    expect(find.text('Search'), findsWidgets);

    await tester.tap(find.text('Settings').last);
    await settle(tester);
    expect(find.textContaining('Appearance'), findsWidgets);
  });

  testWidgets('search and empty states respond without a library', (
    tester,
  ) async {
    await app.main();
    await settle(tester);

    final skip = find.text('Skip');
    if (skip.evaluate().isNotEmpty) {
      await tester.tap(skip);
      await settle(tester);
    }

    await tester.tap(find.text('Search').last);
    await settle(tester);
    await tester.enterText(find.byType(TextField).first, 'nothing here');
    await tester.pump(const Duration(milliseconds: 400));
    await settle(tester);
    expect(find.byType(Scaffold), findsWidgets);
  });
}
