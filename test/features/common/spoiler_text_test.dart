import 'package:denuanime/features/common/presentation/spoiler_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('APP-24 a screen reader hears a spoiler only once it is shown', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      const MaterialApp(
        home: Material(
          child: SpoilerText(
            text: 'Hero. [Spoiler]He dies.[/Spoiler]',
            style: TextStyle(color: Colors.white),
          ),
        ),
      ),
    );
    final hidden = find.bySemanticsLabel('Hidden spoiler. Tap to show.');
    expect(hidden, findsOneWidget);
    expect(find.bySemanticsLabel('He dies.'), findsNothing);

    await tester.tap(hidden);
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('He dies.'), findsOneWidget);
    semantics.dispose();
  });
}
