import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:toolkit/main.dart';

void main() {
  testWidgets('ToolkitApp smoke test renders basic shell', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: ToolkitApp(),
      ),
    );

    // Initial frame pump
    await tester.pump();

    // Verify app widget renders
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
