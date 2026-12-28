import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:oma_connect/main.dart';

void main() {
  testWidgets('shows the pairing screen', (WidgetTester tester) async {
    await tester.pumpWidget(const OmaConnectApp());

    expect(find.text('Connect to your\nOmarchy desktop'), findsOneWidget);
    expect(find.text('Search from this phone'), findsOneWidget);
    expect(find.text('Search for computers'), findsOneWidget);
  });

  testWidgets('enables computer search when pairing is active', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const OmaConnectApp());

    final searchButton = find.widgetWithText(
      FilledButton,
      'Search for computers',
    );
    expect(tester.widget<FilledButton>(searchButton).onPressed, isNull);

    await tester.tap(find.text('Search from this phone'));
    await tester.pump();

    expect(tester.widget<FilledButton>(searchButton).onPressed, isNotNull);
  });
}
