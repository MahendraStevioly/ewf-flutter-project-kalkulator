import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kalkulator_pivot/app.dart';

import 'helpers/mock_http_overrides.dart';

void main() {
  HttpOverrides? previousOverrides;

  setUp(() {
    previousOverrides = HttpOverrides.current;
    HttpOverrides.global = TestHttpOverrides();
  });

  tearDown(() {
    HttpOverrides.global = previousOverrides;
  });

  testWidgets('app builds with the EWF utility shell', (tester) async {
    await tester.pumpWidget(const App());
    await tester.pump();

    expect(find.text('EWF'), findsAtLeastNWidgets(1));
    expect(find.text('STAFF UTILITY'), findsAtLeastNWidgets(1));
  });
}
