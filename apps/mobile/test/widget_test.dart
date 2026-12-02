import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:cutrogo_mobile/src/app.dart';
import 'package:cutrogo_mobile/src/screens/auth_screen.dart';
import 'package:cutrogo_mobile/src/screens/home_screen.dart';
import 'package:cutrogo_mobile/src/widgets/business_account_request_dialog.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('public navigation loads without Supabase credentials', (
    tester,
  ) async {
    await tester.pumpWidget(const CutroGoApp());
    await tester.pumpAndSettle();

    expect(find.text('CutroGo'), findsOneWidget);
    expect(find.text('Scopri Cutro'), findsOneWidget);
  });

  testWidgets('home search filters results while typing', (tester) async {
    await tester.pumpWidget(const CutroGoApp());
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'Cutro');
    await tester.pump();
    expect(find.text('Scopri Cutro'), findsNothing);
    expect(find.text('Risultati della ricerca'), findsNothing);

    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(find.text('Nessun risultato per «Cutro».'), findsOneWidget);
    expect(
      GoRouter.of(
        tester.element(find.byType(HomeScreen)),
      ).routeInformationProvider.value.uri.path,
      '/home',
    );

    await tester.enterText(find.byType(TextField).first, '');
    await tester.pumpAndSettle();
    expect(find.text('Scopri Cutro'), findsOneWidget);
  });

  testWidgets('device back from another section returns to home', (
    tester,
  ) async {
    await tester.pumpWidget(const CutroGoApp());
    await tester.pumpAndSettle();

    final navigationBar = tester.getRect(find.byType(NavigationBar));
    await tester.tapAt(
      Offset(
        navigationBar.left + navigationBar.width * .3,
        navigationBar.center.dy,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Backend non configurato'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.text('Scopri Cutro'), findsOneWidget);
  });

  testWidgets('discover provides a places map tab', (tester) async {
    await tester.pumpWidget(const CutroGoApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Scopri').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mappa'));
    await tester.pumpAndSettle();

    expect(find.byType(FlutterMap), findsOneWidget);
    expect(find.text('© OpenStreetMap contributors'), findsOneWidget);
    expect(find.text('Luoghi sulla mappa'), findsOneWidget);
    await tester.tap(find.byTooltip('Ingrandisci mappa'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Home').first);
    await tester.pumpAndSettle();
  });

  testWidgets('device back from a home detail returns without exit prompt', (
    tester,
  ) async {
    await tester.pumpWidget(const CutroGoApp());
    await tester.pumpAndSettle();

    final router = GoRouter.of(tester.element(find.byType(HomeScreen)));
    router.push('/detail/businesses/test-id');
    await tester.pumpAndSettle();
    expect(find.text('Dettaglio'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.text('Scopri Cutro'), findsOneWidget);
    expect(find.text('Vuoi uscire da CutroGo?'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('profile route has a matching navigation destination', (
    tester,
  ) async {
    await tester.pumpWidget(const CutroGoApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Profilo').first);
    await tester.pumpAndSettle();

    expect(find.text('Profilo'), findsNWidgets(2));
    expect(find.text('Accedi'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Tema'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Scuro'));
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.byType(NavigationBar))).brightness,
      Brightness.dark,
    );
    await tester.tap(find.text('Salva'));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.home_outlined));
    await tester.pumpAndSettle();
  });

  testWidgets('device back on home asks before exiting', (tester) async {
    await tester.pumpWidget(const CutroGoApp());
    await tester.pumpAndSettle();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.text('Vuoi uscire da CutroGo?'), findsOneWidget);
    await tester.tap(find.text('Annulla'));
    await tester.pumpAndSettle();
    expect(find.text('Vuoi uscire da CutroGo?'), findsNothing);
  });

  testWidgets('registration selects account type and asks business name', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('it'), Locale('en')],
        home: const AuthScreen(),
      ),
    );
    await tester.tap(find.text('Non hai un account? Crea un account'));
    await tester.pumpAndSettle();

    expect(find.text('Tipo di account'), findsOneWidget);
    await tester.tap(find.text('Attività o associazione'));
    await tester.pumpAndSettle();

    expect(find.text('Nome attività o associazione'), findsOneWidget);
  });

  testWidgets('business account dialog keeps its controller through closing', (
    tester,
  ) async {
    String? submittedName;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                submittedName = await showDialog<String>(
                  context: context,
                  builder: (_) => const BusinessAccountRequestDialog(),
                );
              },
              child: const Text('Apri richiesta'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Apri richiesta'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Bottega di Cutro');
    await tester.tap(find.text('Invia richiesta'));
    await tester.pumpAndSettle();

    expect(submittedName, 'Bottega di Cutro');
    expect(tester.takeException(), isNull);
  });
}
