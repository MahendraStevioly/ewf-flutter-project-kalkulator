import 'dart:io';

import 'package:flutter/material.dart';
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

  testWidgets('app shows the gold calculator entry from the home shell', (
    tester,
  ) async {
    await tester.pumpWidget(const App());
    await tester.pump();

    final goldCalculatorFinder = find.text('Kalkulator Emas Fisik');
    await tester.scrollUntilVisible(
      goldCalculatorFinder,
      200,
      scrollable: find.byType(Scrollable).first,
    );

    expect(goldCalculatorFinder, findsOneWidget);
  });
}
