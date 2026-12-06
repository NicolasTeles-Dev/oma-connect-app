import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:oma_connect/main.dart';

void main() {
  testWidgets('shows the pairing screen', (WidgetTester tester) async {
    await tester.pumpWidget(const OmaConnectApp());

    expect(find.text('Oma Connect'), findsOneWidget);
    expect(find.text('No device connected'), findsOneWidget);
    expect(find.text('Pairing mode'), findsOneWidget);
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

    await tester.tap(find.byType(SwitchListTile));
    await tester.pump();

    expect(tester.widget<FilledButton>(searchButton).onPressed, isNotNull);
  });
}
