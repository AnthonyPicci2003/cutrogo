import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:cutrogo_mobile/src/app.dart';
import 'package:cutrogo_mobile/src/screens/auth_screen.dart';
import 'package:cutrogo_mobile/src/screens/home_screen.dart';
import 'package:cutrogo_mobile/src/screens/list_screen.dart';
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
    final semantics = tester.ensureSemantics();
    expect(
      find.bySemanticsLabel('Mappa interattiva dei luoghi di Cutro'),
      findsOneWidget,
    );
    await tester.tap(find.byTooltip('Ingrandisci mappa'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    semantics.dispose();
    await tester.tap(find.text('Home').first);
    await tester.pumpAndSettle();
  });

  testWidgets('map controls fit a compact screen with larger text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 720);
    tester.view.devicePixelRatio = 1;
    tester.binding.platformDispatcher.textScaleFactorTestValue = 1.4;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(
      tester.binding.platformDispatcher.clearTextScaleFactorTestValue,
    );

    await tester.pumpWidget(const CutroGoApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Scopri').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mappa'));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Ingrandisci mappa'), findsOneWidget);
    await tester.tap(find.byTooltip('Ingrandisci mappa'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Home').first);
    await tester.pumpAndSettle();
  });

  testWidgets('map loads the next page of places when requested', (
    tester,
  ) async {
    final firstPage = List.generate(
      50,
      (index) => <String, dynamic>{
        'id': 'place-$index',
        'name': 'Luogo $index',
        'latitude': 39.034 + index * .0001,
        'longitude': 16.985 + index * .0001,
      },
    );
    final future = Future.value(firstPage);
    var additionalPlaces = <Map<String, dynamic>>[];
    var hasMore = true;
    var loadMoreCalls = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => PlacesMapTab(
              future: future,
              additionalPlaces: additionalPlaces,
              hasMore: hasMore,
              isLoadingMore: false,
              onLoadMore: (loadedCount) async {
                expect(loadedCount, 50);
                loadMoreCalls++;
                setState(() {
                  additionalPlaces = [
                    {
                      'id': 'place-50',
                      'name': 'Luogo 50',
                      'latitude': 39.04,
                      'longitude': 16.99,
                    },
                  ];
                  hasMore = false;
                });
              },
              onRetry: () {},
              tileProvider: _AssetTileProvider(),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('50 luoghi caricati'), findsOneWidget);
    final loadMoreButton = tester.widget<OutlinedButton>(
      find.widgetWithText(OutlinedButton, 'Carica altri luoghi'),
    );
    loadMoreButton.onPressed!();
    await tester.pumpAndSettle();

    expect(loadMoreCalls, 1);
    expect(find.text('51 luoghi caricati'), findsOneWidget);
    expect(find.bySemanticsLabel('Apri Luogo 50'), findsOneWidget);
    expect(find.text('Carica altri luoghi'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('map reports tile failures and offers an accessible retry', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PlacesMapTab(
            future: Future.value(const []),
            additionalPlaces: const [],
            hasMore: false,
            isLoadingMore: false,
            onLoadMore: (_) async {},
            onRetry: () {},
            tileProvider: _FailingTileProvider(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Alcune tessere della mappa non sono state caricate. Controlla la connessione.',
      ),
      findsOneWidget,
    );
    expect(find.text('Riprova'), findsOneWidget);
    await tester.tap(find.text('Riprova'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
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
    await tester.tap(find.text('Invia richiesta'));
    await tester.pumpAndSettle();
    expect(
      find.text('Inserisci il nome dell’attività o associazione.'),
      findsOneWidget,
    );
    expect(submittedName, isNull);

    await tester.enterText(find.byType(TextField), 'Bottega di Cutro');
    await tester.tap(find.text('Invia richiesta'));
    await tester.pumpAndSettle();

    expect(submittedName, 'Bottega di Cutro');
    expect(tester.takeException(), isNull);
  });
}

class _FailingTileProvider extends TileProvider {
  bool _hasFailed = false;

  @override
  ImageProvider<Object> getImage(
    TileCoordinates coordinates,
    TileLayer options,
  ) {
    if (!_hasFailed) {
      _hasFailed = true;
      return _FailingImageProvider();
    }
    return const AssetImage('assets/cutrogo-icon-192.png');
  }
}

class _FailingImageProvider extends ImageProvider<_FailingImageProvider> {
  @override
  ImageStreamCompleter loadImage(
    _FailingImageProvider key,
    ImageDecoderCallback decode,
  ) => _FailingImageStreamCompleter();

  @override
  Future<_FailingImageProvider> obtainKey(ImageConfiguration _) =>
      Future.error(StateError('Offline'));
}

class _FailingImageStreamCompleter extends ImageStreamCompleter {
  _FailingImageStreamCompleter() {
    throw StateError('Offline');
  }
}

class _AssetTileProvider extends TileProvider {
  @override
  ImageProvider<Object> getImage(
    TileCoordinates coordinates,
    TileLayer options,
  ) => const AssetImage('assets/cutrogo-icon-192.png');
}
