import 'package:flutter_test/flutter_test.dart';

import 'package:cutrogo_mobile/src/app.dart';

void main() {
  testWidgets('public navigation loads without Supabase credentials', (
    tester,
  ) async {
    await tester.pumpWidget(const CutroGoApp());
    await tester.pumpAndSettle();

    expect(find.text('CutroGo'), findsOneWidget);
    expect(find.textContaining('Anteprima: collega Supabase'), findsOneWidget);
  });
}
